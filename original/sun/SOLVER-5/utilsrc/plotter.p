{****************************************************************************}
{*                                                                          *}
{*                          MXfile Program PLOTTER                          *}
{*                                                                          *}
{*   Plots Up To 10 Curves, Each Curve Defined by 2 Columns of an MX file   *}
{*                      Taken Between Selected Rows                         *}
{*                              SUN X11 Version                             *}
{*                                                                          *}
{*                                               Last Revised: 17/11/95     *}
{*      Author: W. S. C. Gurney                                             *}
{*      Updated: G Watt                                                     *}
{*      Copyright 1986 - 95  :   STAMS                                      *}
{*                               Strathclyde University                     *}
{*                               GLASGOW G1 1XH, Scotland, U.K.             *}
{*                                                                          *}
{****************************************************************************}
program PLOTTER;


{****************************************************************************}
{*                           DEPENDENCIES                                   *}
{****************************************************************************}
#include "TurboP.def"
#include "MxFiler.def"
#include "WinLib.def"
#include "PlotLib.def"
#include "PsPlot.def"



{***************************************************************************}
{*                        CONSTANT DEFINITIONS                             *}
{***************************************************************************}

CONST BannerFontName = 'BANNERFONT';
 
      MaxColor = 7;                   MaxCurves=10;

      Color1 = 'White';               Color2 = 'Cyan';
      Color3 = 'Magenta';             Color4 = 'Green';
      Color5 = 'Red';                 Color6 = 'Yellow';

      OpWinTop       = 100;           OpWinLeft      = 100;
      OpWinWidth     = 800;           OpWinHeight    = 600;

      FrmHeight      = 0.7;           FrmWidth    = 0.8;
      FrmBotMarg     = 0.1;           FrmLeftMarg = 0.15;

      Lm_Ch          = 2.0;           Col_Dsp_Ch  = 12.0;
      Lo_Q_Ht_Ch     = 5.0;           Rpt_Dsp_Ch  = 1.0;
      Cnt_Dsp_Ch     = 3.5;           Line_Ht_Ch  = 1.5;

      CurveTableLine = 5;             PntsPerSeg  = 25;

      RptMenu ='OPTIONS: S)ame file, N)ew file, Q)uit ';
      CtMenu  ='OPTIONS: G)et next curve, A)lter this curve, F)inish table ';
      CfMenu  ='OPTIONS: A)lter this curve, F)inish table ';
 

 






{**************************************************************************}
{*                        TYPE DEFINITIONS                                *}
{**************************************************************************}

TYPE WinSetRec = RECORD Mfill,Mtxt,Mbdr,Dfill : ColorID;
                        CntMs,BxMs,EoE,NulSt  : BOOLEAN;
                        GdChr                 : CharSet;
                 END;
     PalArray  = ARRAY[0..MaxColor] OF ColorID;



TYPE Dir     =  (Horiz,Vert);
     CurvParams = RECORD XCol,YCol,StartRow,EndRow : LONGINT;
                         JoinUp,MarkPoints         : BOOLEAN;
                         Symbol                    : MarkType;
                  END;
     Ctable     = ARRAY[1..MaxCurves] OF CurvParams;
     FileParams = RECORD name                     : String;
                         mxf                      : MxFilid;
                         rows,cols                : LONGINT;
                         FirstRowUsed,LastRowUsed : LONGINT;
                         ncurves                  : LONGINT;
                  END;
      TblHdr    = ARRAY[1..7] OF String;





{*************************************************************************}
{*                           GLOBAL VARIABLES                            *}
{*************************************************************************}

VAR RptSel,plotter_kind                           :CHAR;
    NrmChrHt,BnrChrHt,NrmChrWd,ColDspX,WinCenX    :INTEGER; 
    LmX,CntX,RptX,CntY,LqY,RptY,IntrY,LineHt,cn   :INTEGER;
    BannerFont                                    :PTR;
    Palette                                       :PalArray;    
    FilePrompt,plotfn                             :STRING;
    FirstPass,MfileOpen,NullFile                  :BOOLEAN;
    FileSpec                                      :FileParams;
    CurveTable                                    :Ctable;
    PlotMap                                       :PlotInfo;
    OpWin                                         :WinRec;
    UpTblHdr,LwTblHdr                             :TblHdr;
    DefMessageFill                                :ColorID;
    RptChar,CtChar,CfChar                         :CharSet;


















PROCEDURE InitPlotter;

VAR Cn:INTEGER;

