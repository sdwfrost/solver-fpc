{****************************************************************************}
{*                                                                          *}
{*                          MXfile Program PLOTTER                          *}
{*                                                                          *}
{*   Plots Up To 10 Curves, Each Curve Defined by 2 Columns of an MX file   *}
{*                      Taken Between Selected Rows                         *}
{*                              SUN X11 Version                             *}
{*                                                                          *}
{*      Revision: 4.44                           Last Revised: 7/8/94       *}
{*      Author: W. S. C. Gurney                  (For Windows)              *}
{*      Revised By: S. Tobia                                                *}
{*                                                                          *}
{*      Copyright 1986 - 90  :   STAMS                                      *}
{*                               Strathclyde University                     *}
{*                               GLASGOW G1 1XH, Scotland, U.K.             *}
{*                                                                          *}
{****************************************************************************}

program PLOTTER;



{****************************************************************************}
{*                           DEPENDENCIES                                   *}
{****************************************************************************}

USES WinCrt,Winprocs,Windos,Strings,TurboP,MxFiler,MSWinLib,PlotLib,PsPlot;



{***************************************************************************}
{*                        CONSTANT DEFINITIONS                             *}
{***************************************************************************}

CONST BannerFontName = 'Bannerfontname';

      MaxColor = 7;                   MaxCurves=20;    {Sun->PC}
       
      Color1 = 'White';               Color2 = 'Cyan';
      Color3 = 'Magenta';             Color4 = 'Green';
      Color5 = 'Red';                 Color6 = 'Yellow';


     (* miss out E*)
      OpWinTop       = 15;           OpWinLeft      = 15;
      OpWinWidth     = 600;          OpWinHeight    = 430;
      
      FilePos        = 8;    (*Suns 14*)

      FrmHeight      = 0.62; {0.56}           FrmWidth    = FrmHeight*1.14;
      FrmBotMarg     = 0.12; {0.176}          FrmLeftMarg = 0.15;

      Lm_Ch          = 2.0;           Col_Dsp_Ch  = 12.0;
      Lo_Q_Ht_Ch     = 5.0;           Rpt_Dsp_Ch  = 1.0;
      Cnt_Dsp_Ch     = 3.5;           Line_Ht_Ch  = 1.5;

      CurveTableLine = 3; (*Suns 5*)            PntsPerSeg  = 25;

      Version   = 'Rev 5.04';
 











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
    BannerFont                                    :FontID;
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
    f2 : text;
    count : integer;
    tempstr:string;
    Environmentvar : Pchar;
    Solvhome : String;

Begin
      Getmem(Environmentvar,255);
      Environmentvar := Getenvvar('Solvhome');
      Solvhome := Strpas(Environmentvar);
      StartDisplay; CurWinName:='PLOTTER '+Version;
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

      FirstPass:=TRUE;  MfileOpen:=FALSE;  RptSel:='n';   
                        
      NrmChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);
      NrmChrWd:=TextWidth(' ',OpWin);              BnrChrHt:=0;
      LmX:=Round(Lm_Ch*NrmChrWd);  RptX:=LmX;   CntX:=LmX;
      ColDspX:=Round(Col_Dsp_Ch*NrmChrWd);
      WinCenX:=OpWin.MaxWidth DIV 2;
      LqY:=OpWin.MaxHeight - Round(Lo_Q_Ht_Ch*NrmChrHt);  (*this and*)
      RptY:=Round(Rpt_Dsp_Ch*NrmChrHt);
      CntY:=Round(Cnt_Dsp_Ch*NrmChrHt);    (*This are never again refered to*)
      LineHt:=Round(NrmChrHt*Line_Ht_Ch);
      Assign(F2, Solvhome+'\output\~plot.tmp');
      Reset(F2);
      with filespec do begin
           readln(f2,name);
           readln(f2,tempstr);
           readln(f2,tempstr);
           readln(f2,firstrowused);
           readln(f2,lastrowused);
           readln(f2,ncurves);
      end;
      for count := 1 to filespec.ncurves do
          with curvetable[count] do begin
               readln(f2,xcol);
               readln(f2,ycol);
               readln(f2,startrow);
               readln(f2,endrow);
               readln(f2,tempstr);
               if tempstr='false' then
                  joinup := false
               else
                  joinup := true;
               readln(f2,tempstr);
               if tempstr= 'false' then
                  markpoints := false
               else
                   markpoints := true;
               readln(f2,tempstr);
             if not (tempstr= 'None') then begin
               if tempstr = 'Dot' then
                  symbol := Dot
               else if tempstr = 'Cross' then
                  symbol := Cross
               else if tempstr = 'Triangle' then
                   symbol := Triangle
               else if tempstr= 'OpenCircle' then
                   symbol := OpenCircle
               else if tempstr= 'Diamond' then
                   symbol := Diamond
               else if tempstr= 'Square' then
                   symbol := Square;
             end;
         end;
         with plotmap do begin
               readln(f2,Title);
               readln(f2,XLegnd);
               readln(f2,YLegnd);
               readln(f2,dataminx);
               readln(f2,datamaxx);
               readln(f2,dataminy);
               readln(f2,datamaxy);
               readln(f2,PlotMinX);
               readln(f2,PlotMaxX);
               readln(f2,PlotMinY);
               readln(f2,PlotMaxY);
               WITH Frame DO BEGIN
                    readln(f2,Right);
                    readln(f2,Top);
               END;
               with viewport do begin
	            readln(f2,Left);
                    readln(f2,Right);
                    readln(f2,Top);
                    readln(f2,Bottom);
               eND;
               readln(f2,ticksx);
               readln(f2,ticksy);
               readln(f2,LabMinX);
               readln(f2,LabIncX);
               readln(f2,LabMinY);
               readln(f2,LabIncY);
               readln(f2,PowerX);
               readln(f2,PowerY);
               readln(f2,OffsetX);
	       readln(f2,OffsetY);
	       readln(f2,ScaleX);
	       readln(f2,ScaleY);
               readln(f2,Tempstr);
               If Tempstr = 'True' Then
                  SuppressXScale := True
               Else
                   SuppressXScale := False;
               readln(f2,Tempstr);
               If Tempstr = 'True' Then
                  SuppressYScale := True
               Else
                   SuppressYScale := False;

	 END;
      Close(F2);
