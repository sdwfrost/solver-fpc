
{******************************************************************************}
{*                                                                            *}
{*                                  TurboP.p                                  *}
{*                                                                            *}
{*                Implementation for Turbo/Sun compatibility module           *}
(*                Ported back to run under MicroSoft Windows                  *)
{*                                                                            *}
{*  Author: WSC Gurney                                  Last Update:7/9/94    *}
{*  Revision : S. Tobia                                                       *}
{******************************************************************************}


UNIT TurboP;



INTERFACE

USES Wincrt;

{******************************************************************************}
{*                              TYPE DEFINITIONS                              *}
{******************************************************************************}

TYPE PTR      = Pointer;            {Shorten universal pointer type name      }
     IOErrorCode =(IO_NoError,IO_FileNotFound,IO_PathNotFound,
                   IO_TooManyOpenFiles,IO_FileAccessDenied,IO_InvalidFileHandle,
                   IO_InvalidFileAccessCode,IO_DiskReadError,IO_DiskWriteError,
                   IO_FileNotAssigned,IO_InactiveFile,IO_ReadOnOpenForWriting,
                   IO_WriteOnOpenForReading,IO_DataRealRead);


VAR argc:INTEGER; 
    OutPath,BlankLine:STRING;
    







{******************************************************************************}
{*                                                                            *}
{*                     STRING HANDLING ROUTINES                               *}
{*                                                                            *}
{******************************************************************************}
{*                                                                            *}
{* PROC Trim(S)              - remove all leading and trailing spaces from S  *}
{* PROC IntVAL(S,I,Ep)       - convert string S to integer I. Success -> Ep=0 *}
{*                             failure --> Ep=posn of char causing failure    *}
{* PROC DblVAL(S,D,Ep)       - convert string S to integer D. Success -> Ep=0 *}
{*                             failure --> Ep=posn of char causing failure    *}
{* PROC IntegerToString(I,S) - convert integer I to string S                  *}
{* PROC RealToString(R,S)    - convert double R to string S                   *}
{*                                                                            *}
{******************************************************************************}

         
PROCEDURE Trim( VAR S:String );
FUNCTION  Index(Str:String;SubStr:String):INTEGER;
PROCEDURE DblVAL( S:STRING; VAR R:DOUBLE; VAR ErrPos:INTEGER );   
PROCEDURE IntVAL( S:STRING; VAR I:INTEGER; VAR ErrPos:INTEGER );   
PROCEDURE IntegerToString( I:LONGINT; VAR S:STRING );              
PROCEDURE RealToString( R:DOUBLE; Sf:INTEGER; VAR S:STRING );
FUNCTION  isnan(Num:DOUBLE):INTEGER;
FUNCTION  isinf(Num:DOUBLE):INTEGER;






{*****************************************************************************}
{*                                                                           *}
{*                      IO Error Handling Routines                           *}
{*                                                                           *}
{*****************************************************************************}

PROCEDURE argv(an:INTEGER;VAR Argument:STRING);

PROCEDURE IOErrorChecksON;                                          
PROCEDURE IOErrorChecksOFF;                                          
FUNCTION LastIOErrorCode:IOErrorCode; 
                              
FUNCTION FileExists( Name:STRING ):BOOLEAN;
FUNCTION Power(X,P:DOUBLE):DOUBLE;

IMPLEMENTATION


VAR IOErrChecksAreON:BOOLEAN;


PROCEDURE argv;
BEGIN Argument:= ParamStr(an);END;

PROCEDURE IOErrorChecksOFF;
BEGIN IOErrChecksAreON:=FALSE; END;



PROCEDURE IOErrorChecksON;
BEGIN IOErrChecksAreON:=TRUE; END;



FUNCTION LastIOErrorCode;

VAR Code : Word;

BEGIN Code:=IOResult;
      CASE Code OF
           0   : LastIOErrorCode:=IO_NoError;
           1   : LastIOErrorCode:=IO_FileNotFound;
           3   : LastIOErrorCode:=IO_PathNotFound;
           4   : LastIOErrorCode:=IO_TooManyOpenFiles;
           5   : LastIOErrorCode:=IO_FileAccessDenied;
           6   : LastIOErrorCode:=IO_InvalidFileHandle;
           12  : LastIOErrorCode:=IO_InvalidFileAccessCode;
           100 : LastIOErrorCode:=IO_DiskReadError;
           101 : LastIOErrorCode:=IO_DiskWriteError;
           102 : LastIOErrorCode:=IO_FileNotAssigned;
           103 : LastIOErrorCode:=IO_InactiveFile;
           104 : LastIOErrorCode:=IO_ReadOnOpenForWriting;
           105 : LastIOErrorCode:=IO_WriteOnOpenForReading;
           106 : LastIOErrorCode:=IO_DataRealRead; (*Could also be Integer*)
      END;

END;



FUNCTION FileExists {( N:STRING ):BOOLEAN };
                                     
VAR f:File; exists,ECOSave:BOOLEAN;