BEGIN StartDisplay; CurWinName:='PLOTTER Rev '+Version;
      LoadFont(BannerFontName,BannerFont);
      OpenWindow(OpWin,OpWinLeft,OpWinTop,OpWinWidth,OpWinHeight);
      DefMessageFill:=OpWin.MsgFillColor; 

      Palette[0]:=OpWin.Bgd;
      IF MonoDisplay
      THEN FOR Cn:=2 TO MaxColor DO Palette[Cn]:=OpWin.Fgd
      ELSE 
      BEGIN Palette[1]:=GetColorID(Color1);   Palette[2]:=GetColorID(Color2);
            Palette[3]:=GetColorID(Color3);   Palette[4]:=GetColorID(Color4);
            Palette[5]:=GetColorID(Color5);   Palette[6]:=GetColorID(Color6);
            Palette[MaxColor]:=OpWin.Fgd;
      END;
  
      WITH OpWin DO BEGIN NullStart:=TRUE; BoxMessages:=TRUE; 
                          CenterMessages:=FALSE;
                    END;

      WITH FileSpec DO BEGIN name:=''; rows:=0; cols:=0;  END;

      WITH PlotMap DO BEGIN Title:=' '; XLegnd:=' '; YLegnd:=' '; END;

      UpTblHdr[1]:='Curve';    LwTblHdr[1]:='Number';
      UpTblHdr[2]:='Abscissa'; LwTblHdr[2]:='Column';
      UpTblHdr[3]:='Ordinate'; LwTblHdr[3]:='Column';
      UpTblHdr[4]:='First';    LwTblHdr[4]:='Row';
      UpTblHdr[5]:='Last';     LwTblHdr[5]:='Row';
      UpTblHdr[6]:='Line';     LwTblHdr[6]:='Type';
      UpTblHdr[7]:='Point';    LwTblHdr[7]:='Marker';   

      RptChar:=['N','Q','S','n','q','s'];
      CtChar :=['A','F','G','a','f','g'];
      CfChar :=['A','F','a','f'];  
       
      FirstPass:=TRUE;  MfileOpen:=FALSE;  RptSel:='n';   
                        
      NrmChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);
      NrmChrWd:=TextWidth(' ',OpWin);              BnrChrHt:=0;
      LmX:=Round(Lm_Ch*NrmChrWd);  RptX:=LmX;   CntX:=LmX;
      ColDspX:=Round(Col_Dsp_Ch*NrmChrWd);
      WinCenX:=OpWin.MaxWidth DIV 2;
      LqY:=OpWin.MaxHeight - Round(Lo_Q_Ht_Ch*NrmChrHt);
      RptY:=Round(Rpt_Dsp_Ch*NrmChrHt);
      CntY:=Round(Cnt_Dsp_Ch*NrmChrHt);
      LineHt:=Round(NrmChrHt*Line_Ht_Ch);
END;















PROCEDURE SaveState( VAR W:WinRec; VAR B:WinSetRec );

BEGIN B.Mfill:=W.MsgFillColor;   B.Mtxt:=W.MsgTxtColor;
      B.Mbdr:=W.MsgBdrColor;     B.Dfill:=W.DataFillColor;
      B.CntMs:=W.CenterMessages; B.BxMs:=W.BoxMessages;
      B.EoE:=W.EraseOnExit;      B.NulSt:=W.NullStart;
      B.GdChr:=W.GoodChar;       DisableClipping(W);
END;


PROCEDURE RestoreState( VAR W:WinRec; VAR B:WinSetRec );

BEGIN W.MsgFillColor:=B.Mfill;      W.MsgTxtColor:=B.Mtxt;
      W.MsgBdrColor:=B.Mbdr;        W.DataFillColor:=B.Dfill;
      W.CenterMessages:=B.CntMs;    W.BoxMessages:=B.BxMs;
      W.EraseOnExit:=B.EoE;         W.NullStart:=B.NulSt;
      W.GoodChar:=B.GdChr;          RestoreClipping(W);
END;



PROCEDURE WriteLogo( VAR BoxBot:INTEGER );

VAR BoxWd,BoxHt,BoxCentX,BoxCentY,BoxTop,BoxLt,BoxRt:INTEGER;
    MesY,BannerX,BannerY                            :INTEGER;
    NormFont:PTR; NormBgd,NormFgd:ColorID;

BEGIN OpWin.CenterMessages:=TRUE;    OpWin.BoxMessages:=FALSE;
      SaveCurFont(OpWin,NormFont);   SetFont(OpWin,BannerFont);
      NormFgd:=OpWin.Fgd;            NormBgd:=OpWin.Bgd;
      IF BnrChrHt=0
        THEN BnrChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);

      BoxWd:=ROUND( 2.0*TextWidth('PLOTTER', OpWin ) );
      BoxHt:=ROUND( 4.0*BnrChrHt );
      BoxCentX:=OpWin.MaxWidth DIV 2; BoxCentY:=ROUND( 0.2*OpWin.MaxHeight );
      BoxTop:=BoxCentY-(BoxHt DIV 2); BoxBot:=BoxTop+BoxHt;
      BoxLt:=BoxCentX-(BoxWd DIV 2 ); BoxRt:=BoxLt+BoxWd;
      BannerX:=BoxCentX;
      BannerY:=BoxTop+ROUND(1.0*BnrChrHt);

      SetColor(OpWin,OpWin.MsgFillColor);
      FillRectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,OpWin.MsgBdrColor);
      Rectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,NormFgd);
      DisplayMessage(OpWin,'PLOTTER',BannerX,BannerY);
      SetFont(OpWin,NormFont);
      MesY:=BannerY+ROUND(1.0*BnrChrHt);
      DisplayMessage(OpWin,'Rev '+Version,BannerX,MesY);
      MesY:=BoxBot - ROUND(1.5*NrmChrHt);
      DisplayMessage(OpWin,'MxFile Graph-plotting Utility',BannerX,MesY);
     
      OpWin.MsgFillColor:=NormBgd;

   END;










PROCEDURE WriteDescription( BoxBot:INTEGER );

VAR MesY,MesX:INTEGER;  Os1,Os2,Os3,Os4:STRING;

