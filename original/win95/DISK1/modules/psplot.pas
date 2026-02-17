
{****************************************************************************}
{*                                                                          *}
{*                                PsPlot.Pas                                *}
{*                                                                          *}
{*       Header file for PostScript plotting extensions to PlotLib          *}
{*                                                                          *}
{*  Author: WSC Gurney                                Last Update: 23/5/91  *}
{*                                                                          *}
{****************************************************************************}

UNIT PsPlot;

INTERFACE
USES TurboP,MSWinlib,PlotLib;

{***************************************************************************}
{*                                                                         *}
{*                            EXPORTED CONSTANTS                           *}
{*                                                                         *}
{***************************************************************************}


CONST PS_FrmOrigX = 1250;  PS_FrmOrigY = 1000; 
      PS_FrmHt    = 3000;  PS_FrmWd    = 4000;

      PS_StdChrHt = 120;  {tenths of a point <--> 12 point std type    }
      PS_AvChrAsp = 0.5;  {fudge since the PS interpreter cant return  }
                          {string widths to the outside world          }


{****************************************************************************}
{*                           SERVICE ROUTINES                               *}
{*                                                                          *}
{****************************************************************************}
{* PS_InitPlot           -  Expects a properly initialised PlotInfo record  *}
{*                          to be passed to it as ScreenPI. It then copies  *}
{*                          the appropriate parts of that info into PS_PI   *}
{*                          as well as setting the Frame information in     *}
{*                          PS_PI to the standard PostScript Frame defined  *}
{*                          by the global constants PS_Frm(mumble).         *}
{* PS_SetForPlotting     -  Sets the PostScript interpreter into a state in *}
{*                          which real world data mapped using ListMap to   *}
{*                          apply the transformation defined by PS_InitPlot *}
{*                          will fall correctly into the frame. Analogous   *}
{*                          to SetFor Drawing.                              *}
{* PS_RestoreAfterPlot   -  Restores PS interpreter graphics state after    *}
{*                          ploting curves. You need to call this if you    *}
{*                          intend the PS output you produce to be capable  *}
{*                          of being assembled into composite pages.        *}
{****************************************************************************}

PROCEDURE PS_InitPlot( VAR PS_PI:PlotInfo;  ScreenPI:PlotInfo);      
PROCEDURE PS_SetForPlotting( VAR P:PlotInfo; VAR T:text);          
PROCEDURE PS_RestoreAfterPlot( VAR T:text );                        




{***************************************************************************}
{*                            LINE DRAWING                                 *}
{*                                                                         *}
{***************************************************************************}
{* PS_Line     - Outputs to text file T the PS instructions to draw a line *}
{*               from X1 Y1 to X2 Y2.                                      *}
{* PS_PolyLine - Outputs to text file T the PS instructions to join all    *}
{*               the points in the pointlist P. Use in preference to       *}
{*               repeated calls to PS_Line since it produces half the      *}
{*               number of PS instructions.                                *}
{***************************************************************************}

PROCEDURE PS_PolyLine( P:PointList; VAR T:text );
PROCEDURE PS_Line( X1,Y1,X2,Y2:INTEGER; VAR T:text );               




{***************************************************************************}
{*                            POINT MARKING                                *}
{*                                                                         *}
{***************************************************************************}
{* PS_PlotMark - Outputs to text file T the PS instructions to draw a mark *}
{*               of type M at X Y.                                         *}
{* PS_PolyMark - Outputs to text file T the PS instructions to mark all    *}
{*               the points in the pointlist P with a mark of type M.      *}
{*               Use in preference to repeated calls to PS_PlotMark since  *}
{*               it produces half the number of PS instructions.           *}
{***************************************************************************}

PROCEDURE PS_PlotMark( X,Y:INTEGER; M:MarkType; VAR T:text);        
PROCEDURE PS_PolyMark( P:PointList; M:MarkType; VAR T:text);        



