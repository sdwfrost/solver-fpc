{*****************************************************************************}
{*                                                                           *}
{*                               SOLVER UTILITY                              *}
{*                                    mxtx                                   *}
{*                                                                           *}
{*                      converts MX files to text format                     *}
{*                                                                           *}
{*   Author: WSC Gurney                              Last Revision: 17/11/95 *}
{*   Updated: G Watt                                                         *}
{*****************************************************************************}
program mxtx(input,output);

#include "MxFiler.def"

TYPE NArray = array[1..20] OF STRING;

VAR  NameArray:NArray;  FileCount,FileNumber:INTEGER;  SigFig:INTEGER;


PROCEDURE WriteHeader;

BEGIN WriteLn; WriteLn; 
      WriteLn('****************** mxtx  Rev '+Version+' *********************');
      WriteLn;
END;


PROCEDURE WriteFooter;

BEGIN WriteLn;
      WriteLn('*******************************************************');
      WriteLn;
END;


PROCEDURE DisplayUseage;

BEGIN WriteLn('Useage  : mxtx [-p <num>] <name1> [<name2>  <name3> ... ]');
      WriteLn;
      WriteLn('Function: <name>.mx -------> <name>.tx');
      WriteLn('Sig Figs: 6 by default, <num> if -p used');
            
END;


PROCEDURE Convert( VAR Fid:MxFilid; VAR OutF:text; 
                                      RowsInFile,ColsInFile,SigFig:INTEGER );

VAR OutStr,Pad:STRING; ElVal:DOUBLE; Row,Col:INTEGER;

BEGIN Pad:=' ';
      FOR Row:=1 TO RowsInFile
      DO BEGIN FOR Col:=1 TO ColsInFile 
               DO BEGIN ReadElement(Fid,Row,Col,ElVal);
                        IF ElVal=NoEntry
                           THEN OutStr:='NoEntry'
                           ELSE RealToString(ElVal,SigFig,OutStr);
                        WHILE Length(OutStr)<(SigFig+8) DO OutStr:=OutStr+Pad;
                        Write(OutF,OutStr);
                  END;
                  WriteLn(OutF);
         END;                       
END;



PROCEDURE ParseCommandLine( VAR S:INTEGER; VAR Cnt:INTEGER; VAR Names:NArray );

VAR an,TS,Ep:INTEGER; temp:STRING; Sel:CHAR;

BEGIN an:=1; Cnt:=0; S:=6; Ep:=0; TS:=0;
      WHILE an<argc
      DO BEGIN argv(an,temp);
               Trim(temp);
               IF temp[1]='-'
               THEN BEGIN IF length(temp)=1 THEN Sel:='?'
                                            ELSE Sel:=temp[2];
                          Delete(temp,1,2);
                          CASE Sel OF
                              'p' :IF length(temp)=0
                                   THEN BEGIN IF an<(argc-1)
                                              THEN BEGIN argv(an+1,temp);
                                                         Trim(temp);
                                                         IntVAL(temp,TS,Ep);
                                                         IF Ep=0
                                                         THEN BEGIN S:=TS;
                                                                    an:=an+1;
                                                              END;
                                                   END; 
                                        END
                                   ELSE BEGIN IntVAL(temp,TS,Ep);
                                              IF Ep=0 THEN S:=TS;
                                        END;
                               otherwise BEGIN END; 
                          END;
                    END
              ELSE BEGIN Cnt:=Cnt+1; Names[Cnt]:=temp; END;
              an:=an+1;
         END;
END;
































PROCEDURE MakeTextFile( Fn,Sf:INTEGER; Names:NArray );

VAR iname,oname:STRING; Fid:MxFilid;  OutF:text;  
    RowsInFile,ColsInFile,tp:LONGINT; 

BEGIN iname:=Names[Fn]; oname:=iname;
      tp:=index(oname,'.mx');  IF tp>0 THEN Delete(oname,tp,3);
      oname:=oname+'.tx';
      OpenMX(Fid,iname,RowsInFile,ColsInFile);
      IF MxResult<>0
      THEN WriteLn('Unable to open ',iname)
      ELSE IF (RowsInFile=0) OR (ColsInFile=0)
           THEN BEGIN WriteLn(iname,' empty: no conversion'); CloseMX(Fid);
                END
           ELSE BEGIN 
#ifndef OSF1
		      IOErrorChecksOFF;
                      rewrite(OutF,oname);
                      IOErrorChecksON;
                      IF LastIOErrorCode<>IO_NoError
#else 
                      { bug fix: set record length on output file (default
                                is only 255 chars) }
                      open(OutF,oname, RECORD_LENGTH := ColsInFile*(Sf+8), ERROR := CONTINUE);
		      rewrite(OutF, ERROR:= CONTINUE);
		      IF (STATUS(OutF) > 0) 
#endif
                      THEN BEGIN WriteLn('cant create ',oname);
                                 CloseMX(Fid);
                           END
                      ELSE BEGIN  WriteLn(iname,' -------> ',oname);
                                  Convert(Fid,OutF,RowsInFile,ColsInFile,Sf);  
                                  CloseMX(Fid); close(OutF);
                           END;
                 END;
END;



{****************************************************************************}
{*                               Main Program                               *}
{****************************************************************************}

BEGIN WriteHeader;
      IF argc<2
      THEN DisplayUseage
      ELSE BEGIN ParseCommandLine( SigFig, FileCount, NameArray );
                 FOR FileNumber:=1 TO FileCount 
                      DO MakeTextFile( FileNumber,SigFig, NameArray );
           END;
      WriteFooter;   
END.
