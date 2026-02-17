{******************************************************************************}
{*                                                                            *}
{*                                  TurboP.p                                  *}
{*                                                                            *}
{*                Implementation for Turbo/Sun compatibility module           *}
{*                                                                            *}
{*  Author: WSC Gurney                                  Last Update:21/09/95  *}
{*  Updated: G Watt                                                           *}
{******************************************************************************}
module TurboP;

#include "TurboP.def"
 
             
#ifndef OSF1


VAR IO_Error_Last_Code:IOErrorCode:=IO_NoError;
    IOErrChecksAreON:BOOLEAN:=TRUE;



PROCEDURE set_ioerr_handler( handler:io_handler );                  EXTERNAL;




FUNCTION LocalIOErrorHandler( in Code:IOErrorCode):BOOLEAN;
BEGIN IO_Error_Last_Code:=Code; LocalIOErrorHandler:=TRUE; END;




PROCEDURE IOErrorChecksOFF;
BEGIN  set_ioerr_handler( addr(LocalIOErrorHandler) ); 
       IOErrChecksAreON:=FALSE;
END;



PROCEDURE IOErrorChecksON;
BEGIN set_ioerr_handler( NIL ); IOErrChecksAreON:=TRUE; END;



FUNCTION LastIOErrorCode:IOErrorCode;
BEGIN LastIOErrorCode:=IO_Error_Last_Code; IO_Error_Last_Code:=IO_NoError END;



FUNCTION FileExists ( Name:STRING ):BOOLEAN;

VAR f:text; exists,ECOSave:BOOLEAN;

BEGIN ECOSave:=IOErrChecksAreON; 
      IF ECOSave THEN IOErrorChecksOFF;           
      reset(f,Name);
      exists:=(LastIOErrorCode=IO_NoError);
      IF exists THEN close(f);    
      FileExists:=exists;
      IF ECOSave THEN IOErrorChecksON;
END;

#else {continued over page}


{ DEC Alpha }
GLOBAL
FUNCTION FileExists ( Name:STRING ):BOOLEAN;

VAR f:text;

BEGIN 
      reset(f,Name, ERROR := CONTINUE);
      IF STATUS(F) = 0 THEN close(f);    
      FileExists:= (STATUS(F) = 0);
END;

#endif

GLOBAL
procedure mkcstr(instr : STRING; var outstr:CString);
var
        l:integer;
        i : integer;
begin
        instr := instr + chr(0);
        l:= length(instr);
        for i := 1 to l do
                outstr[i] := instr[i];
end;


GLOBAL
PROCEDURE Delete( VAR S:STRING; Pos,NoOfChars:INTEGER);

VAR Head,Tail:STRING;    Tp,Tl:INTEGER;

BEGIN Tp:=Pos+NoOfChars; Tl:=length(S)-Tp+1;
      Head:=substr(S,1,Pos-1);  Tail:=substr(S,Tp,Tl);
      S:=Head+Tail;
END;



GLOBAL
PROCEDURE Trim( VAR S:String );

BEGIN IF Length(S)>0
      THEN WHILE (length(S)>0) AND (S[1]=' ') DO Delete(S,1,1);
      IF Length(S)>0
      THEN WHILE (length(S)>0) AND (S[length(S)]=' ')
           DO Delete(S,length(S),1);
END;



GLOBAL
PROCEDURE Insert( InS:STRING; VAR S:STRING; Pos:INTEGER);

VAR Head,Tail:STRING;   Tl:INTEGER;

BEGIN Tl:=length(S)-Pos+1;
      Head:=substr(S,1,Pos-1); Tail:=substr(S,Pos,Tl);
      S:=Head+InS+Tail; 
END;






GLOBAL
PROCEDURE DblVAL(S: VOLATILE STRING; VAR R:DOUBLE; VAR ErrPos:INTEGER );

FUNCTION strtod( Sp:IMMEDIATE PTR; VAR Pt:PTR ):DOUBLE;  EXTERNAL;

VAR Ps,Pe:RECORD CASE boolean OF TRUE:(p:PTR); FALSE:(i:INTEGER); END;

BEGIN S:=S+' '; S[length(S)]:=Chr(0);
      Ps.p:=addr(S[1]);  Pe.i:=12345;
      R:=strtod(Ps.p,Pe.p);
      IF (Ps.i+length(S)-1) = Pe.i  
          THEN ErrPos:=0
          ELSE ErrPos:=Pe.i-Ps.i+1;
END;


GLOBAL
PROCEDURE IntVAL( S: VOLATILE STRING; VAR I:INTEGER; VAR ErrPos:INTEGER );

FUNCTION strtol( Sp:IMMEDIATE PTR; VAR Pt:PTR ; base:IMMEDIATE INTEGER):INTEGER; EXTERNAL;

VAR Ps,Pe:RECORD CASE boolean OF TRUE:(p:PTR); FALSE:(i:INTEGER); END;

BEGIN S:=S+' '; S[length(S)]:=Chr(0);
      Ps.p:=addr(S[1]);  Pe.i:=12345;
      I:=strtol(Ps.p,Pe.p,10);
      IF (Ps.i+length(S)-1) = Pe.i  
          THEN ErrPos:=0
          ELSE ErrPos:=Pe.i-Ps.i+1;
