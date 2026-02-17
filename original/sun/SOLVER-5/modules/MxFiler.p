{******************************************************************************}
{*                                                                            *}
{*                                MxFiler.p                                   *}
{*                                                                            *}
{******************************************************************************}
{*                                                                            *}
{*                    Implementation of Module MxFiler                        *}
{*                                                                            *}
{*     Author:  WSC Gurney                            Last Update:21/09/95    *}
{*     Revised: DAJ Middleton                                                 *}
{*     Updated: G Watt                                                        *}
{******************************************************************************}
module MxFiler;

#include "UnixIO.def"               {  C file-system interface                 }
#include "MxFiler.def"              {  Module MxFiler interface definition     }



function isnan(value: IMMEDIATE double):integer; external ; {6/8/92 mod by dajm}
function finite(value:IMMEDIATE double):integer; external ;{27/8/92 mod by dajm}





{******************************************************************************}
{*                                                                            *}
{*                              IMPLEMENTATION                                *}
{*                                                                            *}
{******************************************************************************}

CONST MxRecSize=8;  MaxMxRecs=268435455;

VAR LocMxResult : INTEGER;

GLOBAL
PROCEDURE NewMX( VAR Id:MxFilid; VAR name:STRING;  Cols:LONGINT);

VAR i:INTEGER; Cname,Cmode: VOLATILE STRING; Header: VOLATILE MxRec;

BEGIN Header.NoOfCols:=Cols; Header.NoOfRecs:=1;
#ifdef LITTLE_ENDIAN
      SwapMxRec(Header, LongIntType);
#endif
      IF length(name)=0
        THEN LocMxResult:=1
        ELSE BEGIN 
                   IF index(name,'.mx')=0 THEN name:=name+'.mx';
                   Cname:=name+' ';
                   Cname[length(Cname)]:=CHR(0);
                   Cmode:='w+ ';
                   Cmode[length(Cmode)]:=CHR(0);
                   Id.Handle:=fopen( addr(Cname[1]), addr(Cmode[1]) );
                   IF Id.Handle=NIL
                   THEN LocMxResult:=2
                   ELSE BEGIN i:=fwrite( addr(Header),MxRecSize,1,Id.Handle);
                              IF i=1
                              THEN BEGIN Id.Name:=name;
                                         Id.NoOfCols:=Cols;
                                         Id.NoOfRecs:=1;
                                         Id.MaxRows:=(MaxMxRecs-1) DIV Cols;
                                         LocMxResult:=0;
                                    END {continued over page}


                              ELSE BEGIN i:=fclose(Id.Handle);
                                         Id.Handle:=NIL; Id.Name:='';
                                         Id.NoOfCols:=0; Id.NoOfRecs:=0;
                                         LocMxResult:=4;
                                   END;
                        END;
             END;
END;




GLOBAL
PROCEDURE CloseMX (VAR Id:MxFilid );

VAR 	H: VOLATILE MxRec;  i:INTEGER;

BEGIN IF Id.Handle=NIL
        THEN LocMxResult:=6   
        ELSE BEGIN i:=fseek(Id.Handle,0,0);
                   IF i<>0
                     THEN LocMxResult:=7
                     ELSE BEGIN H.NoOfCols:=Id.NoOfCols;
                                H.NoOfRecs:=Id.NoOfRecs;
#ifdef LITTLE_ENDIAN
                                SwapMxRec(H, LongIntType);
#endif
                                i:=fwrite(addr(H),8,1,Id.Handle);
                                IF i=1 THEN LocMxResult:=0 ELSE LocMxResult:=6;
                                i:=fclose(Id.Handle);
                                Id.Handle:=NIL;   Id.Name:='';
                                Id.NoOfRecs:=0;   Id.NoOfCols:=0;
                          END;
             END;
END;





GLOBAL
PROCEDURE OpenMX(VAR Id:MxFilid;  VAR name:STRING;  VAR Rows,Cols:LONGINT);

VAR i:INTEGER; Cname,Cmode: VOLATILE STRING; Header: VOLATILE MxRec;