BEGIN MesY:=BoxBot+ROUND(6.0*NrmChrHt);
      MesX:=OpWin.MaxWidth DIV 2;
      Os1:='Draws up to 10 curves from data in a named MxFile.';
      Os1:=Os1+'  Each curve is defined by';
      Os2:='two columns of the data file.  The co-ordinates of';
      Os2:=Os2+' each point are taken from';
      Os3:='the same row of the file. Each point may be marked ';
      Os3:=Os3+'by a symbol and/or joined';
      Os4:='to its neighbours in the curve by a straight line.';
      Os4:=Os4+'                          ';
                                      DisplayMessage(OpWin,Os1,MesX,MesY);
      MesY:=MesY+ROUND(1.5*NrmChrHt); DisplayMessage(OpWin,Os2,MesX,MesY);
      MesY:=MesY+ROUND(1.5*NrmChrHt); DisplayMessage(OpWin,Os3,MesX,MesY);
      MesY:=MesY+ROUND(1.5*NrmChrHt); DisplayMessage(OpWin,Os4,MesX,MesY);
      OpWin.CenterMessages:=TRUE;
      MesY:=OpWin.MaxHeight - LineHt;
      DisplayMessage(OpWin,'Copyright 1991-1995: STAMS, Glasgow',MesX,MesY);
END;


PROCEDURE OpenInputFile( VAR F:FileParams; VAR mfo:BOOLEAN );

VAR Em,Os,Pad,Space:STRING;   ONS:BOOLEAN;
    HdrY,FileY,ErrY:INTEGER;

BEGIN ONS  :=OpWin.NullStart;
      Space:=' '; Pad:=Space; WHILE Length(Pad)<75 DO Pad:=Pad+Space;
      HdrY :=OpWin.MaxHeight-ROUND(14.0*NrmChrHt);
      ErrY :=HdrY+ROUND(5.0*NrmChrHt);  FileY:=HdrY+ROUND(3.0*NrmChrHt);
      OpWin.CenterMessages:=FALSE;      OpWin.EraseOnExit:=FALSE;
      REPEAT OpWin.BoxMessages:=FALSE;
             GetString(OpWin, F.name,70,'Input <-- ',LmX,FileY);
             OpWin.BoxMessages:=TRUE;
             EraseMessage(OpWin,Pad,LmX,ErrY);
             OpWin.BoxMessages:=FALSE;
             IF (index(F.name,'.mx') = 0) AND NOT (Length(F.name)=0)
                THEN F.name := F.name+'.mx';
             Os:='Input <-- '+F.name;
             DisplayMessage(OpWin,Os,LmX,FileY);
             OpWin.NullStart:=FALSE;
             IF Length(F.name)=0
             THEN mfo:=FALSE
             ELSE BEGIN OpenMX(F.mxf,F.name,F.rows,F.cols);
                        mfo:=(MxResult=0);
                        IF mfo THEN BEGIN Os:='Input <-- '+F.name;
                                          DisplayMessage(OpWin,Os,LmX,FileY);
                                     END
                               ELSE BEGIN Em:='Cant open '+F.name;
                                          OpWin.BoxMessages:=TRUE;    Beep;
                                          DisplayMessage(OpWin,Em,LmX,ErrY);
                                    END;
                  END;
      UNTIL mfo OR (Length(F.name)=0);
      OpWin.NullStart:=ONS;
END;







PROCEDURE TitlePage( VAR F:FileParams;  VAR okay:BOOLEAN );

VAR B:WinSetRec; BoxBot:INTEGER; NrmBgd:ColorID;

BEGIN NrmBgd:=OpWin.Bgd;
      Clear(OpWin);           
      SaveState(OpWin,B);
      WriteLogo(BoxBot); 
      WriteDescription(BoxBot); 
      WITH OpWin
      DO BEGIN MsgFillColor:=NrmBgd;   BoxMessages:=FALSE;
               OpenInputFile(F,okay);
         END;
      RestoreState(OpWin,B);
END;




PROCEDURE InitCurveTable(F:FileParams; VAR C:Ctable);

VAR Cn:INTEGER; 

BEGIN FOR Cn:=1 TO MaxCurves
      DO WITH C[Cn]
         DO BEGIN XCol:=1; 
                  IF Cn<F.cols THEN YCol:=Cn+1 ELSE YCol:=F.cols;
                  StartRow:=1; EndRow:=F.rows;
                  JoinUp:=TRUE; MarkPoints:=FALSE;
                  Symbol:=Triangle;  
            END;
END;

       




FUNCTION Selection( Mnu:STRING; GdResp:CharSet ):CHAR;

VAR WState:WinSetRec; Sel:CHAR;

BEGIN SaveState(OpWin,WState);
      WITH OpWin
      DO BEGIN CenterMessages:=FALSE; BoxMessages:=TRUE; EraseOnExit:=TRUE;
               MsgFillColor:=DefMessageFill; NullStart:=TRUE;
               GoodChar:=GdResp; 
         END;
      GetChar(OpWin,Sel,Mnu,RptX,RptY);
      RestoreState(OpWin,WState);
      Selection:=Sel;
END;














PROCEDURE ColHeads( f:FileParams );

VAR Os,Ns:String; B:WinSetRec;  HdrY,CurX,UpperY,LowerY,Col:INTEGER; 

