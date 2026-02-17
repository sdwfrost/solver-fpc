{****************************************************************************}
{*                                                                          *}
{*                        Program Template ITERATOR                         *}
{*                                                                          *}
{*                                                                          *}
{*           Solves User-Defined Coupled,  Difference Equations             *}
{*                            Window 3.1 version                            *}
{*                                                                          *}
{*                                              Last Revised: 17/11/95      *}
{*      Author: W. S. C. Gurney                                             *}
{*              S Tobia                                                     *}
{*      Copyright 1991-1995:     STAMS                                      *}
{*                               Strathclyde University                     *}
{*                               GLASGOW G1 1XH, Scotland, U.K.             *}
{*                                                                          *}
{****************************************************************************}

program Iterator(input,output);

{****************************************************************************}
{*      Various service routines - mainly graphics, screen and file IO      *}
{****************************************************************************}

#include "TurboP.def"
#include "WinLib.def"
#include "PlotLib.def"
#include "MxFiler.def"

{*****************************************************************************}
{*                       User Constant Definitions                           *}
{*****************************************************************************}

#include "itercons.inc"

{*****************************************************************************}
{*                        Global Type Definitions                            *}
{*****************************************************************************}

TYPE StNo = 1..NoofStaVar;   SVEC = ARRAY[StNo] OF DOUBLE;
     HsNo = 1..NoofHisVar;   HVEC = ARRAY[HsNo] OF DOUBLE;
     OpNo = 1..NoofOptVar;   OVEC = ARRAY[OpNo] OF DOUBLE;
     PlNo = 1..NoofPltVar;   PVEC = ARRAY[PlNo] OF DOUBLE;
     CfNo = 1..NoofCoeffs;   CVEC = ARRAY[CfNo] OF DOUBLE;

     DispType= (TimePlot,PhasePlot,VectorPlot);

     MPAD = RECORD   his:HVEC;  opt:OVEC;  plt:PVEC  END;
     CREC = RECORD DispMode:DispType;  EraseLastDist:BOOLEAN;
		   Xmx,Xmn,Ymx,Ymn:ARRAY[DispType] OF DOUBLE;
		   tmax,tmin,LstTimeLabel,MaxLag,acc:DOUBLE;  
                   OpInt,VmImn,VmImx:INTEGER;
	    END;

     PntVec = RECORD S:ARRAY[StNo] OF ScreenPoint;
		     M:ARRAY[PlNo] OF ScreenPoint
	      END;
     DtaVec = RECORD S:ARRAY[StNo] OF DataPoint;
		     M:ARRAY[PlNo] OF DataPoint;
	      END;

     EvalPntType = (IncStart,IncCenter,IncEnd);
     IncInfoRec  = RECORD TimeStep:DOUBLE;  EvalPnt:EvalPntType; END;




{*****************************************************************************}
{*     Forward declarations of PastValue, PastTime,                          *}
{*     for use in SOLVDEFS.INC ,RINGBUF.SLV and SOLVCOM.SLV                  *}
{*****************************************************************************}

FUNCTION PastValue( Vn:HsNo; PastTime:LONGINT) : DOUBLE;              FORWARD;
PROCEDURE Abort( m:STRING );                                          FORWARD;



{****************************************************************************}
{*                            Global Variables                              *}
{****************************************************************************}

VAR Time                                        : DOUBLE;
    opcount,Vn                                  : INTEGER;
    FileRow                                     : LONGINT;
    MfileName,TfileName,TminStr                 : STRING;
    CalParams                                   : CREC;
    NoScales                                    : ARRAY[DispType] OF BOOLEAN;
    ok,mopen,topen,newcalc,newinit              : BOOLEAN;
    done,cont,halted,OverFlow                   : BOOLEAN;
    mxf                                         : MxFilid;
    txf                                         : text;
    coeffs                                      : CVEC;
    state,laststate,Value,initstate,template    : SVEC;   
    L_P                                         : PntVec;
    memo                                        : MPAD;
    plotmap                                     : PlotInfo;
    CurIncInfo                                  : IncInfoRec;
    CurDispMode                                 : DispType;
    OpWin                                       : WinRec;
    
{****************************************************************************}
{*                      User Problem Definitions                            *}
{****************************************************************************}

#include "iterdefs.inc"


