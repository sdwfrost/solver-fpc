{****************************************************************************}
{*                                                                          *}
{*                        STAMS Program Template MAPPER                     *}
{*                                                                          *}
{*                    Iterates and plots a user defined map                 *}
{*                                                                          *}
{*                              SUN X11 Version                             *}
{*                                                                          *}
{*      Revision: 5.04                           Last Revised: 11/2/92      *}
{*      Author: W. S. C. Gurney                                             *}
{*                                                                          *}
{*      Copyright 1986 - 90  :   Statistics and Modelling Science           *}
{*                               Strathclyde University                     *}
{*                               GLASGOW G4 0NG, Scotland, U.K.             *}
{*                                                                          *}
{****************************************************************************}

program MAPPER;



{****************************************************************************}
{*                           DEPENDENCIES                                   *}
{****************************************************************************}

USES TurboP,MSWinLib,PlotLib,PsPlot;




{***************************************************************************}
{*                        CONSTANT DEFINITIONS                             *}
{***************************************************************************}

CONST BannerFontName = 'Bannerfontname';

      MaxColor = 7;                    
       
      Color1 = 'White';               Color2 = 'Cyan';
      Color3 = 'Magenta';             Color4 = 'Green';
      Color5 = 'Red';                 Color6 = 'Yellow';

      {OpWinTop       = 100;           OpWinLeft      = 100;
      OpWinWidth     = 800;           OpWinHeight    = 600;}

      OpWinTop       = 15;           OpWinLeft      = 15;
      OpWinWidth     = 600;          OpWinHeight    = 430;

      {FrmHeight      = 0.7;           FrmWidth    = 0.8;
      FrmBotMarg     = 0.1;           FrmLeftMarg = 0.15;}

      FrmHeight      = 0.55;           FrmWidth    = FrmHeight*1.14;
      FrmBotMarg     = 0.176;          FrmLeftMarg = 0.2;


      {Lm_Ch          = 2.0;           Col_Dsp_Ch  = 28.0;
      Mnu_Dsp_Ch     = 2.0;           Line_Ht_Ch  = 1.5;
      Coeff_St_Ln    = 23;            IntrDisp_Ch = 2.0;}

      Lm_Ch          = 2.0;           Col_Dsp_Ch  = 28.0;
      Mnu_Dsp_Ch     = 2.0;           Line_Ht_Ch  = 1.5;
      Coeff_St_Ln    = 15;            IntrDisp_Ch = 2.0;

      Menu ='S)ingle step, F)ree run, P)rint map, N)ew params, Q)uit ';
      MenuChar = ['S','s','F','f','P','p','N','n','Q','q'];
      Im   ='FREE RUNNING: Hit any key to interrupt';    

      Version   = 'Rev 5.06';
 






{**************************************************************************}
{*                FUNCTION ModOne(X)  -  returns X MOD 1                  *}
{**************************************************************************}

FUNCTION ModOne( X:DOUBLE ):DOUBLE;
BEGIN X:=(X-trunc(X));
      IF X>=0.0 THEN ModOne:=X ELSE ModOne:=1.0+X;
END;



{**************************************************************************}
{*                          USER PROBLEM DEFINITION                       *}
{**************************************************************************}

{$I map.def}



{**************************************************************************}
{*                        GLOBAL TYPE DEFINITIONS                         *}
{**************************************************************************}

TYPE WinSetRec = RECORD Mfill,Mtxt,Mbdr,Dfill : ColorID;
                        CntMs,BxMs,EoE,NulSt  : BOOLEAN;
                        GdChr                 : CharSet;
                 END;
     PalArray  = ARRAY[0..MaxColor] OF ColorID;

     PtNo      = 1..PointsPerScan;
     CfNo      = 1..NoOfCoeffs;

     MapRec    = RECORD NoOfPoints:INTEGER;
                        Value     :ARRAY[PtNo] OF DataPoint;
                 END;




{*************************************************************************}
{*                           GLOBAL VARIABLES                            *}
{*************************************************************************}