END;




GLOBAL
PROCEDURE IntegerToString( I:INTEGER; VAR S:STRING );

VAR Cs:STRING; Negative:BOOLEAN; Fig:INTEGER;

BEGIN Negative:=(I<0); 
      I:=ABS(I);      
      S:=''; Cs:=' ';
      REPEAT Fig:=I-10*(I DIV 10);
             Cs[1]:=CHR( ORD('0')+Fig );
             S:=Cs+S;
             I:=I DIV 10;
      UNTIL I=0;
      Cs:='-';  IF Negative THEN S:=Cs+S;
END;




FUNCTION Exponent( R:Double ):INTEGER;

VAR LogBase,Ln10:Double;

BEGIN LogBase:=10.0; Ln10:=ln(LogBase); R:=ABS(R);
      IF R=0.0
      THEN Exponent:=0
      ELSE IF R>1.0 THEN Exponent:=TRUNC( ln(R)/Ln10 )
                    ELSE Exponent:=TRUNC( ln(R)/Ln10 )-1;
END;



PROCEDURE MakeFigString( R:Double; Sf,ExpVal:INTEGER; VAR S:STRING );

CONST ZeroPad ='00000000000000000';

VAR Scale,Remainder,LogBase,Ln10:DOUBLE;
    MantVal1,MantVal2:INTEGER;  MS1,MS2:STRING;

BEGIN LogBase:=10.0; Ln10:=ln(LogBase);
      IF Sf<10 THEN BEGIN Scale:=exp( Ln10*( ExpVal-Sf+1 ) );
                          MantVal1:=ROUND( R/Scale );
                          IntegerToString(MantVal1,MS1);
                          MS2:='';
                   END
              ELSE BEGIN Scale:=exp( Ln10*( ExpVal-8 ) );
                         MantVal1:=TRUNC(R/Scale);
                         Remainder:=(R/Scale)-MantVal1;
                         Scale:=exp( Ln10*( 9-Sf) );
                         MantVal2:=ROUND(Remainder/Scale);
                         IntegerToString(MantVal2,MS2);
                         IF Length(MS2)>(Sf-9)
                            THEN BEGIN MantVal1:=MantVal1 + 1;
                                       MS2:='';
                                 END;
                         WHILE Length(MS2)<(Sf-9)
                             DO MS2:='0'+MS2;
                         IntegerToString(MantVal1,MS1);
                   END;
      S:=ZeroPad+MS1+MS2;
END;




GLOBAL
PROCEDURE RealToString( R:DOUBLE; Sf:INTEGER; VAR S:STRING );

CONST  MaxSf=16;  MinSf=2;  ExpLen=5;

VAR Negative,Fixed:BOOLEAN;    MantStr,ExpStr,EStr,PlusStr,MinusStr:STRING;
    ExpVal,ChrCnt,ChrPos,DecPlaces,PntPos,MantLen:INTEGER;

BEGIN EStr:='E'; PlusStr:='+'; MinusStr:='-';
      IF Sf>MaxSf THEN Sf:=MaxSf;
      IF Sf<MinSf THEN Sf:=MinSf;
      Negative:=(R<0.0);  R:=ABS(R); ExpVal:=Exponent(R);

      MakeFigString( R,Sf,ExpVal,MantStr);

      IF ExpVal>=(Sf-1)
         THEN Fixed:=( (ExpVal+2)< (Sf+ExpLen) )
         ELSE IF ExpVal>=0
              THEN Fixed:=TRUE
              ELSE Fixed:=( -ExpVal < ExpLen );

      IF NOT Fixed
         THEN DecPlaces:=Sf-1
         ELSE IF ExpVal<(Sf-1)
              THEN DecPlaces:=Sf-1-ExpVal
              ELSE BEGIN DecPlaces:=1;
                         FOR ChrCnt:=1 TO ExpVal-Sf+2
                             DO MantStr:=MantStr+'0';
                   END;

      MantStr:=MantStr+' '; 
      MantLen:=Length(MantStr);  {continued over page}
      PntPos:=MantLen-DecPlaces; 
      FOR ChrPos:=MantLen DOWNTO (PntPos+1)
          DO MantStr[ChrPos]:=MantStr[ChrPos-1];
      MantStr[PntPos]:='.';
      ChrPos:=Length(MantStr);
      WHILE (MantStr[ChrPos]='0') AND (ChrPos>PntPos+1)
            DO BEGIN Delete(MantStr,ChrPos,1); ChrPos:=ChrPos-1; END;
      WHILE (MantStr[1]='0') AND (MantStr[2]<>'.')
            DO Delete(MantStr,1,1);
      IF Fixed THEN ExpStr:=''
               ELSE BEGIN IntegerToString( ExpVal, ExpStr );
                          IF ExpVal>0 THEN ExpStr:=EStr+PlusStr+ExpStr
                                      ELSE ExpStr:=EStr+ExpStr;
                    END;
      IF Negative THEN S:=MinusStr+MantStr+ExpStr
                  ELSE S:=MantStr+ExpStr;
END;


#ifdef OSF1

END.

#endif