{****************************************************************************}
{*              Procedures common to all SOLVER variants                    *}
{****************************************************************************}

#include "solvcom.slv"





















{****************************************************************************}
{*                    Ring Buffer Service Routines                          *}
{****************************************************************************}

#include "itering.slv"



PROCEDURE WriteLogo( VAR BoxBot:INTEGER );

VAR BoxWd,BoxHt,BoxCentX,BoxCentY,BoxTop,BoxLt,BoxRt:INTEGER;
    MesY,BannerX,BannerY                            :INTEGER;
    NormFont:PTR; NormBgd,NormFgd:ColorID;  Os:STRING;

BEGIN OpWin.CenterMessages:=TRUE;
      OpWin.BoxMessages:=FALSE;
      SaveCurFont(OpWin,NormFont);
      SetFont(OpWin,BannerFont);
      NormFgd:=OpWin.Fgd; NormBgd:=OpWin.Bgd;
      IF BnrChrHt=0
        THEN BnrChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);
      BoxWd:=ROUND( 2.0*TextWidth('ITERATOR', OpWin ) );
      BoxHt:=ROUND( 4.0*BnrChrHt );
      BoxCentX:=OpWin.MaxWidth DIV 2;
      BoxCentY:=ROUND( 0.2*OpWin.MaxHeight );
      BoxTop:=BoxCentY-(BoxHt DIV 2);
      BoxBot:=BoxTop+BoxHt;
      BoxLt:=BoxCentX-(BoxWd DIV 2 );
      BoxRt:=BoxLt+BoxWd;
      BannerX:=BoxCentX;
      BannerY:=BoxTop+ROUND(1.0*BnrChrHt);

      SetColor(OpWin,OpWin.MsgFillColor);
      FillRectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,OpWin.MsgBdrColor);
      Rectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,NormFgd);
      DisplayMessage(OpWin,'ITERATOR',BannerX,BannerY);
      SetFont(OpWin,NormFont);
      MesY:=BannerY+ROUND(1.0*BnrChrHt);
      DisplayMessage(OpWin,'Rev '+Version,BannerX,MesY);
      MesY:=BoxBot-ROUND(1.5*NrmChrHt);
      DisplayMessage(OpWin,'Iterative Difference Evaluator',BannerX,MesY);
      OpWin.MsgFillColor:=NormBgd;
END;





















PROCEDURE WriteConsts( BoxBot:INTEGER );

VAR MesY,MesX,Cx1,Cx2,Cx3,Cx4,Cx5:INTEGER;    Os:STRING;

BEGIN {MesY:=BoxBot+ROUND(6.0*NrmChrHt);}
      MesY:=BoxBot+ROUND(3.0*NrmChrHt);     {Sun->PC}
      MesX:=OpWin.MaxWidth DIV 2;
      OpWin.BoxMessages:=TRUE;
      DisplayMessage(OpWin,'CURRENT CONSTANTS',MesX,MesY);
      OpWin.BoxMessages:=FALSE;
      Cx1:=OpWin.MaxWidth DIV 5; Cx2:=MesX;
      Cx3:=OpWin.MaxWidth-Cx1;
      MesY:=MesY+ROUND(2.5*NrmChrHt);
      IntegerToString(NoofStaVar,Os); Os:='NoOfStaVar = '+Os;
      DisplayMessage(OpWin,Os,Cx1,MesY);
      IntegerToString(NoofHisVar,Os); Os:='NoOfHisVar = '+Os;
      DisplayMessage(OpWin,Os,Cx2,MesY);
      IntegerToString(NoofOptVar,Os); Os:='NoOfOptVar = '+Os;
      DisplayMessage(OpWin,Os,Cx3,MesY);
      Cx4:=(Cx1+Cx2) DIV 2;  Cx5:=(Cx2+Cx3) DIV 2;
      MesY:=MesY+ROUND(1.5*NrmChrHt);
      IntegerToString(NoofCoeffs,Os); Os:='NoOfCoeffs = '+Os;
      DisplayMessage(OpWin,Os,Cx4,MesY);
      IntegerToString(RingBufLen,Os); Os:='RingBufLen = '+Os;
      DisplayMessage(OpWin,Os,Cx5,MesY);

      OpWin.CenterMessages:=TRUE;
      MesY:=OpWin.MaxHeight - LineHt;
      DisplayMessage(OpWin,'Copyright 1991,92: STAMS Glasgow',MesX,MesY);