BEGIN IF length(name)=0
        THEN BEGIN LocMxResult:=1; Rows:=0; Cols:=0;
             END
        ELSE BEGIN  
                   IF index(name,'.mx')=0 THEN name:=name+'.mx';
                   Cname:=name+' ';
                   Cname[length(Cname)]:=CHR(0);
                   Cmode:='r+ ';
                   Cmode[length(Cmode)]:=CHR(0);
                   Id.Handle:=fopen( addr(Cname[1]), addr(Cmode[1]) );
                   IF Id.Handle=NIL
                   THEN BEGIN LocMxResult:=3; Rows:=0; Cols:=0; 
                        END
                   ELSE BEGIN i:=fread( addr(Header),MxRecSize,1,Id.Handle );
#ifdef LITTLE_ENDIAN
                              SwapMxRec(Header, LongIntType);
#endif {continued over page}




                              IF i=1
                              THEN BEGIN Cols:=Header.NoOfCols; 
                                         WITH Header
                                         DO IF NoOfRecs=1
                                            THEN Rows:=0
                                            ELSE Rows:=(NoOfRecs-1) DIV NoOfCols;
                                          Id.Name:=name;
                                          Id.NoOfCols:=Header.NoOfCols;
                                          Id.NoOfRecs:=Header.NoOfRecs;
                                          Id.MaxRows:=(MaxMxRecs-1) DIV Cols;
                                          LocMxResult:=0;
                                   END
                              ELSE BEGIN i:=fclose(Id.Handle);
                                         Id.Handle:=NIL;  Id.Name:='';
                                         Id.NoOfCols:=0;  Id.NoOfRecs:=0;
                                         Rows:=0;         Cols:=0;
                                         LocMxResult:=4;
                                   END;
                        END;
              END;

END;




PROCEDURE ExtendFile( VAR Id:MxFilid; ExtraEls:LONGINT; VAR OK:BOOLEAN );

VAR i,j,Offset:LONGINT;  
    D: VOLATILE MxRec;

BEGIN Offset:=Id.NoOfRecs*MxRecSize;  D.Data:=NoEntry;
#ifdef LITTLE_ENDIAN
      SwapMxRec(D, DoubleType);
#endif
      i:=fseek(Id.Handle,Offset,0);   OK:=(i=0); 
      IF OK THEN FOR i:=1 TO ExtraEls
                 DO BEGIN j:=fwrite( addr(D),MxRecSize,1,Id.Handle);    
                          OK:=OK AND (j=1);
                          IF OK THEN Id.NoOfRecs:=Id.NoOfRecs+1;
                    END;
END;




GLOBAL
PROCEDURE ReadElement(VAR Id:MxFilid; Row,Col:LONGINT; VAR value:DOUBLE );

VAR RecNo,i,j,Offset:LONGINT ;
    D: VOLATILE MxRec;

BEGIN IF Id.Handle=NIL
      THEN BEGIN value:=NoEntry; LocMxResult:=10;
           END
      ELSE IF (Row<1) OR (Col<1) OR (Col>Id.NoOfCols) OR (Row>Id.MaxRows)
           THEN BEGIN value:=NoEntry; LocMxResult:=11;
                END
           ELSE BEGIN RecNo:=Col+(Row-1)*Id.NoOfCols;
                      IF RecNo>(Id.NoOfRecs-1)
                      THEN BEGIN value:=NoEntry; LocMxResult:=11;
                           END
                      ELSE BEGIN Offset:=RecNo*MxRecSize;
                                 i:=fseek(Id.Handle,Offset,0);
                                 IF i=0
                                  THEN {continued over page}
                                     BEGIN
					j:=fread(addr(D),MxRecSize,1,Id.Handle);
#ifdef LITTLE_ENDIAN
					SwapMxRec(D, DoubleType);
#endif 
                                     END
                                  ELSE j:=0;
                                 IF (i=0) AND (j=1)
                                  THEN BEGIN
                                        value:=D.Data;
{site of 6/8/92 modification by dajm}    if isnan(value)=1 then value:=NoEntry;
{site of 27/8/92 modification by dajm}   if finite(value)=0 then value:=NoEntry;
                                         LocMxResult:=0;
                                       END
                                  ELSE BEGIN value:=NoEntry;LocMxResult:=12;END;
                           END;
                END;