VAR NrmChrHt,BnrChrHt,NrmChrWd,ColDspX,WinCenX    :INTEGER; 
    MenuY,ImX,ImY,LmX,LineHt,It_No                :INTEGER;
    BannerFont                                    :FontID;
    Palette                                       :PalArray;    
    FilePrompt,plotfn,Space                       :STRING;
    FirstPass,MfileOpen,NullFile,RunOver          :BOOLEAN;
    PlotMap                                       :PlotInfo;
    OpWin                                         :WinRec;
    DefMessageFill                                :ColorID;
    Coeffs                                        :CfVec;
    Control                                       :CHAR;
    Map,OldMap                                    :MapRec;










{****************************************************************************}
{*                  PROCEDURE AND FUNCTION DEFINITIONS                      *}
{****************************************************************************}


PROCEDURE LowerCase( VAR S:STRING );
VAR i:INTEGER;
BEGIN FOR i:=1 TO Length(S)
      DO IF (ord(S[i])>65) AND (ord(S[i])<91) THEN S[i]:=CHR(ord(S[i])+32);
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



PROCEDURE InitMapper;

VAR Cn:INTEGER;

BEGIN StartDisplay; CurWinName:='MAPPER '+Version;  Space:=' ';
      LoadFont(BannerFontName,BannerFont);
      OpenWindow(OpWin,OpWinLeft,OpWinTop,OpWinWidth,OpWinHeight);
      DefMessageFill:=OpWin.MsgFillColor; 
      Palette[0]:=OpWin.Bgd;
      IF MonoDisplay
      THEN FOR Cn:=1 TO MaxColor DO Palette[Cn]:=OpWin.Fgd
      ELSE 
      BEGIN Palette[1]:=GetColorID(Color1);   Palette[2]:=GetColorID(Color2);
            Palette[3]:=GetColorID(Color3);   Palette[4]:=GetColorID(Color4);
            Palette[5]:=GetColorID(Color5);   Palette[6]:=GetColorID(Color6);
            Palette[MaxColor]:=OpWin.Fgd;
      END;
  
      WITH OpWin DO BEGIN NullStart:=TRUE; BoxMessages:=TRUE; 
                          CenterMessages:=TRUE;
                    END;
      WITH PlotMap DO BEGIN Title:=' '; XLegnd:=' '; YLegnd:=' '; END;  
                        
      NrmChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);
      NrmChrWd:=TextWidth(' ',OpWin);              BnrChrHt:=0;
      LmX:=ROUND(Lm_Ch*NrmChrWd);
      ColDspX:=Round(Col_Dsp_Ch*NrmChrWd);
      WinCenX:=OpWin.MaxWidth DIV 2;
      MenuY:=Round(Mnu_Dsp_Ch*NrmChrHt);
      LineHt:=Round(NrmChrHt*Line_Ht_Ch);
      ImX:=WinCenX; ImY:=ROUND(NrmChrHt*IntrDisp_Ch);
      Map.NoOfPoints:=PointsPerScan;
      plotfn:=OutPath+'plot.ps';
END;



PROCEDURE WriteLogo( VAR BoxBot:INTEGER );

VAR BoxWd,BoxHt,BoxCentX,BoxCentY,BoxTop,BoxLt,BoxRt:INTEGER;
    MesY,BannerX,BannerY                            :INTEGER;
    NormFont:FontID; NormBgd,NormFgd:ColorID;  Os:STRING;

BEGIN OpWin.CenterMessages:=TRUE;    OpWin.BoxMessages:=FALSE;
      SaveCurFont(OpWin,NormFont);   SetFont(OpWin,BannerFont);
      NormFgd:=OpWin.Fgd;            NormBgd:=OpWin.Bgd;
      IF BnrChrHt=0
        THEN BnrChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);

      BoxWd:=ROUND( 2.0*TextWidth('MAPPER', OpWin ) );
      BoxHt:=ROUND( 4.0*BnrChrHt );
      BoxCentX:=OpWin.MaxWidth DIV 2; BoxCentY:=ROUND( 0.2*OpWin.MaxHeight );
      BoxTop:=BoxCentY-(BoxHt DIV 2); BoxBot:=BoxTop+BoxHt;
      BoxLt:=BoxCentX-(BoxWd DIV 2 ); BoxRt:=BoxLt+BoxWd;
      BannerX:=BoxCentX;
      BannerY:=BoxTop+ROUND(1.0*BnrChrHt);

      SetColor(OpWin,OpWin.MsgFillColor);
      FillRectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,OpWin.MsgBdrColor);
      DrawRectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,NormFgd);
      DisplayMessage(OpWin,'MAPPER',BannerX,BannerY);
      SetFont(OpWin,NormFont);
      MesY:=BannerY+ROUND(1.0*BnrChrHt);
      DisplayMessage(OpWin,Version,BannerX,MesY);
      MesY:=BoxBot - ROUND(1.5*NrmChrHt);
      DisplayMessage(OpWin,'Circle Map Iterator',BannerX,MesY);
     
      OpWin.MsgFillColor:=NormBgd;

   END;