END;



PROCEDURE TITLEPAGE( VAR mf,tf:STRING;  VAR mfo,tfo:BOOLEAN );

VAR okay:BOOLEAN; B:WinSetRec; BoxBot,Lh:INTEGER; NrmBgd:ColorID;

BEGIN NrmBgd:=OpWin.Bgd;
      Clear(OpWin);           SaveState(OpWin,B);
      WriteLogo(BoxBot);      WriteConsts(BoxBot);
      WITH OpWin
      DO REPEAT MsgFillColor:=NrmBgd;   BoxMessages:=FALSE;
                OpenResultsFile(mf,mfo);
                OpenParamFile(tf,tfo);            
                CenterMessages:=TRUE;   MsgFillColor:=B.Mfill;
                BoxMessages:=TRUE;      NullStart:=TRUE;
                EraseOnExit:=TRUE;     {Sun->PC}
                GetBoolean(OpWin,okay,'Files OK ',WinCenX,LqY);
                IF (NOT okay) THEN
                BEGIN IF mfo THEN BEGIN CloseMX(mxf); mfo:=FALSE;  END;
                      IF tfo THEN BEGIN close(txf); tfo:=FALSE; END;
                END;
                NullStart:=FALSE;
      UNTIL okay;
      RestoreState(OpWin,B);
      Clear(OpWin);
END;









PROCEDURE GETCALPARAMS( VAR Cp:CREC );

CONST RC_Ch=39;   {29}

VAR cti:DOUBLE; B:WinSetRec; RcX,LineY,itmin,itmax,icti:INTEGER;
    Os,Ms:STRING; NrmBgd:ColorID; EntryNullStart:BOOLEAN;

BEGIN SaveState(OpWin,B);
      WITH OpWin,Cp
      DO BEGIN NrmBgd:=Bgd;            EntryNullStart:=NullStart;
               MsgFillColor:=NrmBgd;   EraseOnExit:=FALSE;
               LineY:=ROUND(NrmChrHt*2.0);
               RcX:=MaxWidth - RC_Ch*NrmChrWd;
               BoxMessages:=TRUE;      CenterMessages:=TRUE;
               Os:='CALCULATION PARAMETERS';
               DisplayMessage(OpWin,Os,WinCenX,LineY);
               BoxMessages:=FALSE;     CenterMessages:=FALSE;
               LineY:=LineY+ROUND(NrmChrHt*3.0);
               Os:='Start time = ';
               itmin:=round(tmin);
               NullStart:=FALSE;
               GetInteger(OpWin,itmin,6,Os,LmX,LineY);
               NullStart:=FALSE;
               tmin:=itmin;
               NullStart:=EntryNullStart;
               Os:='Halt time = ';
               itmax:=round(tmax);
               REPEAT GetInteger(OpWin,itmax,6,Os,LmX+(25*NrmChrWd),LineY);
                      IF itmax<(itmin+1) THEN Beep;
                      tmax:=itmax;
               UNTIL tmax>=tmin+1;
               cti:=OpInt;
               Os:='Output time increment = ';
               EraseOnExit:=TRUE;
               icti:=Trunc(cti);                  
               NullStart:=FALSE;
               REPEAT GetInteger( OpWin,icti,6,Os,RcX+(5*NrmChrWd),LineY);
                      IF icti<=0 THEN Beep;
                      OpInt:=icti;
                      cti:=OpInt;
                      IntegerToString(icti,Ms);
                      Ms:=Os+Ms;
                      WHILE Length(Ms)<36 DO Ms:=Ms+' ';
                      DisplayMessage(OpWin,Ms,RcX+(5*NrmChrWd),LineY);
               UNTIL OpInt>0;
               NullStart:=EntryNullStart;
         END;
      RestoreState(OpWin,B);
END;

















PROCEDURE ALLTOFILE( VAR ca:CVEC; VAR cp:CREC );

VAR cn:INTEGER; OS,N1,N2,N3,N4,N5,N6:STRING;