{***************************************************************************}
{*                           FRAME PLOTTING                                *}
{*                                                                         *}
{***************************************************************************}
{* PS_PlotFrame - Exactly analogous to DrawFrame in PlotLib                *}
{***************************************************************************}

PROCEDURE PS_PlotFrame( P:PlotInfo; VAR T:text);                    



{***************************************************************************}
{*                                                                         *}
{*                                PsPlot.p                                 *}
{*                                                                         *}
{*        Implementation for PostScript plotting extension to PlotLib      *}
{*                                                                         *}
{*    Author: WSC Gurney                              Last Update: 2/4/92  *}
{*                                                                         *}
{***************************************************************************}

IMPLEMENTATION



PROCEDURE PS_InitPlot;

VAR FrmLenX,FrmLenY:INTEGER;

BEGIN PS_PI:=ScreenPI;
      WITH PS_PI,Frame
      DO BEGIN Bottom:=PS_FrmOrigY;
               Top:=Bottom+TicksY*(PS_FrmHt DIV TicksY);
               Left:=PS_FrmOrigX;
               Right:=Left+TicksX*(PS_FrmWd DIV TicksX);
               FrmLenX:=Right-Left;
               FrmLenY:=Top-Bottom;
               OffsetX:=0;
               OffsetY:=0;
               ScaleX:=FrmLenX/(PlotMaxX-PlotMinX);
               ScaleY:=FrmLenY/(PlotMaxY-PlotMinY);
         END;
END;




PROCEDURE AddLineToPath(VAR T:text; X1,Y1,X2,Y2:INTEGER);

VAR Os,X1S,Y1S,X2S,Y2S,Space:STRING;

BEGIN Space:=' ';
      IntegerToString(X1,X1S);
      IntegerToString(X2,X2S);
      IntegerToString(Y1,Y1S);
      IntegerToString(Y2,Y2S);
      Os:=Space+Space+X1S+Space+Y1S+Space+'moveto';
      WriteLn(T,Os);
      Os:=Space+Space+X2S+Space+Y2S+Space+'lineto';
      WriteLn(T,Os);
END;











PROCEDURE PlotBox( P:PlotInfo; VAR T:text);

VAR Os,OxS,OyS,Hs,Ws,Space:STRING;  FrmHt,FrmWd:INTEGER;

BEGIN WriteLn(T); WriteLn(T,'% Draw Frame'); WriteLn(T);
      Space:=' '; 
      FrmHt:=P.Frame.Top-P.Frame.Bottom;
      FrmWd:=P.Frame.Right-P.Frame.Left;
      IntegerToString(FrmHt,Hs);
      IntegerToString(FrmWd,Ws);
      IntegerToString(P.Frame.Left,OxS);
      IntegerToString(P.Frame.Bottom,OyS);
      Os:=Hs+Space+Ws+Space+OxS+Space+OyS+Space+'frm';
      WriteLn(T,Os);
END;





PROCEDURE PlotTicks( VAR P:PlotInfo; VAR T:text);

VAR Tn,Yt,X1,X2,X3,X4,Xt,Y1,Y2,Y3,Y4:INTEGER;
    FrmLenX,FrmLenY,TickLenX,TickLenY,TickDispX,TickDispY:INTEGER;