BEGIN SaveState(OpWin,B);

      OpWin.MsgFillColor:=OpWin.Bgd;
      OpWin.CenterMessages:=TRUE; OpWin.BoxMessages:=TRUE;
      HdrY:=CurveTableLine*LineHt;
      UpperY:=HdrY+2*LineHt;
      LowerY:=UpperY+ROUND(1.2*NrmChrHt);
      Os:=f.name+' has '; 
      IntegerToString(f.rows,Ns); Os:=Os+Ns+' rows and ';
      IntegerToString(f.cols,Ns); Os:=Os+Ns+' cols.';
      WHILE Length(Os)>74 DO Delete(Os,1,1);
      Clear(OpWin); 
      DisplayMessage(OpWin,'CURVE SPECIFICATION TABLE',WinCenX,HdrY); 
      OpWin.MsgFillColor:=DefMessageFill;
      DisplayMessage(OpWin,Os,WinCenX,OpWin.MaxHeight-2*LineHt);
      FilePrompt:=Os;
      OpWin.BoxMessages:=FALSE; 
      OpWin.MsgFillColor:=OpWin.Bgd;                       
      CurX:=LmX+ColDspX DIV 2;
      Col:=1;
      WHILE Col<8
      DO BEGIN DisplayMessage(OpWin,UpTblHdr[Col],CurX,UpperY);
               DisplayMessage(OpWin,LwTblHdr[Col],CurX,LowerY);
               CurX:=CurX+ColDspX;
               Col:=Col+1;
          END;

      RestoreState(OpWin,B);
END;


PROCEDURE HighLight( S:STRING; X,Y:INTEGER );

VAR B:WinSetRec;

BEGIN SaveState(OpWin,B);
      OpWin.MsgFillColor:=OpWin.DataFillColor;
      DisplayMessage(OpWin,S,X,Y);
      RestoreState(OpWin,B);
END;






















PROCEDURE GetPlotType( VAR c:CurvParams;  VAR CurY:INTEGER );

VAR LcX,McX:INTEGER; Vs,Os1,Os2:STRING;   K:KeyStr;

BEGIN LcX:=LmX+ (ColDspX DIV 2) + 5*ColDspX;
      McX:=LcX+ColDspX;
      Os1:='<Space> toggles LINE TYPE,  <CR> accepts curent value';
      Os2:='<Space> toggles POINT MARK,  <CR> accepts curent value';
      DisplayMessage(OpWin,Os1,WinCenX,RptY); 
      WITH c 
      DO BEGIN REPEAT IF NOT JoinUp THEN Vs:='none' ELSE Vs:='solid';
                      HighLight(Vs,LcX,CurY);
                      ReadKey(OpWin,K);
                      IF ORD(K[1])=32 
                         THEN BEGIN JoinUp:=NOT JoinUp;
                                    EraseMessage(OpWin,Vs,LcX,CurY);
                              END
                         ELSE IF ORD(K[1])<>13 THEN Beep;
               UNTIL ORD(K[1])=13;
               DisplayMessage(OpWin,Vs,LcX,CurY);
               DisplayMessage(OpWin,Os2,WinCenX,RptY);
               REPEAT IF NOT MarkPoints 
                        THEN Vs:='none' 
                        ELSE CASE Symbol OF
                                  Dot         : Vs:='point';
                                  Cross       : Vs:='cross';
                                  Triangle    : Vs:='triangle';
                                  Square      : Vs:='square';
                                  OpenCircle  : Vs:='circle';
                                  Diamond     : Vs:='diamond';
                                  
                             END;
                      HighLight(Vs,McX,CurY);
                      ReadKey(OpWin,K);
                      IF ORD(K[1])=32 
                         THEN BEGIN IF NOT MarkPoints
                                    THEN MarkPoints:=TRUE
                                    ELSE IF (Symbol=Cross)
                                         THEN BEGIN MarkPoints:=FALSE;
                                                    Symbol:=Triangle;
                                              END
                                         ELSE IF Symbol=Diamond
                                              THEN Symbol:=Dot
                                              ELSE Symbol:=succ(Symbol);
                                    EraseMessage(OpWin,Vs,McX,CurY);
                              END
                         ELSE IF ORD(K[1])<>13 THEN Beep;
               UNTIL ORD(K[1])=13; 
               DisplayMessage(OpWin,Vs,McX,CurY);                
         END;
      EraseMessage(OpWin,Os2,WinCenX,RptY);
END;














PROCEDURE GetCurveSpecs( VAR f:FileParams; VAR c:Ctable );

VAR CurvNo,CurY,NcX,XcX,YcX,ScX,FcX,RedLineHt,m:INTEGER;  Ns:STRING;
    WBuf:WinSetRec;  TblSel:CHAR;