BEGIN IntegerToString(NoofStaVar,N1);  IntegerToString(NoofHisVar,N2);
      IntegerToString(NoofOptVar,N3);  IntegerToString(NoofPltVar,N4);
      IntegerToString(NoofCoeffs,N5);  IntegerToString(RingBufLen,N6);
      WRITELN(txf); WRITELN(txf); WRITELN(txf);  WRITELN(txf);
      WRITE(txf,' Iterator Rev 1.0');
      WRITELN(txf);WRITELN(txf);
      WRITELN(txf,' CONSTANTS'); WRITELN(txf);
      OS:='  NoOfStaVar='+N1+'     NoOfHisVar='+N2;
      OS:=OS+'     NoOfOptVar='+N3+'     NoOfPltVar='+N4;
      WriteLn(txf,OS);  WriteLn(txf);
      OS:='          NoOfCoeffs='+N5;
      OS:=OS+'                     RingBufLen='+N6;
      WriteLn(txf,OS);
      WRITELN(txf); WRITELN(txf); WRITELN(txf);
      WRITELN(txf,' CALCULATION PARAMETERS'); WRITELN(txf);
      WITH cp DO
      BEGIN WRITELN(txf,'  Calculation timestep= 1');
            WRITELN(txf,'  Output timestep     = ',N2);
      END;

      WRITELN(txf); WRITELN(txf); WRITELN(txf);
      WRITELN(txf,' COEFFICIENTS'); WRITELN(txf);
      FOR cn:=1 TO NoofCoeffs DO
      BEGIN IntegerToString(cn,OS);
            RealToString(ca[cn],6,N1);
            OS:='  C['+OS;            
            IF cn<10 THEN OS:=OS+'] = '+N1 
                     ELSE OS:=OS+']= '+N1;
            WHILE Length(OS)<17 DO OS:=OS+' ';
            Write(txf,OS); 
            IF ( ( cn MOD 3) = 0 ) THEN WRITELN(txf);
      END;
      WRITELN(txf); WRITELN(txf);  WRITELN(txf);  WRITELN(txf);
      RealToString(cp.tmin,6,N5);
      WRITE(txf,' RUN: from t = ',N5);
END;


























PROCEDURE InitIterator;

VAR Cdm:DispType; Cn:INTEGER;

BEGIN CntMsg:='Continue Iterating ';
      CalParams.OpInt:=1;
      CalParams.tmin:=0.0;
      StartDisplay; CurWinName:='ITERATOR Rev '+Version;
      LoadFont(BannerFontName,BannerFont);
      OpenWindow(OpWin,OpWinLeft,OpWinTop,OpWinWidth,OpWinHeight);

      Palette[0]:=OpWin.Bgd;
      IF MonoDisplay
      THEN FOR Cn:=1 TO MaxColor DO Palette[Cn]:=OpWin.Fgd
      ELSE 
      BEGIN Palette[1]:=GetColorID(Color1);   Palette[2]:=GetColorID(Color2);
            Palette[3]:=GetColorID(Color3);   Palette[4]:=GetColorID(Color4);
            Palette[5]:=GetColorID(Color5);   Palette[6]:=GetColorID(Color6);
            Palette[MaxColor]:=OpWin.Fgd;
      END; 
  
      OpWin.NullStart:=TRUE;        AlarmStr:='';           RptStr:='';
      MfileName:='';                TfileName:='';          FileRow:=0;
      RingBufferAllocated:=FALSE;   Time:=0.0;

      NrmChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);
      NrmChrWd:=TextWidth(' ',OpWin);              BnrChrHt:=0;
      LmX:=Round(Lm_Ch*NrmChrWd);  RptX:=LmX;   CntX:=LmX;
      ColDspX:=Round(Col_Dsp_Ch*NrmChrWd);
      WinCenX:=OpWin.MaxWidth DIV 2;
      LqY:=OpWin.MaxHeight - Round(Lo_Q_Ht_Ch*NrmChrHt);
      RptY:=Round(Rpt_Dsp_Ch*NrmChrHt);
      CntY:=Round(Cnt_Dsp_Ch*NrmChrHt);
      LineHt:=Round(NrmChrHt*Line_Ht_Ch);
      FOR Cdm:=TimePlot TO VectorPlot DO NoScales[Cdm]:=TRUE;
      WITH CalParams DO BEGIN OpInt:=1; DispMode:=TimePlot; END;
