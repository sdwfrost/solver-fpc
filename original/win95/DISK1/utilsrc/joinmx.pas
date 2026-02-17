{*****************************************************************************}
{*                                                                           *}
{*                               SOLVER UTILITY                              *}
{*                                  joinmx                                   *}
{*                                                                           *}
{*                      joins two MX files side by side                      *}
{*                                                                           *}
{*   Author: WSC Gurney                              Last Revision: 28/7/94  *}
{*   Revised For Windows By: S Tobia                                         *}
{*                                                                           *}
{*****************************************************************************}
program joinmx(input,output);

USES TurboP,MxFiler;


TYPE FileInfo = RECORD
                    Name     :ARRAY[1..3] OF STRING;
                    Id       :ARRAY[1..3] OF MxFilid;
                    Rows,Cols:ARRAY[1..3] OF LONGINT;
                    Offset   :INTEGER;
                 END;

     
PROCEDURE WriteHeader;

BEGIN{ WriteLn; WriteLn; 
      WriteLn('******************  joinmx  Rev 5.03  *******************');
      WriteLn; }
END;


PROCEDURE WriteFooter;

BEGIN {WriteLn;
      WriteLn('*********************************************************');
      WriteLn;   }
END;


PROCEDURE DisplayUseage;

BEGIN {WriteLn('Useage  : joinmx <name1> <name2> [-o <name3> -d <NoOfRows>]');
      WriteLn;
      WriteLn('Function: <name1>.mx + <name2>.mx -------> <name3>.mx');
      WriteLn('           If -o not used then output goes to union.mx.  ');
      WriteLn('           Join happens side-by side, with <name2> offset');
      WriteLn('           NoOfRows below start of <name1>. If -d is not   ');
      WriteLn('           used NoOfRows=0. All empty slots ---> NoEntry');}
END;



PROCEDURE LowerCase( VAR S:STRING );

VAR i:INTEGER;

BEGIN FOR i:=1 TO Length(S)
        DO IF S[i] IN ['A'..'Z'] THEN S[i]:=CHR( 32 + ORD( S[i] ) );
END;











PROCEDURE ParseCommandLine( VAR F:FileInfo );

VAR an,TS,Ep,Cnt,i:INTEGER; temp:STRING; Sel:CHAR;

BEGIN an:=1; Cnt:=0;
      F.Name[1]:=''; F.Name[2]:=''; F.Name[3]:='union.mx'; F.Offset:=0;
      WHILE an<argc
      DO BEGIN argv(an,temp);
               Trim(temp);
               IF temp[1]='-'
               THEN BEGIN IF length(temp)=1 THEN Sel:='?'
                                            ELSE Sel:=temp[2];
                          Delete(temp,1,2);
                          CASE Sel OF
                            'd':IF length(temp)>0
                                THEN BEGIN IntVAL(temp,TS,Ep);
                                           IF Ep=0 THEN F.Offset:=TS;
                                     END
                                ELSE BEGIN IF an<(argc-1)
                                           THEN BEGIN argv(an+1,temp);
                                                      Trim(temp);
                                                      IntVAL(temp,TS,Ep);
                                                      IF Ep=0
                                                      THEN BEGIN F.Offset:=TS;
                                                                 an:=an+1;
                                                           END;
                                                END; 
                                     END;
                            'o':IF length(temp)>0
                                THEN F.Name[3]:=temp
                                ELSE IF an<(argc-1)
                                     THEN BEGIN argv(an+1,temp);
                                                Trim(temp);
                                                F.Name[3]:=temp;
                                                an:=an+1;
                                          END;
                            ELSE BEGIN END; 
                          END;
                    END
              ELSE BEGIN Cnt:=Cnt+1; 
                         IF Cnt<3 THEN F.Name[Cnt]:=temp; 
                   END;
              an:=an+1;
         END;
         FOR i:=1 TO 3
         DO BEGIN LowerCase(F.Name[i]);
                  IF (Length(F.Name[i])>0) AND (index(F.Name[i],'.mx')=0) 
                    THEN F.Name[i]:=F.Name[i]+'.mx';
            END;