BEGIN SaveState(OpWin,WBuf);   RedLineHt:=ROUND(1.2*NrmChrHt);
      WITH OpWin DO BEGIN NullStart:=FALSE; MsgFillColor:=Bgd;
                          BoxMessages:=FALSE; CenterMessages:=TRUE;
                          EraseOnExit:=TRUE;
                    END;
      NcX:=LmX+ColDspX DIV 2;  XcX:=NcX+ColDspX;  YcX:=XcX+ColDspX;
      ScX:=YcX+ColDspX;        FcX:=ScX+ColDspX;
      CurvNo:=0; TblSel:='g';
      CurY:=ROUND( (CurveTableLine+3.5)*LineHt);
      REPEAT IF TblSel IN ['G','g'] 
             THEN BEGIN CurvNo:=CurvNo+1;
                        CurY:=CurY+RedLineHt;
                  END;
             IntegerToString(CurvNo,Ns);
             DisplayMessage(OpWin,Ns,NcX,CurY);
             WITH c[CurvNo]
             DO BEGIN REPEAT GetInteger(OpWin,XCol,6,'',XcX,CurY);
                             IF (XCol<1) OR (XCol>f.cols) THEN Beep;
                      UNTIL (XCol>0) AND (XCol<=f.cols);
                      IntegerToString(XCol,Ns);
                      DisplayMessage(OpWin,Ns,XcX,CurY);
                      
                      REPEAT GetInteger(OpWin,YCol,6,'',YcX,CurY);
                             IF (YCol<1) OR (YCol>f.cols) THEN Beep;
                      UNTIL (YCol>0) AND (YCol<=f.cols);
                      IntegerToString(YCol,Ns);
                      DisplayMessage(OpWin,Ns,YcX,CurY);

                      REPEAT GetInteger(OpWin,StartRow,6,'',ScX,CurY);
                             IF (StartRow<1) OR (StartRow>f.rows) 
                                      THEN Beep;
                      UNTIL (StartRow>0) AND (StartRow<=f.rows);
                      IntegerToString(StartRow,Ns);
                      DisplayMessage(OpWin,Ns,ScX,CurY);

                      REPEAT GetInteger(OpWin,EndRow,6,'',FcX,CurY);
                             IF (EndRow<1) OR (EndRow>f.rows) THEN Beep;
                      UNTIL (EndRow>0) AND (EndRow<=f.rows);
                      IntegerToString(EndRow,Ns);
                      DisplayMessage(OpWin,Ns,FcX,CurY);

                      GetPlotType(c[CurvNo],CurY);
                END;
             IF CurvNo<10 THEN TblSel:=Selection(CtMenu,CtChar)
                          ELSE TblSel:=Selection(CfMenu,CfChar);
      UNTIL TblSel IN ['F','f'];
      f.ncurves:=CurvNo;
      f.FirstRowUsed:=c[1].StartRow;  f.LastRowUsed:=c[1].EndRow;
      FOR m:=2 TO f.ncurves
      DO BEGIN IF c[m].StartRow<f.FirstRowUsed 
                         THEN f.FirstRowUsed:=c[m].StartRow;
               IF c[m].EndRow>f.LastRowUsed    
                         THEN f.LastRowUsed:=c[m].EndRow;
         END; 
      OpWin.BoxMessages:=TRUE;   
      EraseMessage(OpWin,FilePrompt,WinCenX,OpWin.MaxHeight-2*LineHt);
      RestoreState(OpWin,WBuf);
END;



PROCEDURE ScanData( VAR P:PlotInfo; VAR f:FileParams; VAR c:Ctable;
                                                     VAR ax,ay:BOOLEAN );

VAR rw,cn:INTEGER; xval,yval:DOUBLE;  Ps,Ns,Space:STRING;

BEGIN  Ps:='Scanning Data: ROW ---> '; Space:=' ';
       WITH P,f DO
       BEGIN IF ax THEN BEGIN DataMinX := NoEntry;
                              DataMaxX := -NoEntry;
                        END;
             IF ay THEN BEGIN DataMinY     := NoEntry;
                              DataMaxY     := -NoEntry;
                        END;
             FOR rw := FirstRowUsed TO LastRowUsed DO
             BEGIN IF (rw MOD 10) = 1
                      THEN BEGIN IntegerToString(rw,Ns); 
                                 WHILE Length(Ns)<6 DO Ns:=Ns+Space;
                                 DisplayMessage(OpWin,Ps+Ns,RptX,RptY);
                           END;
                   FOR cn:=1 TO ncurves DO
                   BEGIN IF ax
                         THEN BEGIN ReadElement(mxf,rw,c[cn].XCol,xval);
                                    IF xval<>NoEntry
                                    THEN BEGIN IF xval>DataMaxX
                                               THEN DataMaxX:=xval;
                                               IF xval<DataMinX
                                               THEN DataMinX:=xval;
                                         END;
                               END;
                         IF ay
                         THEN BEGIN ReadElement(mxf,rw,c[cn].YCol,yval);
                                   IF yval<>NoEntry
                                   THEN BEGIN IF yval>DataMaxY
                                              THEN DataMaxY:=yval;
                                              IF yval<DataMinY
                                              THEN DataMinY:=yval;
                                        END;
                               END;
                    END;
             END;
       END; 
       EraseMessage(OpWin,Ps+Ns,RptX,RptY); 
END;























PROCEDURE ReadXRange( VAR P:PlotInfo; NS:BOOLEAN );

VAR B:WinSetRec;  LcX,RcX,dY:INTEGER;  Prompt,Space:STRING;

BEGIN SaveState(OpWin,B);  OpWin.NullStart:=NS;  OpWin.EraseOnExit:=FALSE;
      Space:=' '; dY:=ROUND(0.5*NrmChrHt);
      Prompt:='X-Range (approx):'; 
      WHILE Length(Prompt)<80 DO Prompt:=Prompt+Space;
      DisplayMessage(OpWin,Prompt,RptX,RptY);
      LcX:=ROUND(0.3*OpWin.MaxWidth);  
      RcX:=ROUND(0.6*OpWin.MaxWidth);
      OpWin.BoxMessages:=FALSE;
      WITH P 
      DO REPEAT GetReal(OpWin,DataMinX,6,'Min = ',LcX,RptY+dY);
                GetReal(OpWin,DataMaxX,6,'Max = ',RcX,RptY+dY);
                IF DataMinX>=DataMaxX THEN Beep;
         UNTIL DataMinX<DataMaxX;
      OpWin.BoxMessages:=TRUE; EraseMessage(OpWin,Prompt,RptX,RptY);
      RestoreState(OpWin,B);
END;



PROCEDURE ReadYRange( VAR P:PlotInfo; NS:BOOLEAN );

VAR B:WinSetRec;  LcX,RcX,dY:INTEGER;  Prompt,Space:STRING;