PROCEDURE WriteCopyRight;

VAR MesY:INTEGER;  Os:STRING;

BEGIN OpWin.CenterMessages:=TRUE;
      MesY:=OpWin.MaxHeight - LineHt;
      Os:='Copyright 1996 : STAMS, University of Strathclyde, Glasgow';
      DisplayMessage(OpWin,Os,WinCenX,MesY);
END;


PROCEDURE TitlePage;

VAR B:WinSetRec; BoxBot,Lh:INTEGER; NrmBgd:ColorID;

BEGIN NrmBgd:=OpWin.Bgd;
      Clear(OpWin);           
      SaveState(OpWin,B);
      WriteLogo(BoxBot); 
      WriteCopyRight; 
      WITH OpWin
      DO BEGIN MsgFillColor:=NrmBgd;   BoxMessages:=FALSE;
         END;
      RestoreState(OpWin,B);
END;




PROCEDURE GetCoeffs( VAR ca:CfVec );

VAR LineY,Cn,ColX:INTEGER; PS,Pad:STRING; B:WinSetRec; NrmBgd:ColorID;

BEGIN Pad:=''; WHILE Length(Pad)<73 DO Pad:=Pad+Space;
      SaveState(OpWin,B);
      WITH OpWin
      DO BEGIN NrmBgd:=Bgd;                MsgFillColor:=NrmBgd;
               EraseOnExit:=FALSE;         BoxMessages:=TRUE;
               CenterMessages:=TRUE;
               LineY:=Coeff_St_Ln*NrmChrHt;
               PS:='COEFFICIENTS';
               DisplayMessage(OpWin,PS,WinCenX,LineY);
               LineY:=LineY+ROUND(2.0*NrmChrHt);
               BoxMessages:=FALSE;         CenterMessages:=FALSE;
               FOR Cn:=1 TO NoOfCoeffs
               DO BEGIN IF ((Cn-1) MOD 3)=0
                        THEN IF Cn<15
                             THEN LineY:=LineY+LineHt
                             ELSE EraseMessage(OpWin,Pad,LmX,LineY);
                        ColX:=LmX+ColDspX*( (Cn-1) MOD 3 );
                        IntegerToString(Cn,PS);
                        PS:='C['+PS;
                        IF Cn<10 THEN PS:=PS+']  = '
                                 ELSE PS:=PS+'] = ';
                        GetReal(OpWin,ca[Cn],6,PS,ColX,LineY);
                  END;
         END;
      RestoreState(OpWin,B);
END;


FUNCTION Selection( Mnu:STRING; GdResp:CharSet ):CHAR;

VAR WState:WinSetRec; Sel:CHAR;

BEGIN SaveState(OpWin,WState);
      WITH OpWin
      DO BEGIN CenterMessages:=TRUE; BoxMessages:=TRUE; EraseOnExit:=TRUE;
               MsgFillColor:=DefMessageFill; NullStart:=TRUE;
               GoodChar:=GdResp; 
         END;
      GetChar(OpWin,Sel,Mnu,WinCenX,MenuY);
      RestoreState(OpWin,WState);
      Selection:=Sel;
END;


PROCEDURE InitMap( VAR M:MapRec; VAR ItNo:INTEGER );

VAR Pnt:INTEGER;

BEGIN FOR Pnt:=1 TO M.NoOfPoints
          DO WITH M.Value[Pnt]
             DO BEGIN X:=(Pnt-1)/PointsPerScan;
                      Y:=X;
                END;
      ItNo:=0;
END;







PROCEDURE StepMap( VAR M:MapRec; VAR ItNo:INTEGER; C:CfVec);

VAR Pnt:INTEGER;