BEGIN WITH P,Frame
      DO BEGIN WriteLn(T); WriteLn(T,'% Plot Tick Marks'); WriteLn(T);
               FrmLenX:=Right-Left; FrmLenY:=Top-Bottom;
	       TickLenX:=FrmLenX DIV 150;
	       IF TickLenX<2 THEN TickLenX:=2;
	       TickLenY:=FrmLenY DIV 100;
	       IF TickLenY<2 THEN TickLenY:=2;
	       X1:=Left; X2:=X1+TickLenX;
	       X3:=Right; X4:=X3-TickLenX;
	       TickDispY:= FrmLenY DIV TicksY;
	       TickDispX:= FrmLenX DIV TicksX;
               WriteLn(T,'newpath');
	       FOR Tn:=1 TO TicksY-1
	       DO BEGIN Yt:=Bottom+Tn*TickDispY;
			AddLineToPath(T,X1,Yt,X2,Yt);
			AddLineToPath(T,X3,Yt,X4,Yt);
		  END;
	       Y1:=Top; Y2:=Y1-TickLenY;
	       Y3:=Bottom; Y4:=Y3+TickLenY;
	       FOR Tn:=1 TO TicksX
	       DO BEGIN Xt:=Left+Tn*TickDispX;
			AddLineToPath(T,Xt,Y1,Xt,Y2);
			AddLineToPath(T,Xt,Y3,Xt,Y4);
		  END;
               WriteLn(T,'stroke');
	 END;
END;














PROCEDURE PlotXScale( VAR P:PlotInfo; VAR T:text );

VAR LabVal:DOUBLE; Os,Xs,Ls,Ys,Space,Ob,Cb:STRING;
    XPos,YPos,TickNo,TickDisp:INTEGER;

BEGIN WITH P,Frame
      DO BEGIN WriteLn(T); WriteLn(T,'% Plot X Scale Markings'); WriteLn(T);
               TickDisp:=(Right-Left) DIV TicksX;  
               Space:=' '; Ob:='('; Cb:=')';
               FOR TickNo:=0 TO TicksX
               DO BEGIN LabVal:=LabMinX+TickNo*LabIncX;
                        RealToString(LabVal,6,Ls);
                        Ls:=Ob+Ls+Cb;
(*Revised ST 22/11/93*) YPos:=Bottom;
                        IntegerToString(YPos,Ys);
	                XPos:=Left+TickDisp*TickNo;
         	        IntegerToString(XPos,Xs);
        (*Revised*)     Os:=Ls+Space+Xs+Space+Ys+Space+'pcby';
                        WriteLn(T,Os);
			IF (TickNo=TicksX) AND (Length(PowerX)>0)
	(*Revised*)	THEN BEGIN YPos:=YPos-ROUND(1.0*PS_StdChrHt);
				   IntegerToString(YPos,Ys);
                                   Os:=Ob+PowerX+Cb;
        (*Revised*)                Os:=Os+Space+Xs+Space+Ys+Space+'pcby';  
                                   WriteLn(T,Os);
			     END;
		  END;
	 END;
END;


PROCEDURE PlotYScale( VAR P:PlotInfo; VAR T:text; VAR yld:INTEGER );

VAR LabVal:DOUBLE; Os,Xs,Ys,Ls,Space,Ob,Cb:STRING;
    XPos,YPos,TickNo,TickDisp:INTEGER;

BEGIN WITH P,Frame
      DO BEGIN WriteLn(T); WriteLn(T,'% Plot Y Scale Markings'); WriteLn(T);
               Space:=' '; Ob:='('; Cb:=')'; yld:=0;
               TickDisp:=(Top-Bottom) DIV TicksY;
               FOR TickNo:=0 TO TicksY
               DO BEGIN LabVal:=LabMinY+TickNo*LabIncY;
         	        RealToString(LabVal,6,Ls);
                        IF Length(Ls)>yld THEN yld:=Length(Ls);
                        Ls:=Ob+Ls+Cb;
	                YPos:=Bottom + TickDisp*TickNo;
                        IntegerToString(YPos,Ys);
	                IntegerToString(Left,Xs);
         	        Os:=Ls+Space+Xs+Space+Ys+Space+'prj';
                        WriteLn(T,Os);
			IF TickNo=TicksY
			THEN BEGIN YPos:=YPos-ROUND(1.0*PS_StdChrHt);
				   IntegerToString(YPos,Ys);
                                   IF Length(PowerY)>yld
                                        THEN yld:=Length(PowerY);
                                   Os:=Ob+PowerY+Cb;
                                   Os:=Os+Space+Xs+Space+Ys+Space+'prj';
                                   WriteLn(T,Os);
			     END;
		  END;
	 END;