BEGIN SaveState(OpWin,B);  OpWin.NullStart:=NS;  OpWin.EraseOnExit:=FALSE;
      Space:=' '; dY:=ROUND(0.5*NrmChrHt);
      Prompt:='Y-Range (approx):'; 
      WHILE Length(Prompt)<80 DO Prompt:=Prompt+Space;
      DisplayMessage(OpWin,Prompt,RptX,RptY);
      LcX:=ROUND(0.3*OpWin.MaxWidth);  
      RcX:=ROUND(0.6*OpWin.MaxWidth);
      OpWin.BoxMessages:=FALSE;
      WITH P 
      DO REPEAT GetReal(OpWin,DataMinY,6,'Min = ',LcX,RptY+dY);
                GetReal(OpWin,DataMaxY,6,'Max = ',RcX,RptY+dY);
                IF DataMinY>=DataMaxY THEN Beep;
         UNTIL DataMinY<DataMaxY;
      OpWin.BoxMessages:=TRUE; EraseMessage(OpWin,Prompt,RptX,RptY);
      RestoreState(OpWin,B);
END;























PROCEDURE DisplayScales( P:PlotInfo; F:FileParams);

VAR B:WinSetRec; CurY:INTEGER; XminS,XmxS,YminS,YmxS,Pad,Space:STRING; 
    Xmx,Ymx:DOUBLE; C1,C2,Disp:INTEGER;

BEGIN SaveState(OpWin,B);
      Space:=' '; Pad:=' '; WHILE Length(Pad)<80 DO Pad:=Pad+Space;
      WITH P DO BEGIN RealToString(LabMinX,6,XminS);
                      Xmx:=LabMinX+TicksX*LabIncX; RealToString(Xmx,6,XmxS);
                      RealToString(LabMinY,6,YminS);
                      Ymx:=LabMinY+TicksY*LabIncY; RealToString(Ymx,6,YmxS);
                END;
      CurY:=ROUND((CurveTableLine+6.0)*LineHt);
      CurY:=CurY+F.ncurves*ROUND(1.2*NrmChrHt);
      WITH OpWin 
      DO BEGIN MsgFillColor:=Bgd;  CenterMessages:=TRUE; BoxMessages:=TRUE;
               C1:=MaxWidth DIV 4; C2:=MaxWidth-C1;      Disp:=MaxWidth DIV 6;
               DisplayMessage(OpWin,'FRAME SPECIFICATION TABLE',WinCenX,CurY);
               CurY:=CurY+ROUND(2.0*LineHt);
               BoxMessages:=FALSE;
               DisplayMessage(OpWin,'min',C1-Disp,CurY);
               DisplayMessage(OpWin,'<- X-Range ->',C1,CurY);
               DisplayMessage(OpWin,'max',C1+Disp,CurY);
               DisplayMessage(OpWin,'min',C2-Disp,CurY);
               DisplayMessage(OpWin,'<- Y-Range ->',C2,CurY);
               DisplayMessage(OpWin,'max',C2+Disp,CurY);
               CurY:=CurY+ROUND(1.2*LineHt);
               EraseMessage(OpWin,Pad,WinCenX,CurY);
               DisplayMessage(OpWin,XminS,C1-Disp,CurY);
               DisplayMessage(OpWin,P.PowerX,C1,CurY);
               DisplayMessage(OpWin,XmxS,C1+Disp,CurY);
               DisplayMessage(OpWin,YminS,C2-Disp,CurY);
               DisplayMessage(OpWin,P.PowerY,C2,CurY);
               DisplayMessage(OpWin,YmxS,C2+Disp,CurY);
         END;
      RestoreState(OpWin,B);
END;


PROCEDURE GetScales( VAR F:FileParams; VAR C:Ctable; VAR P:PlotInfo );

VAR B:WinSetRec; AutoX,AutoY,ScalesOK,ScaleNotSet:BOOLEAN; P1,P2:STRING;

BEGIN SaveState(OpWin,B);  ScaleNotSet:=OpWin.NullStart;  
      P1:='X-Range: Auto Scaling - ';  AutoX:=TRUE;
      P2:='Y-Range: Auto Scaling - ';  AutoY:=TRUE;
      WITH OpWin 
      DO REPEAT CenterMessages:=FALSE; BoxMessages:=TRUE; EraseOnExit:=TRUE;
                NullStart:=FALSE;
                GetBoolean(OpWin,AutoX,P1,RptX,RptY);
                IF NOT AutoX THEN ReadXRange(P,ScaleNotSet);
                GetBoolean(OpWin,AutoY,P2,RptX,RptY);
                IF NOT AutoY THEN ReadYRange(P,ScaleNotSet);
                IF AutoX OR AutoY THEN ScanData(P,F,C,AutoX,AutoY);
                DefineFrame(FrmHeight,FrmWidth,FrmBotMarg,FrmLeftMarg,OpWin,P); 
                WITH P DO SetScales(DataMinX,DataMaxX,DataMinY,DataMaxY,P);
                DisplayScales(P,F);
                ScaleNotSet:=FALSE; ScalesOK:=TRUE;
                GetBoolean(OpWin,ScalesOK,'Scales OK - ',RptX,RptY);
        UNTIL ScalesOK;
      RestoreState(OpWin,B);
END;




PROCEDURE GetTitles( VAR P:PlotInfo; VAR F:FileParams );

CONST P1='Title: ';  P2='X-Legend: ';  P3='Y-Legend: ';
VAR B:WinSetRec;     CurY,TopY,Lx:INTEGER;  TitlesOK:BOOLEAN;