BEGIN ECOSave:=IOErrChecksAreON;
      IF ECOSave THEN BEGIN IOErrorChecksOFF; {$I-} END;
      Assign(f,Name);
      Reset(f);
      exists:=(LastIOErrorCode=IO_NoError) AND (Length(Name)>0);
      IF exists THEN Close(f);    
      FileExists:=exists;
      IF ECOSave THEN BEGIN IOErrorChecksON; {$I+} END;
END;


PROCEDURE Trim{( VAR S:String )};

BEGIN IF Length(S)>0
      THEN WHILE (length(S)>0) AND (S[1]=' ') DO Delete(S,1,1);
      IF Length(S)>0
      THEN WHILE (length(S)>0) AND (S[length(S)]=' ')
           DO Delete(S,length(S),1);
END;


FUNCTION Power;{(X,P:DOUBLE):DOUBLE;}

VAR Res:DOUBLE;

BEGIN Res:=0;
      IF ((Trunc(P) <> P) AND (X<0)) OR ((P<0) AND (X=0))
      THEN WriteLn('Undefined result at ',X:6:2,' to the power of ',P:6:2)
      ELSE IF X=0.0
           THEN Res:=0.0
           ELSE BEGIN Res:= exp( ABS(P)*Ln(ABS(X)) );
                      IF (X<0.0) AND ( ODD(Trunc(P)) )
                      THEN Res:=Res * -1;
                      IF P<0.0 THEN Res:=1/Res;
                END;
      Power:=Res;
END;


FUNCTION  Index;{(Str:String;SubStr:String):INTEGER;}
BEGIN
    Index:=Pos(SubStr,Str);
END;

PROCEDURE DblVAL{( S:STRING; VAR R:DOUBLE; VAR ErrPos:INTEGER )};
BEGIN
  VAL(S,R,ErrPos);
END;


PROCEDURE IntVAL{( S:STRING; VAR I:INTEGER; VAR ErrPos:INTEGER )};
BEGIN
    VAL(S,I,ErrPos);
END;



PROCEDURE IntegerToString{( I:LONGINT; VAR S:STRING )};

BEGIN  Str(I,S); END;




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
    MantVal1,MantVal2:LONGINT;  MS1,MS2:STRING;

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




PROCEDURE RealToString;(*( R:DOUBLE; Sf:INTEGER; VAR S:STRING )*)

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
      MantLen:=Length(MantStr);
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



FUNCTION isnan;{(Num:DOUBLE):BOOLEAN;}

TYPE EightBytes = RECORD CASE Boolean OF
                        TRUE : (Data:DOUBLE);
                        FALSE: (low,high:LongInt);
                  END;

CONST MaxDouble:DOUBLE    = 1.7E308;     {the tpw manual says that the minimum positive number
                                          is 5.0E-324 but from experiment this is rounded to zero}
      MinPosDouble:DOUBLE = 5.0E-308;  {5.0E-324}
      MinDouble:DOUBLE    = -1.7E308;
      MaxNegDouble:DOUBLE = -5.0E-308; {5.0E-324}

VAR Bytes:EightBytes;
    E:LongInt;
    F20:LongInt;

BEGIN isnan:=0;
      Bytes.Data:=Num;
      Bytes.Data:=MaxNegDouble;
      E:=(Bytes.High SHL 1) SHR 21;
      F20:=(Bytes.High AND $000FFFFF);
      IF (E=2047) AND ((Bytes.Low<>0) OR (F20<>0) )
      THEN isnan:=1;
      IF (Num>0) AND ((Num>MaxDouble) OR (Num<MinPosDouble)) THEN isnan:=1;
      IF (Num<0) AND ((Num<MinDouble) OR (Num>MaxNegdouble)) THEN isnan:=1;

END;




FUNCTION isinf;{(Num:DOUBLE):INTEGER;}

TYPE EightBytes = RECORD CASE Boolean OF
                        TRUE : (Data:DOUBLE);
                        FALSE: (low,high:LongInt);
                  END;


VAR Bytes:EightBytes;
    E,F20:LongInt;

BEGIN isinf:=0;
      Bytes.Data:=Num;
      E:=(Bytes.High SHL 1) SHR 21;
      F20:=(Bytes.High AND $000FFFFF);
      IF (E=2047) AND ((Bytes.Low=0) AND (F20=0))
      THEN isInf:=1;
END;





PROCEDURE GetOutputPath;

VAR Ind,Count:INTEGER;

BEGIN OutPath:=ParamStr(0);
      Ind:=0;
      FOR Count:=1 TO 2
      DO REPEAT Ind:=Ind+1;
         UNTIL OutPath[Ind]='\';
      Delete(OutPath,Ind,Length(OutPath));
      FOR Count:=1 TO Ind
      DO IF OutPath[Count] IN ['A'..'Z'] THEN OutPath[Count]:=CHR( 32 + ORD( OutPath[Count] ) );
END;

BEGIN IOErrChecksAreON:=TRUE;
      argc:=ParamCount+1;
      GetOutputPath;
      BlankLine:='';
      WHILE Length(BlankLine)<=50 DO BlankLine:=BlankLine+' ';
END.