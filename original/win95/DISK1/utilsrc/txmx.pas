{*****************************************************************************}
{*                                                                           *}
{*                               SOLVER UTILITY                              *}
{*                                    txmx                                   *}
{*                                                                           *}
{*                      converts text files to MX format                     *}
{*                                                                           *}
{*   Author: WSC Gurney                              Last Revision: 4/11/92  *}
{*                                                                           *}
{*****************************************************************************}
program txmx(input,output);

USES TurboP,MxFiler,WinCrt;


TYPE NArray = array[1..20] OF STRING;

VAR  NameArray:NArray;  FileCount,FileNumber:INTEGER; 


     
PROCEDURE WriteHeader;

BEGIN WriteLn; WriteLn; 
      WriteLn('*******************  txmx  Rev 1.0  *********************');
      WriteLn;
END;


PROCEDURE WriteFooter;

BEGIN WriteLn;
      WriteLn('*********************************************************');
      WriteLn;
END;


PROCEDURE DisplayUseage;

BEGIN (*WriteLn('Useage  : txmx <name1> [<name2>  <name3> ... ]');
      WriteLn;
      WriteLn('Function: <name> {or name.mx} -------> <name>.mx');*)            
END;


PROCEDURE LowerCase( VAR S:STRING );

VAR i:INTEGER;

BEGIN FOR i:=1 TO Length(S)
        DO IF S[i] IN ['A'..'Z'] THEN S[i]:=CHR( 32 + ORD( S[i] ) );
END;












PROCEDURE ReadNextNumber( VAR NS:STRING; VAR T:text);

CONST FirstChar = ['+','-','0'..'9'];
      GoodChar  = FirstChar+['.','e','E'];
      NEChar    = ['n','N','o','O','e','E','t','T','r','R','y','Y'];

VAR ch:CHAR;  NoEntryStr:STRING;
    Found,NoMoreChars,Finished,EndOfLine,PossNoEntry,NullEntry:BOOLEAN;

BEGIN ch:=' '; PossNoEntry:=FALSE; NoEntryStr:=''; NullEntry:=FALSE;
      IF NOT eof(T)
      THEN REPEAT Read(T,ch); 
                  IF PossNoEntry 
                  THEN BEGIN IF ch IN NEChar
                             THEN BEGIN IF ch IN ['A'..'Z']
                                         THEN ch:=CHR( ORD(ch)+32 );
                                        NoEntryStr:=NoEntryStr+ch;
                                  END
                             ELSE BEGIN NoEntryStr:=''; PossNoEntry:=FALSE 
                                  END;
                             NullEntry:=(NoEntryStr='noentry');
                       END
                  ELSE IF ch IN ['n','N']
                       THEN BEGIN PossNoEntry:=TRUE; NoEntryStr:='n'
                            END;
                  IF eof(T) THEN NoMoreChars:=TRUE
                            ELSE NoMoreChars:=eoln(T);
                  Found:=( ch IN FirstChar );
           UNTIL Found OR NullEntry OR NoMoreChars;
      IF NoMoreChars
      THEN BEGIN IF ch IN ['0'..'9'] THEN NS:=ch ELSE NS:='';
           END
      ELSE IF NullEntry 
           THEN NS:='NoEntry'
           ELSE BEGIN NS:=ch;
                      REPEAT Read(T,ch);
                             IF (ch IN GoodChar) AND (Length(NS)<250)
                                 THEN NS:=NS+ch;
                             IF eof(T) THEN EndOfLine:=TRUE
                                       ELSE EndOfLine:=eoln(T);
                             Finished:= NOT( ch IN GoodChar );
                      UNTIL Finished OR EndOfLine;
                      WHILE      (Length(NS) > 0)  
                            AND (NS[Length(NS)] IN ['e','E'])
                      DO Delete(NS,Length(NS),1);
               END;
END;



PROCEDURE ConvertNextNumber( VAR N:DOUBLE; VAR T:text );

VAR NumStr:STRING; Ep:INTEGER;

BEGIN  ReadNextNumber(NumStr,T);
       IF (NumStr='NoEntry') OR (Length(NumStr)=0) 
              THEN Ep:=1 
              ELSE DblVAL(NumStr,N,Ep);
       IF Ep>0 THEN N:=NoEntry;
END;






PROCEDURE GetMxDimensions( VAR T:text; VAR Fn:STRING; VAR Rows,Cols:INTEGER );

VAR ColsInCurRow:INTEGER;  dummy:STRING;  EndOfRow,NotSquare:BOOLEAN;
    RS,CS:STRING;

BEGIN Rows:=0; Cols:=0; NotSquare:=FALSE; {Write(Fn,': ');} 
      REPEAT ColsInCurRow:=0;
             REPEAT ReadNextNumber(dummy,T);
                    IF (Length(dummy)>0) 
                              THEN ColsInCurRow:=ColsInCurRow+1;
                    IF eof(T) THEN EndOfRow:=TRUE
                              ELSE EndOfRow:=eoln(T);
             UNTIL EndOfRow;
             IF ColsInCurRow>0 THEN Rows:=Rows+1;
             IF ColsInCurRow>Cols 
                THEN BEGIN Cols:=ColsInCurRow;
                           IF Rows>1 THEN NotSquare:=TRUE;
                     END;
             IF ColsInCurRow<Cols
                THEN IF NOT (eof(T) AND (ColsInCurRow=0) )
                     THEN NotSquare:=TRUE; 
      UNTIL eof(T);
      IntegerToString(Rows,RS);  IntegerToString(Cols,CS);
      {Write(RS,' rows of ',CS,' cols.');
      IF NotSquare THEN WriteLn(' (NB: MISSING VALUES)')
                   ELSE WriteLn;}
      reset(T);