BEGIN FOR Pnt:=1 TO M.NoOfPoints
          DO WITH M.Value[Pnt]
             DO Y:=Next(Y,C);
      ItNo:=ItNo+1;
END;


PROCEDURE DrawMap( VAR M:MapRec; VAR C:ColorID; VAR P:PlotInfo );

VAR Dp:DataList;  ScrPts:PointList;  EntryColor:ColorID;
    Sp:ARRAY[PtNo] OF ScreenPoint;   i:INTEGER;
    

BEGIN EntryColor:=OpWin.Fgd;
      Dp.ListPtr:=addr(M.Value);  Dp.NoOfValues:=M.NoOfPoints;
      ScrPts.ListPtr:=addr(Sp);   ScrPts.NoOfPoints:=M.NoOfPoints;
      ListMap(Dp,ScrPts,P);
      SetColor(OpWin,C);
      SetForDrawing(P);
      FOR i:=1 TO M.NoOfPoints
       DO WITH Sp[i] 
          DO Point(OpWin,across,down); 
      SetColor(OpWin,EntryColor);
END;



PROCEDURE DrawDiagonal( VAR C:ColorID; VAR P:PlotInfo);

VAR EntryColor:ColorID;

BEGIN EntryColor:=OpWin.Fgd; 
      SetColor(OpWin,C);
      WITH P.Frame 
        DO Line(OpWin,Left,Bottom,Right,Top);
      SetColor(OpWin,EntryColor);
END;



PROCEDURE MakeFrame( VAR P:PlotInfo );

VAR XPos,YPos:INTEGER;

BEGIN P.DataMinY:=0.0; P.DataMaxY:=1.0;
      P.DataMinX:=0.0; P.DataMaxX:=1.0;
      DefineFrame( FrmHeight,FrmWidth,FrmBotMarg,FrmLeftMarg,OpWin,P);
      SetScales(P.DataMinX,P.DataMaxX,P.DataMinY,P.DataMaxY,P);
      SetMainTitle( '' , P );
      SetXLegend('Original Phase', P );
      SetYLegend('Current Phase',P );
      Clear(OpWin);
      DrawFrame(P);
END;








PROCEDURE WriteIterationNo( I:INTEGER; VAR P:PlotInfo );

VAR B:WinSetRec; Os:STRING; Mx,My:INTEGER;

BEGIN SaveState(OpWin,B);
      WITH OpWin
      DO BEGIN BoxMessages:=FALSE; CenterMessages:=TRUE;
               MsgFillColor:=Bgd;
         END;
      WITH P.Frame
      DO BEGIN Mx:=(Left+Right) DIV 2;
               My:=Top-LineHt;
         END;
      IntegerToString(I,Os);
      Os:='Iteration No ---> '+Os;
      DisplayMessage(OpWin,Os,Mx,My);
      RestoreState(OpWin,B);
END;



PROCEDURE PrintMap( VAR M:MapRec; VAR P:PlotInfo; VAR T:text );

VAR Dp:DataList;  ScrPts:PointList;  
    Sp:ARRAY[PtNo] OF ScreenPoint;   i:INTEGER;
    

BEGIN Dp.ListPtr:=addr(M.Value);  Dp.NoOfValues:=M.NoOfPoints;
      ScrPts.ListPtr:=addr(Sp);   ScrPts.NoOfPoints:=M.NoOfPoints;
      ListMap(Dp,ScrPts,P);
      PS_SetForPlotting(P,T);
      PS_PolyMark(ScrPts,Dot,T);
      PS_RestoreAfterPlot(T);
END;



PROCEDURE PrintDiagonal( VAR P:PlotInfo; VAR T:text );

VAR X1S,X2S,Y1S,Y2S:STRING;

BEGIN WriteLn(T,'% Draw a thin diagonal line across the frame');
      WriteLn(T,'gsave');
      WriteLn(T,'2 setlinewidth');
      WriteLn(T,'[30 30] 0 setdash');
      WITH P.Frame DO PS_Line(Left,Bottom,Right,Top,T);
      WriteLn(T,'grestore');
END;


















PROCEDURE PaperCopy( VAR M:MapRec; VAR p:PlotInfo; It_No:INTEGER );

CONST H1='% PostScript single frame plot description';
      H2='% Output from PLOTTER. MUST be printed with PsPage';
      P1='PostScript plot description -->';