BEGIN SaveState(OpWin,B);
      TopY:=ROUND((CurveTableLine+6.0)*LineHt);
      TopY:=TopY+F.ncurves*ROUND(1.2*NrmChrHt)+ROUND(5.2*LineHt);
      WITH OpWin 
      DO REPEAT CurY:=TopY;
                EraseOnExit:=TRUE;      BoxMessages:=TRUE; 
                CenterMessages:=FALSE;  NullStart:=FALSE; 
                Lx:=MaxWidth DIV 4 - MaxWidth DIV 6;
                GetString(OpWin,P.Title,50,P1,RptX,RptY);
                BoxMessages:=FALSE; MsgFillColor:=Bgd; CenterMessages:=TRUE;
                DisplayMessage(OpWin,'Title',Lx,CurY);
                DisplayMessage(OpWin,P.Title,WinCenX,CurY);
                CurY:=CurY+ROUND(1.2*NrmChrHt);
                BoxMessages:=TRUE; MsgFillColor:=DefMessageFill;
                CenterMessages:=FALSE;
                GetString(OpWin,P.XLegnd,25,P2,RptX,RptY);
                BoxMessages:=FALSE; MsgFillColor:=Bgd; CenterMessages:=TRUE;
                DisplayMessage(OpWin,'X-Leg',Lx,CurY);
                DisplayMessage(OpWin,P.XLegnd,WinCenX,CurY);
                CurY:=CurY+ROUND(1.2*NrmChrHt);
                BoxMessages:=TRUE; MsgFillColor:=DefMessageFill;
                CenterMessages:=FALSE;
                GetString(OpWin,P.YLegnd,25,P3,RptX,RptY);
                BoxMessages:=FALSE; MsgFillColor:=Bgd; CenterMessages:=TRUE;
                DisplayMessage(OpWin,'Y-Leg',Lx,CurY);
                DisplayMessage(OpWin,P.YLegnd,WinCenX,CurY);
                BoxMessages:=TRUE; MsgFillColor:=DefMessageFill;
                CenterMessages:=FALSE;
                TitlesOK:=TRUE;
                GetBoolean(OpWin,TitlesOK,'Titles OK - ',RptX,RptY);
            UNTIL TitlesOK;
      RestoreState(OpWin,B);
END;






FUNCTION FiniteSeg(X1,Y1,X2,Y2:INTEGER):BOOLEAN;
BEGIN FiniteSeg:=( (X1<>X2) OR (Y1<>Y2) ); END;




















PROCEDURE DrawCurves( VAR f:FileParams; VAR c:Ctable; VAR p:PlotInfo );

VAR  cdata:DataList;   
     pnts:PointList;
     DataVals: VOLATILE ARRAY[1..PntsPerSeg] OF DataPoint;
     PntVals : VOLATILE ARRAY[1..PntsPerSeg] OF ScreenPoint;
     TmpPtr : PTR;
     frow,cn,CurColor,Pn,X1,X2,Y1,Y2:INTEGER;     
     tx,ty:DOUBLE;
     TrailingGap,Started:BOOLEAN;

BEGIN TmpPtr:=addr(DataVals); cdata.ListPtr:=TmpPtr;
      TmpPtr:=addr(PntVals);  pnts.ListPtr:=TmpPtr;
      FOR cn:=1 TO f.ncurves DO
      WITH c[cn],cdata
      DO BEGIN CurColor:=MaxColor-(cn MOD (MaxColor-1));
	       SetColor(OpWin,Palette[CurColor]); 
               frow:=StartRow; NoOfValues:=0;
               WHILE frow <= EndRow
               DO BEGIN Started:=FALSE; TrailingGap:=FALSE;
                        WHILE      (NoOfValues < PntsPerSeg)
                               AND (frow <= EndRow)
                               AND NOT TrailingGap
                        DO BEGIN ReadElement( f.mxf, frow, XCol, tx );
                                 ReadElement( f.mxf, frow, YCol, ty );
                                 frow:=frow+1;
                                 IF (tx<>NoEntry) AND (ty<>NoEntry)
                                 THEN BEGIN Started:=TRUE;
                                            NoOfValues:=NoOfValues+1;
                                            DataVals[NoOfValues].X:=tx;
                                            DataVals[NoOfValues].Y:=ty;
                                       END
                                  ELSE TrailingGap:=Started;
                           END;
                        IF (frow<(EndRow+1)) AND NOT TrailingGap
                            THEN frow:=frow-1;
                        ListMap(cdata,pnts,p);
                        IF JoinUp
			  THEN FOR Pn:=1 TO (pnts.NoOfPoints-1)
                               DO BEGIN X1:=PntVals[Pn].across;
                                        X2:=PntVals[Pn+1].across;
                                        Y1:=PntVals[Pn].down;
                                        Y2:=PntVals[Pn+1].down;
                                        IF FiniteSeg(X1,X2,Y1,Y2)
                                          THEN Line(OpWin,X1,Y1,X2,Y2);
                                   END;
                        IF MarkPoints
			  THEN MarkPnts(OpWin,pnts,Symbol);
                        cdata.NoOfValues:=0;
                  END;

          END; 
      WITH OpWin DO SetClipArea(OpWin,0,0,MaxWidth,MaxHeight);
END;












PROCEDURE PlotCurves( VAR f:FileParams; VAR c:Ctable; VAR p:PlotInfo;
                                                                 VAR T:text );

CONST PntsPerPenSeg = 100;

VAR  cdata:DataList;    DtaVals: VOLATILE ARRAY[1..PntsPerPenSeg] OF DataPoint;
     pnts:PointList;    PntVals: VOLATILE ARRAY[1..PntsPerPenSeg] OF ScreenPoint;
     frow,cn:INTEGER;   tx,ty:DOUBLE;  Started,TrailingGap:BOOLEAN;
     TmpPtr:PTR;