END;






PROCEDURE ParseCommandLine( VAR Cnt:INTEGER; VAR Names:NArray );

VAR an,TS:INTEGER; temp:STRING; Sel:CHAR;

BEGIN an:=1; Cnt:=0; TS:=0;
      WHILE an<argc
      DO BEGIN argv(an,temp);  Trim(temp);
               IF temp[1]='-'
               THEN BEGIN IF length(temp)=1 THEN Sel:='?'
                                            ELSE Sel:=temp[2];
                          Delete(temp,1,2);
                         { CASE Sel OF
                              otherwise BEGIN END; 
                          END;}
                    END
              ELSE BEGIN Cnt:=Cnt+1; Names[Cnt]:=temp; END;
              an:=an+1;
         END;
END;













PROCEDURE OpenTextFile( VAR T:text; VAR Name:STRING; VAR Opened:BOOLEAN );

VAR LcName,TxName:STRING;  Dummy:BOOLEAN;

BEGIN LcName:=''; TxName:='';
      IF Length(Name)=0
      THEN Opened:=FALSE
      ELSE BEGIN IOErrorChecksOFF; {$I-}
                 Assign(T,Name);
                 Reset(T);         {Sun->PC}
                 {reset(T,Name);}
                 IOErrorChecksON;  {$I+}
                 Opened:=(LastIOErrorCode=IO_NoError);
                 IF NOT Opened
                 THEN BEGIN IOErrorChecksOFF;  {$I-}
                            close(T);   
                            LcName:=Name; LowerCase(LcName);
                            Dummy:=(LastIOErrorCode=IO_NoError);
                            Assign(T,LcName);
                            Reset(T);          {Sun->PC}
                            {reset(T,LcName);}
                            Opened:=(LastIOErrorCode=IO_NoError);
                            IOErrorChecksON;  {$I+}
                            IF Opened
                            THEN Name:=LcName
                            ELSE BEGIN IOErrorChecksOFF;  {$I-}
                                       close(T);
                                       Dummy:=(LastIOErrorCode=IO_NoError);
                                       TxName:=LcName;
                                       IF index(TxName,'.tx')=0
                                          THEN TxName:=TxName+'.tx';
                                       {reset(T,TxName);}
                                       Assign(T,TxName);
                                       Reset(T);         {Sun->PC}
                                       Opened:=(LastIOErrorCode=IO_NoError);
                                       IOErrorChecksON;  {$I+}
                                       IF Opened THEN Name:=TxName;
                                 END;
                      END;
           END;
     IF NOT Opened
     THEN BEGIN IOErrorChecksOFF;  {$I-}
                close(T);
                IOErrorChecksON;   {$I+}
                IF Length(Name)=0 
                THEN {WriteLn('Null input file')}
                ELSE BEGIN {WriteLn('Failed to find ',Name);}
                           IF (Length(LcName)>0) AND (Name<>LcName) 
                              THEN {WriteLn('            or ',LcName);}
                           IF Length(TxName)>0 
                              THEN {WriteLn('            or ',TxName);}
                     END;
          END;
END;


























PROCEDURE MakeMxFile( VAR T:text; VAR N:STRING; RowsInFile,Cols:INTEGER );

VAR M:MxFilid; OutName:STRING; Row,CurCol,tp:INTEGER; CurVal:DOUBLE;
    EndOfRow:BOOLEAN;

BEGIN OutName:=N; LowerCase(OutName);
      tp:=index(OutName,'.tx');
      IF tp>0 THEN Delete(OutName,tp,3);
      OutName:=OutName+'.mx';
      NewMX(M,OutName,Cols);
      IF MxResult>0
        THEN {WriteLn('Cant open ',OutName)}
        ELSE 
        BEGIN {WriteLn('Conversion ---> ',OutName);}
              Row:=0;
              WHILE NOT eof(T)
              DO 
              BEGIN Row:=Row+1; CurCol:=0; EndOfRow:=FALSE;
                    WHILE NOT EndOfRow
                    DO 
                    BEGIN CurCol:=CurCol+1;
                          ConvertNextNumber(CurVal,T);
                          IF (Row<=RowsInFile) AND (CurCol<=Cols)
                           THEN WriteElement(M,Row,CurCol,CurVal);
                          EndOfRow:=eof(T);
                          IF NOT EndOfRow THEN EndOfRow:=eoln(T);
                    END;
              END;
              CloseMX(M);
        END;
      close(T);
END;






PROCEDURE Convert( VAR N:STRING );

VAR T:text; FileOpen:BOOLEAN; Rows,Cols:INTEGER;

BEGIN OpenTextFile(T,N,FileOpen);
      IF FileOpen
      THEN BEGIN GetMxDimensions(T,N,Rows,Cols);
                 IF (Cols=0) 
                 THEN {WriteLn('No Conversion')}
                 ELSE MakeMxFile( T, N, Rows, Cols );
           END;
     { WriteLn;}
END;













{****************************************************************************}
{*                                MAIN PROGRAM                              *}
{****************************************************************************}

BEGIN {WriteHeader;}
      IF argc<2
      THEN DisplayUseage
      ELSE BEGIN ParseCommandLine( FileCount, NameArray );
                 FOR FileNumber:=1 TO FileCount
                    DO Convert( NameArray[FileNumber] );
           END;
      {WriteFooter;}
END.