END;


FUNCTION FiniteSeg(X1,Y1,X2,Y2:INTEGER):BOOLEAN;
BEGIN FiniteSeg:=( (X1<>X2) OR (Y1<>Y2) ); END;

PROCEDURE DrawCurves( VAR f:FileParams; VAR c:Ctable; VAR p:PlotInfo );

VAR  cdata:DataList;   
     pnts:PointList;
     DataVals:ARRAY[1..PntsPerSeg] OF DataPoint;
     PntVals :ARRAY[1..PntsPerSeg] OF ScreenPoint;
     frow,cn,npnts,CurColor,Pn,X1,X2,Y1,Y2:INTEGER;     
     tx,ty:DOUBLE;
     TrailingGap,Started:BOOLEAN;
     tmp : text;

BEGIN cdata.ListPtr:=addr(DataVals);
      pnts.ListPtr:=addr(PntVals);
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

VAR  cdata:DataList;    DtaVals:ARRAY[1..PntsPerPenSeg] OF DataPoint;
     pnts:PointList;    PntVals:ARRAY[1..PntsPerPenSeg] OF ScreenPoint;
     frow,cn,npnts:INTEGER;   tx,ty:DOUBLE;  Started,TrailingGap:BOOLEAN;

BEGIN cdata.ListPtr:=addr(DtaVals); pnts.ListPtr:=addr(PntVals);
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




















PROCEDURE PaperCopy( VAR f:FileParams; VAR c:Ctable; VAR p:PlotInfo );

CONST H1='% PostScript single frame plot description';
      H2='% Output from PLOTTER. MUST be printed with PsPage';
      P1='PostScript plot description --> file ';

VAR hc,CopyOK,NullFile,ENS:BOOLEAN; B:WinSetRec; ep:PlotInfo;  T:text; 
    Prompt,Pad,Space,FileError,Header:STRING;  i,Wy:INTEGER;
    temp : array[0..255] of char;

BEGIN SaveState(OpWin,B);
      Space:=' '; Pad:=' ';
      Prompt:='Plot --> ';
      WHILE Length(Pad)<75 DO Pad:=Pad+Space; 
      Wy:=RptY+ROUND(2.0*LineHt);
      ENS:=OpWin.NullStart; OpWin.NullStart:=TRUE; 
      IF ENS THEN plotfn:=OutPath+'plot.ps';
      GetBoolean(OpWin,hc,P1,RptX,RptY);
      IF hc
      THEN REPEAT OpWin.NullStart:=FALSE; CopyOK:=FALSE;
                  GetString( OpWin,plotfn,54,Prompt,RptX,RptY);
                  FileError := 'Can''t open '+plotfn+' !';
                  NullFile := ( Length( plotfn ) = 0 );
                  IF NOT NullFile 
                  THEN BEGIN FOR i:=1 TO Length(plotfn)
                             DO IF plotfn[i] IN ['A'..'Z']
                                THEN plotfn[i]:=CHR( ORD(plotfn[i])+32 );
                             IF index( plotfn,'.ps')=0
                                 THEN plotfn:=plotfn+'.ps';
                             EraseMessage(OpWin,Pad,RptX,Wy); 
                             IOErrorChecksOFF; {$I-}
                             Assign(T,plotfn); {Sun->PC}
                             rewrite(T);       {Sun->PC}
                            { rewrite(T,plotfn); }
                             IOErrorChecksON;  {$I+}
                             IF LastIOErrorCode=IO_NoError
                             THEN BEGIN CopyOK:=TRUE;
                                        WriteLn(T,H1);
                                        WriteLn(T,H2);
                                        WriteLn(T);
                                        PS_InitPlot(ep,p);
                                        PS_PlotFrame( ep,T );
                                        PlotCurves( f,c,ep,T);
                                  END
                             ELSE  DisplayMessage(OpWin,FileError,RptX,Wy);
                        END;
          UNTIL CopyOK OR NullFile;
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

BEGIN InitPlotter;
      OpenMX(Filespec.mxf,Filespec.name,Filespec.rows,Filespec.cols);
      SetColor(OpWin,Palette[MaxColor]);
      WITH OpWin do
           DefineFrame(FrmHeight,FrmWidth,FrmBotMarg,FrmLeftMarg,OpWin,Plotmap);
      DrawFrame(PlotMap);
      DrawCurves(FileSpec,CurveTable,PlotMap);
      PaperCopy( FileSpec,CurveTable,PlotMap );
      CloseMX(FileSpec.mxf);

      CloseWindow(OpWin);
END.