END;



FUNCTION Expand(InStr:String):STRING;

VAR Count:INTEGER;

BEGIN Count:=0;
      WHILE Count<=Length(InStr)
      DO BEGIN IF (InStr[Count]='(') OR (InStr[Count]=')') OR (InStr[Count]='\')
               THEN BEGIN Insert('\',InStr,Count);
                          Count:=Count+1;
                    END;
               Count:=Count+1;
         END;
      Expand:=InStr;
END;



PROCEDURE PlotXLegend( VAR P:PlotInfo; VAR T:text);

VAR Ob,Cb,Space,Xs,Ys,Os:STRING; XPos,YPos:INTEGER;

BEGIN Ob:='('; Cb:=')'; Space:=' ';
      XPos:=(P.Frame.Right+P.Frame.Left) DIV 2;
      IntegerToString(XPos,Xs);
      YPos:=P.Frame.Bottom-ROUND(3.0*PS_StdChrHt);
      IntegerToString(YPos,Ys);
      Os:=Ob+Expand(P.XLegnd)+Cb+Space+Xs+Space+Ys+Space+'pch';
      WriteLn(T); WriteLn(T,'% Write X Legend'); 
      WriteLn(T,Os);
END;




PROCEDURE PlotYLegend( VAR P:PlotInfo; VAR T:text; YLd:INTEGER );

VAR Ob,Cb,Space,Xs,Ys,Os:STRING; XPos,YPos:INTEGER;

BEGIN Ob:='('; Cb:=')'; Space:=' ';
      YPos:=(P.Frame.Top+P.Frame.Bottom) DIV 2;
      IntegerToString(YPos,Ys);
      XPos:=P.Frame.Left-ROUND((YLd+2)*PS_AvChrAsp*PS_StdChrHt);
      IntegerToString(XPos,Xs);
      Os:=Ob+Expand(P.YLegnd)+Cb+Space+Xs+Space+Ys+Space+'pcv';
      WriteLn(T); WriteLn(T,'% Write Y Legend');
      WriteLn(T,Os);
END;




PROCEDURE PlotTitle( VAR P:PlotInfo; VAR T:text );

VAR XPos,YPos:INTEGER;  Ob,Cb,Os,Ys,Xs,Space:STRING;

BEGIN Space:=' '; Ob:='('; Cb:=')';
      WITH P
      DO BEGIN WriteLn(T); WriteLn(T,'% Write Main Title');
               WriteLn(T,'gsave');
               IF DoubleSizeTitle
                THEN BEGIN WriteLn(T,'currentfont 2 scalefont setfont');
                           YPos:=Frame.Top+ROUND(0.8*PS_StdChrHt);
                     END
                ELSE YPos:=Frame.Top+ROUND(0.8*PS_StdChrHt);
               XPos:=(Frame.Right+Frame.Left) DIV 2;
               IntegerToString(XPos,Xs);
               IntegerToString(YPos,Ys);
               Os:=Ob+Expand(Title)+Cb+Space+Xs+Space+Ys+Space+'pch';
               WriteLn(T,Os);
               WriteLn(T,'grestore');
         END; 
END;











PROCEDURE PS_SetForPlotting;

VAR FoX,FoY,FrmWd,FrmHt:INTEGER;  Zs,Hs,Ws,Xs,Ys,Space:STRING;

BEGIN WITH P.Frame
      DO BEGIN FoX:=Left; FoY:=Bottom; Space:=' '; Zs:='0';
               FrmHt:=Top-Bottom;  FrmWd:=Right-Left;
         END;
      WriteLn(T); WriteLn(T,'% Prepare for curve plotting');
      WriteLn(T,'% Save graphics state, Origin->Frame.Origin, Clip->Frame');
      WriteLn(T,'gsave');
      IntegerToString(FoX,Xs);
      IntegerToString(FoY,Ys);
      WriteLn(T,Xs+Space+Ys+Space+'translate');
      IntegerToString(FrmHt,Hs);
      IntegerToString(FrmWd,Ws);
      WriteLn(T,Hs+Space+Ws+Space+Zs+Space+Zs+Space+'clpfrm');
END;



PROCEDURE PS_RestoreAfterPlot;

BEGIN WriteLn(T); WriteLn(T,'%Restore graphics state after curve plot');
      WriteLn(T,'grestore'); WriteLn(T);
END;



PROCEDURE PS_PolyLine;

VAR PntNo:INTEGER; Xs,Ys,Space:STRING;

BEGIN Space:=' ';
      WriteLn(T); WriteLn(T,'% Plot a curve'); WriteLn(T);
      WriteLn(T,'newpath');
      WITH P.ListPtr^[1]
      DO BEGIN IntegerToString(across,Xs); 
               IntegerToString(down,Ys);
               WriteLn(T,Space+Space+Xs+Space+Ys+Space+'moveto');
          END;
      FOR PntNo:=2 TO P.NoOfPoints
        DO WITH P.ListPtr^[PntNo] 
           DO BEGIN IntegerToString(across,Xs); 
                    IntegerToString(down,Ys);
                    WriteLn(T,Space+Space+Xs+Space+Ys+Space+'lineto');
              END;
       WriteLn(T,'stroke');
END;




PROCEDURE PS_Line;

BEGIN WriteLn(T); WriteLn(T,'% Plot a line'); 
      WriteLn(T,'newpath');
      AddLineToPath(T,X1,Y1,X2,Y2);
      WriteLn(T,'stroke');
END;






PROCEDURE PS_PlotMark;

VAR Xs,Ys,Ms,Space:STRING;  

BEGIN Space:=' ';
      CASE M OF
        Dot        : Ms:='pmk';        Cross   : Ms:='xmk';
        Triangle   : Ms:='tmk';        Square  : Ms:='smk';
        OpenCircle : Ms:='cmk';        Diamond : Ms:='dmk';
      END;
      IntegerToString(X,Xs);  IntegerToString(Y,Ys);
      WriteLn(T); WriteLn(T,'% Plot a single marker');
      WriteLn(T,Xs+Space+Ys+Space+Ms);
END;


PROCEDURE PS_PolyMark;

VAR Xs,Ys,Ms,Space:STRING;  Pn:INTEGER;

BEGIN Space:=' ';
      CASE M OF
        Dot        : Ms:='pmk';        Cross   : Ms:='xmk';
        Triangle   : Ms:='tmk';        Square  : Ms:='smk';
        OpenCircle : Ms:='cmk';        Diamond : Ms:='dmk';
      END;
     WriteLn(T); WriteLn(T,'% Mark a series of points');
     FOR Pn:=1 TO P.NoOfPoints
     DO WITH P.ListPtr^[Pn]
        DO BEGIN IntegerToString(across,Xs);  IntegerToString(down,Ys);
                 WriteLn(T,Xs+Space+Ys+Space+Ms);
           END;
END;


PROCEDURE PS_PlotFrame;

VAR YLegDisp:INTEGER;

BEGIN YLegDisp:=2;
      PlotBox(P,T);
      PlotTicks(P,T);
      IF NOT P.SuppressXScale THEN PlotXScale(P,T);
      IF NOT P.SuppressYScale THEN PlotYScale(P,T,YLegDisp);
      IF Length(P.XLegnd)>0 THEN PlotXLegend(P,T);
      IF Length(P.YLegnd)>0 THEN PlotYLegend(P,T,YLegDisp);
      IF Length(P.Title)>0  THEN PlotTitle(P,T);
END;

BEGIN
END.