END;
















PROCEDURE OpenFiles( VAR F:FileInfo;  VAR AllOpen:BOOLEAN );

VAR i:INTEGER; 
    OK:ARRAY[1..3] OF BOOLEAN;

BEGIN AllOpen:=TRUE;
      WITH F
      DO FOR i:=1 TO 3
         DO IF (Length(Name[i])=0)     
            THEN OK[i]:=FALSE     
            ELSE IF NOT (i=3)
                 THEN BEGIN OpenMX(Id[i],Name[i],Rows[i],Cols[i]);
                            OK[i]:=(MxResult=0);
                      END 
                 ELSE BEGIN Cols[3]:=Cols[1]+Cols[2];
                            NewMX(Id[3],Name[3],Cols[3]);
                            OK[3]:=(MxResult=0);
                      END;
      AllOpen:=OK[1] AND OK[2] AND OK[3];
      IF NOT AllOpen 
      THEN FOR i:=1 TO 3
           DO IF OK[i] 
              THEN CloseMX(F.Id[i])
              ELSE IF Length(F.Name[i])>0
                   THEN{ WriteLn('Failed to open ',F.Name[i])}
                   ELSE{ WriteLn('Null input file');} 
END;


PROCEDURE CloseFiles( VAR F:FileInfo );

VAR i:INTEGER;

BEGIN FOR i:=1 TO 3 DO CloseMX(F.Id[i]) END;





























PROCEDURE JoinFiles( VAR F:FileInfo );

VAR LeftRows,RightRows,OutRows,LeftRow,RightRow,OutRow:INTEGER; 
    LeftDisp,RightDisp,RCol,OutCol                    :INTEGER;
    CurVal:DOUBLE;

BEGIN WITH F
      DO 
      BEGIN IF Offset>=0 THEN BEGIN LeftRows:=Rows[1]; 
                                    RightRows:=Rows[2]+Offset;
                                    LeftDisp:=0;
                                    RightDisp:=-Offset;
                              END
                         ELSE BEGIN LeftRows:=Rows[1]-Offset;
                                    RightRows:=Rows[2];
                                    LeftDisp:=Offset;
                                    RightDisp:=0;
                              END;
            IF RightRows>LeftRows THEN OutRows:=RightRows
                                  ELSE OutRows:=LeftRows;
            FOR OutRow:=1 TO OutRows
            DO 
            BEGIN LeftRow:=OutRow+LeftDisp;
                  RightRow:=OutRow+RightDisp;
                  FOR OutCol:=1 TO Cols[3]
                  DO 
                  BEGIN IF OutCol<=Cols[1]
                        THEN IF (LeftRow<1) OR (LeftRow>Rows[1])
                             THEN CurVal:=NoEntry
                             ELSE ReadElement(Id[1],LeftRow,OutCol,CurVal)
                        ELSE IF (RightRow<1) OR (RightRow>Rows[2])
                             THEN CurVal:=NoEntry
                             ELSE
                             BEGIN RCol:=OutCol-Cols[1];
                                   ReadElement(Id[2],RightRow,RCol,CurVal);
                             END; 
                        WriteElement(Id[3],OutRow,OutCol,CurVal);
                  END;
            END;
       END;
END;


























{****************************************************************************}
{*                                MAIN PROGRAM                              *}
{****************************************************************************}

VAR F:FileInfo;  AllFilesOpen:BOOLEAN;

BEGIN WriteHeader;
      IF argc<3
      THEN DisplayUseage
      ELSE BEGIN ParseCommandLine(F);
                 OpenFiles(F,AllFilesOpen);
                 IF AllFilesOpen
                  THEN BEGIN {Write(F.Name[1],' + ',F.Name[2]);
                             WriteLn(' ------> ',F.Name[3]); }
                             JoinFiles(F);
                             CloseFiles(F);
                       END;
           END;
      WriteFooter;
END.