BEGIN  TmpPtr:=addr(DtaVals); cdata.ListPtr:=TmpPtr;
       TmpPtr:=addr(PntVals); pnts.ListPtr:=TmpPtr;
       PS_SetForPlotting(p,T);
       FOR cn:=1 TO f.ncurves DO
       WITH c[cn],cdata DO
       BEGIN frow:=StartRow; NoOfValues:=0;
             WHILE frow <= EndRow
             DO BEGIN Started:=FALSE; TrailingGap:=FALSE;
                      WHILE     (NoOfValues < PntsPerPenSeg) 
                            AND (frow <= EndRow)
                            AND NOT TrailingGap
                      DO BEGIN ReadElement( f.mxf, frow, XCol, tx );
                               ReadElement( f.mxf, frow, YCol, ty );
                               frow:=frow+1;
                               IF (tx<>NoEntry) AND (ty<>NoEntry)
                               THEN BEGIN Started:=TRUE;
                                          NoOfValues:=NoOfValues+1;
                                          DtaVals[NoOfValues].X:=tx;
                                          DtaVals[NoOfValues].Y:=ty;
                                    END
                                ELSE TrailingGap:=Started;
                         END;
                      IF (frow < (EndRow + 1))  AND NOT TrailingGap
                          THEN frow:=frow-1;
                      ListMap(cdata,pnts,p);
                      IF JoinUp THEN PS_PolyLine(pnts,T);
                      IF MarkPoints THEN PS_PolyMark(pnts,Symbol,T);
                      cdata.NoOfValues:=0;
                END;
       END; 
     PS_RestoreAfterPlot(T);
     close(T);
END;























PROCEDURE PaperCopy( VAR f:FileParams; VAR c:Ctable; VAR p:PlotInfo );

CONST H1='% PostScript single frame plot description';
      H2='% Output from PLOTTER. MUST be printed with PsPage';
      P1='PostScript plot description --> file ';

VAR hc,CopyOK,NullFile,ENS:BOOLEAN; B:WinSetRec; ep:PlotInfo;  T:text; 
    Prompt,Pad,Space,FileError:STRING;  i,Wy:INTEGER;

BEGIN SaveState(OpWin,B);
      Space:=' '; Pad:=' ';
      Prompt:='Plot --> ';
      WHILE Length(Pad)<75 DO Pad:=Pad+Space; 
      Wy:=RptY+ROUND(2.0*LineHt);
      ENS:=OpWin.NullStart; OpWin.NullStart:=TRUE; 
      IF ENS THEN plotfn:='plot.ps';
      GetBoolean(OpWin,hc,P1,RptX,RptY);
      IF hc
      THEN REPEAT OpWin.NullStart:=FALSE; CopyOK:=FALSE;
                  GetString( OpWin,plotfn,54,Prompt,RptX,RptY);
                  FileError := 'Can''t open '+plotfn+' !';
                  NullFile := ( Length( plotfn ) = 0 );
                  IF NOT NullFile 
                  THEN BEGIN
			     IF (index( plotfn,'.ps')=0) AND (index( plotfn,'.PS')=0)
                                 THEN plotfn:=plotfn+'.ps';
                             EraseMessage(OpWin,Pad,RptX,Wy);
#ifndef OSF1
                             IOErrorChecksOFF;
                             rewrite(T,plotfn);
                             IOErrorChecksON;
                             IF LastIOErrorCode=IO_NoError
#else
			     rewrite(T,plotfn, ERROR := CONTINUE);
			     if NOT(STATUS(T) > 0)
#endif
                             THEN BEGIN CopyOK:=TRUE;
                                        WriteLn(T,H1);
                                        WriteLn(T,H2);
                                        WriteLn(T);
                                        PS_InitPlot(ep,p);   
                                        PS_PlotFrame( ep,T );
                                        PlotCurves( f,c,ep,T);   
                                  END
                             ELSE DisplayMessage(OpWin,FileError,RptX,Wy);
                        END;
          UNTIL CopyOK OR NullFile;
      RestoreState(OpWin,B);
END;

















BEGIN InitPlotter;
      REPEAT IF NOT MfileOpen
                THEN BEGIN TitlePage(FileSpec,MfileOpen);
                           NullFile:=NOT MfileOpen;
                           IF MfileOpen
                              THEN InitCurveTable(FileSpec,CurveTable);  
                     END;
             
             IF MfileOpen
             THEN 
             REPEAT IF (RptSel IN ['s','n'])
                    THEN BEGIN ColHeads(FileSpec);
                               GetCurveSpecs(FileSpec,CurveTable);
                               GetScales(FileSpec,CurveTable,PlotMap);
                               GetTitles(PlotMap, FileSpec );
                               Clear(OpWin);
                               SetColor(OpWin,Palette[MaxColor]);
                               DrawFrame(PlotMap);
                               DrawCurves(FileSpec,CurveTable,PlotMap);
                               PaperCopy( FileSpec,CurveTable,PlotMap ); 
                         END;
			RptSel:=Selection(RptMenu,RptChar);
                        OpWin.NullStart:=FALSE;
                             
                        IF NOT (RptSel IN ['S','s'] )
                        THEN BEGIN CloseMX(FileSpec.mxf);
                                   MfileOpen:=FALSE;
                             END;

             UNTIL RptSel IN ['n','N','q','Q']; 

       UNTIL (RptSel IN ['Q','q']) OR NullFile;
          
       CloseWindow(OpWin);
END.