END;



GLOBAL
PROCEDURE WriteElement(VAR Id:MxFilid; Row,Col:LONGINT; value:DOUBLE );

VAR RecNo,i,j,Offset:LONGINT; OK:BOOLEAN;
    D: VOLATILE MxRec;

BEGIN IF Id.Handle=NIL
      THEN LocMxResult:=20
      ELSE IF (Row<1) OR (Col<1) OR (Col>Id.NoOfCols) OR (Row>Id.MaxRows)
           THEN LocMxResult:=21
           ELSE BEGIN RecNo:=Col+(Row-1)*Id.NoOfCols;
                      IF RecNo>Id.NoOfRecs
                        THEN ExtendFile(Id,RecNo-Id.NoOfRecs,OK)
                        ELSE OK:=TRUE;
                      IF OK
                      THEN 
                      BEGIN if isnan(value)=1 then value:=NoEntry;
                            {site of 6/8/92 modification by dajm} 
                            if finite(value)=0 then value:=NoEntry;
                            {site of 27/8/92 modification by dajm}
                            D.Data:=value;
                            Offset:=RecNo*MxRecSize;
                            i:=fseek (Id.Handle,Offset,0); 
                            IF i<>0
                            THEN LocMxResult:=22 
                            ELSE 
                            BEGIN 
#ifdef LITTLE_ENDIAN
                                  SwapMxRec(D,DoubleType);
#endif
				  j:=fwrite(addr(D),MxRecSize,1,Id.Handle);
                                  IF j=1 
                                  THEN BEGIN
                                        LocMxResult:=0 ;
                                        IF RecNo=Id.NoOfRecs
                                           THEN Id.NoOfRecs:=RecNo+1;
                                        i:=fseek(Id.Handle,0,0);
                                        IF i<>0
                                         THEN LocMxResult:=7
                                         ELSE BEGIN
   {Header updating procedure form}            D.NoOfCols:=Id.NoOfCols;
   {CloseMX inserted 6/8/92 by dajm}           D.NoOfRecs:=Id.NoOfRecs;
#ifdef LITTLE_ENDIAN
                                               SwapMxRec(D,LongIntType);
#endif  {continued over page}
                                               i:=fwrite(addr(D),8,1,Id.Handle);
                                               IF i=1 THEN LocMxResult:=0
                                                      ELSE LocMxResult:=6;
                                              END;
                                       END
                                  ELSE LocMxResult:=22;
                            END;   
                      END
                      ELSE LocMxResult:=22;                            
                END;
END;

GLOBAL 
FUNCTION MxResult:INTEGER;
BEGIN MxResult:=LocMxResult; END;


#ifdef LITTLE_ENDIAN
GLOBAL
PROCEDURE SwapMxRec(var M:VOLATILE MxRec; Kind:MxType);

var tmp:char;

BEGIN
        IF Kind = LongIntType
        THEN BEGIN { swap first integer }
	           tmp := M.S[1]; M.S[1] := M.S[4]; M.S[4] := tmp;
	           tmp := M.S[2]; M.S[2] := M.S[3]; M.S[3] := tmp;

                   { swap second integer }
	           tmp := M.S[5]; M.S[5] := M.S[8]; M.S[8] := tmp;
	           tmp := M.S[6]; M.S[6] := M.S[7]; M.S[7] := tmp;
             END
        ELSE BEGIN { swap double }
	           tmp := M.S[1]; M.S[1] := M.S[8]; M.S[8] := tmp;
	           tmp := M.S[2]; M.S[2] := M.S[7]; M.S[7] := tmp;
	           tmp := M.S[3]; M.S[3] := M.S[6]; M.S[6] := tmp;
	           tmp := M.S[4]; M.S[4] := M.S[5]; M.S[5] := tmp;
             END
END;
#endif 

#ifdef OSF1

END.

#endif