VAR CopyOK,NullFile:BOOLEAN;  B:WinSetRec; ep:PlotInfo;  T:text; 
    Pad,Space,FileError,Header,ItNS:STRING;  i,Wy:INTEGER;

BEGIN SaveState(OpWin,B); 
      Space:=' '; Pad:=' ';
      WHILE Length(Pad)<75 DO Pad:=Pad+Space; 
      {Wy:=MenuY+ROUND(2.0*LineHt);}   {Sun->PC}
      Wy:=MenuY+ROUND(1.5*LineHt);
      WITH OpWin DO BEGIN NullStart:=FALSE; CenterMessages:=TRUE;
                          BoxMessages:=TRUE; EraseOnExit:=TRUE; 
                          MsgFillColor:=DefMessageFill;
                    END; 
      IntegerToString(It_No,ItNS);
      ItNS:='Iteration '+ItNS;
      REPEAT CopyOK:=FALSE;
             GetString( OpWin,plotfn,44,P1,WinCenX,MenuY);
             FileError := 'Can''t open '+plotfn+' !';
             NullFile := ( Length( plotfn ) = 0 );
             IF NOT NullFile 
             THEN BEGIN FOR i:=1 TO Length(plotfn)
                        DO IF plotfn[i] IN ['A'..'Z']
                           THEN plotfn[i]:=CHR( ORD(plotfn[i])+32 );
                           IF index( plotfn,'.ps')=0
                           THEN plotfn:=plotfn+'.ps';
                        EraseMessage(OpWin,Pad,WinCenX,Wy);
                        IOErrorChecksOFF;  {$I-}
                        Assign(T,plotfn);
                        rewrite(T);  {Sun->PC}
                        {rewrite(T,plotfn);}
                        IOErrorChecksON;  {$I-}
                        IF LastIOErrorCode=IO_NoError
                        THEN BEGIN CopyOK:=TRUE;
                                   WriteLn(T,H1);
                                   WriteLn(T,H2);
                                   WriteLn(T);
                                   PS_InitPlot(ep,p); 
                                   ep.Title:=ItNS;  
                                   PS_PlotFrame( ep,T );
                                   PrintMap( M,ep,T);
                                   PrintDiagonal(ep,T);   
                             END 
                        ELSE DisplayMessage(OpWin,FileError,WinCenX,Wy);
                   END;
             Close(T);
      UNTIL CopyOK OR NullFile;
      RestoreState(OpWin,B);    
END;

















{*****************************************************************************}
{*                                MAIN PROGRAM                               *}
{*****************************************************************************}

BEGIN InitMapper;
      REPEAT TitlePage;
             GetCoeffs(Coeffs);
             OpWin.NullStart:=FALSE;
             InitMap(Map,It_No);
             MakeFrame(PlotMap);
             Control:='S';
             REPEAT IF Control IN ['s','S','f','F']
                    THEN BEGIN OldMap:=Map;
                               StepMap(Map,It_No,Coeffs);
                               DrawMap(OldMap,Palette[0],PlotMap);
                               DrawDiagonal(Palette[5],PlotMap);
                               DrawMap(Map,Palette[7],PlotMap);
                               WriteIterationNo(It_No,PlotMap);
                               IF Damaged(OpWin) THEN CopyFromShadow(OpWin);  {Sun->PC}
                         END;
                    IF Control IN ['f','F']
                      THEN RunOver:=KeyPressed(OpWin)
                      ELSE RunOver:=TRUE;
                    IF RunOver
                      THEN BEGIN DisableClipping(OpWin);
                                 EraseMessage(OpWin,Im,ImX,ImY);
                                 Control:=Selection(Menu,MenuChar);
                                 IF Control IN ['f','F']
                                   THEN DisplayMessage(OpWin,Im,ImX,ImY);
                                 SetForDrawing(PlotMap);
                                 CASE Control OF
                                      'n','N' : Clear(OpWin);
                                      'p','P' : PaperCopy(Map,PlotMap,It_No);
                                      ELSE {do nothing}
                                 END;
                           END;
             UNTIL Control IN ['Q','q','N','n'];
      UNTIL Control IN ['q','Q'];     
      CloseWindow(OpWin);
END.