END;





























{*****************************************************************************}
{*                               MAIN PROGRAM                                *}
{*****************************************************************************}

VAR dummy:KeyStr;

BEGIN InitIterator;

      WITH CalParams DO
      REPEAT {***************************************************************}
             {*                        Calculation                          *}
             {***************************************************************}

             TITLEPAGE( MfileName, TfileName, mopen, topen );
             done:=FALSE; halted:=FALSE;
             opcount:=0;
	     FileRow:=1;
             CalParams.tmin:=0.0;

             REPEAT {*******************************************************}
                    {*                 Setup Dialog                        *}
                    {*******************************************************}

                    GETCALPARAMS( CalParams );
		    GETCOEFFS( coeffs );
                    Init_RingBuffer( RingBufLen, HBInfo,tmin,1.0, coeffs );
                    SET_NULL_STATE( template );

                    Get_Initial_State( template, coeffs );
                    DISPLAY_INITIAL_STATE( initstate, template );
                    state:=initstate;
		    Time:=CalParams.tmin;
		    LstTimeLabel:=CalParams.tmin;
		    OpWin.NullStart:=TRUE;
                    OpWin.CenterMessages:=TRUE;
                    {GetBoolean( OpWin, ok,'Set up OK ',WinCenX,LqY);}
                    GetBoolean( OpWin,ok,'Set up OK ',WinCenX,LqY+30); {Sun->PC}
                    OpWin.NullStart:=FALSE;
             UNTIL ok;
             Clear(OpWin);
             Get_Memo( memo, state, coeffs, Round(Time));
             WriteHistory( HBInfo, memo, Time );
             IF mopen THEN FILEOUT( Time, memo, FileRow );
             IF topen THEN ALLTOFILE( coeffs,CalParams );

	     MakeFrame( plotmap, CalParams);
             FstPlt(CalParams,L_P,memo,state,Time,plotmap);


















		{continued over page}

             {***************************************************************}
             {*                       Main Iteration Loop                   *}
             {***************************************************************}
             OverFlow:=FALSE;
             WHILE NOT ( done ) DO
             BEGIN Get_Next(Value,state,coeffs,Round(Time));
                   FOR Vn:=1 TO NoofStaVar
		   DO  state[Vn]:=Value[Vn];       
                   Time:=Time+1.0; opcount:=opcount+1;
                   Get_Memo(memo,state,coeffs,Round(Time));
                   WriteHistory(HBInfo,memo,Time);
                   IF opcount>=OpInt THEN
                   BEGIN opcount:=0;
		         PLOTOUT(CalParams,Time,memo,state,L_P,plotmap);
                         IF mopen THEN FILEOUT( Time,memo,FileRow);
                         IF Damaged(OpWin) THEN CopyFromShadow(OpWin);
                         halted := KeyPressed(OpWin);
                   END;
                   IF halted OR (Time>=tmax) OR OverFlow THEN
                   BEGIN REPORT( Time, FileRow-1, MfileName );
      			 OpWin.NullStart:=TRUE;
                         GetBoolean( OpWin, done, CntMsg,CntX,CntY );
                         done:=NOT done; OpWin.NullStart:=FALSE;
                         IF NOT done THEN
                         BEGIN EraseMessage(OpWin,RptStr,RptX,RptY);
			       tmin:=Time;
                               GetNewStopTime(tmax,tmin,1.0,OpInt);
                               CHANGEMXFILE( MfileName,FileRow,mopen);
                               IF topen 
                               THEN BEGIN RealToString(tmin,6,TminStr);
                                          WRITE(txf,' RUN: from t = ',TminStr);
                                    END;
			       MakeFrame( plotmap, CalParams);
                               FstPlt(CalParams,L_P,memo,state,Time,plotmap);
                               halted:=FALSE;
                         END;
                   END;
             END;            
             IF topen THEN close(txf);    topen:=FALSE; 
             IF mopen THEN CloseMX(mxf);  mopen:=FALSE;
	     OpWin.NullStart:=TRUE;
             GetBoolean(OpWin,newcalc,'New calculation ',CntX,CntY );
	     OpWin.NullStart:=FALSE;
      UNTIL NOT newcalc;
      CloseWindow(OpWin);

END.
