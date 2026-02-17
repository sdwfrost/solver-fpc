{***************************************************************************}
{*                                                                         *}
{*                                PlotLib.p                                *}
{*                                                                         *}
{*             Implementation for SUN Pascal Module PlotLib                *}
{*                                                                         *}
{*   Author: WSC Gurney                           Last Revision: 28/5/91   *}
{*                                                                         *}
{***************************************************************************}
UNIT PlotLib;


INTERFACE
USES MSWinLib,TurboP;

{***************************************************************************}
{*                                                                         *}
{*                 EXPORTED CONSTANT AND TYPE DEFININTIONS                 *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*    DataPoint   - Single Real World Data Point                           *}
{*    DataList    - Information Record for a group of real world data      *}
{*                  points. NoOfValues specifies the current size of the   *}
{*                  group. ListPtr points to the array containing the data *}
{*    ScreenPoint - Pair of integers specifying a point on the screen      *}
{*    PointList   - Information record for a group of screen points.       *}
{*                  NoOfPoints specifies the current size of the group     *}
{*                  ListPtr points to the array containing the data        *}
{*    PlotInfo    - Information Record to support a single X-Y data plot   *}
{*                  The behaviour of the frame drawing routine DrawFrame   *}
{*                  is controlled by SuppressXScale, SuppressYScale, and   *}
{*                  DoubleSizeTitles which effect the scale and axis marks *}
{*                  and default to FALSE, FALSE, TRUE.                     *}
{*    MarkType    - Point marker specifier for MarkAt and MarkPoints       *}
{***************************************************************************}

CONST MaxPoints   = 4000;
      TitleFontName = 'Titlefontname';

TYPE DataPoint    = RECORD X,Y:DOUBLE END;
     DataPointArr = ARRAY[1..MaxPoints] OF DataPoint;
     DataList     = RECORD NoOfValues:INTEGER; ListPtr:^DataPointArr END;
     ScreenPoint  = RECORD across,down:INTEGER END;
     ScrnPointArr = ARRAY[1..MaxPoints] OF ScreenPoint;
     PointList    = RECORD NoOfPoints:INTEGER; ListPtr:^ScrnPointArr END;
     ScreenBox    = RECORD Top,Bottom,Left,Right:INTEGER END;
     PlotInfo     = RECORD DataMinX,DataMaxX,DataMinY,DataMaxY : DOUBLE;
			   PlotMinX,PlotMaxX,PlotMinY,PlotMaxY : DOUBLE;
			   Frame,ViewPort                      : ScreenBox;
			   TicksX,TicksY                       : INTEGER;
			   LabMinX,LabMinY,LabIncX,LabIncY     : DOUBLE;
			   PowerX,PowerY,Title,XLegnd,YLegnd   : STRING;
			   ScaleX,ScaleY,OffsetX,OffsetY       : DOUBLE;
                           SuppressXScale,SuppressYScale       : BOOLEAN;
                           DoubleSizeTitle                     : BOOLEAN;
                           PlotWinPtr                          : ^WinRec;
                           TitleFontPtr                        : FontID;
      		    END;
      MarkType    = (Dot,Cross,Triangle,Square,OpenCircle,Diamond);



{***************************************************************************}
{*                                                                         *}
{*                            FRAME DEFINITION                             *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*   DefineFrame - Determines screen coordinates of a box defined in       *}
{*                 normalised units - width=desired width/screenwidth etc. *}
{*                 sets appropriate coordinates into P                     *}
{*   SetMainTitle- Set main title in plotinfo P to string 'T'              *}
{*   SetXLegend  - Set X legend in plotinfo P to string 'Xl'               *}
{*   SetYLegend  - Set Y legend in plotinfo P to string 'Yl'               *}
{*   SetScales   - Set up scaling parameters for data defined by Xmin,Xmax *}
{*                 Ymin,Ymax to be plotted into the frame currently held   *}
{*                 in plotinfo P. Self evidently NOT to be called BEFORE a *}
{*                 to DefineFrame                                          *}
{*   DrawFrame   - Draw, scalemark and title the frame defined in P. MUST  *}
{*                 be preceeded by calls to DefineFrame,SetScales,and the  *}
{*                 title setting procedures. Calls SetforDrawing before    *}
{*                 return                                                  *}
{*   SetForDrawing Set the current viewport to coincide with the frame     *}
{*                 defined in P. MUST do this for curve drawing to work    *}
{*                 since drawing and clipping are both viewport relative   *}
{*                                                                         *}
{***************************************************************************}


PROCEDURE DefineFrame(Height,Width,LowerMarg,LeftMarg:DOUBLE;
                                  VAR Win:WinRec; VAR P:PlotInfo);  
PROCEDURE SetScales( MinX,MaxX,MinY,MaxY:DOUBLE; 
                                                  VAR P:PlotInfo);
PROCEDURE SetMainTitle( T:STRING; VAR P:PlotInfo );
PROCEDURE SetXLegend( Xl:STRING; VAR P:PlotInfo );
PROCEDURE SetYLegend( Yl:STRING; VAR P:PlotInfo );
PROCEDURE SetForDrawing( VAR P:PlotInfo );
PROCEDURE DrawFrame( VAR P:PlotInfo );






























{***************************************************************************}
{*                                                                         *}
{*                          HANDLING REAL WORLD DATA                       *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*   ListMap - Scale the data described by 'I' so as to enable it to be    *}
{*             plotted in the frame described in P. Write the resulting    *}
{*             screen coordinates into the pointlist described by 'O'      *}
{*                                                                         *}
{***************************************************************************}



PROCEDURE ListMap(VAR I:DataList; VAR O:PointList; VAR P:PlotInfo );


{***************************************************************************}
{*                                                                         *}
{*                      MARKING POINTS ON GRAPHS                           *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*   MarkAt     - Places mark of type M at X,Y                             *}
{*   MarkPoints - Marks set of points described by PntList with mark M     *}
{*                                                                         *}
{***************************************************************************}

PROCEDURE MarkAt( VAR W:WinRec; X,Y:INTEGER;  M:MarkType );
PROCEDURE MarkPnts( VAR W:WinRec; P:PointList; M:MarkType );        


{**************************************************************************}
{*                                                                        *}
{*                      DRAWING LINES ON GRAPHS                           *}
{*                                                                        *}
{**************************************************************************}
{*                                                                        *}
{*   Use the Procedures provided by the Winlib Module                     *}
{*                                                                        *}
{**************************************************************************}



IMPLEMENTATION

TYPE MarkSpec   = ARRAY[1..5] OF ARRAY[1..2] OF INTEGER;

VAR   DSpec  :MarkSpec;
      SSpec  :MarkSpec;
      TSpec  :MarkSpec;
      CSpec  :MarkSpec;




PROCEDURE DefineFrame;

VAR FrMxX,FrMxY:INTEGER;

BEGIN P.PlotWinPtr:=addr( Win );
      LoadFont(TitleFontName,P.TitleFontPtr);
      FrMxX:=P.PlotWinPtr^.MaxWidth;
      FrMxY:=P.PlotWinPtr^.MaxHeight;
      WITH P.Frame
      DO BEGIN Bottom:= ROUND( FrMxY*(1.0 - LowerMarg) );
               Top   := Bottom - ROUND( FrMxY*Height );
               Left  := ROUND( FrMxX*LeftMarg );
               Right := Left + ROUND( FrMxX*Width );
	 END;
      P.SuppressXScale:=FALSE;
      P.SuppressYScale:=FALSE;
      P.DoubleSizeTitle:=TRUE;

      DSpec[1,1]:=0;  DSpec[1,2]:=4;  DSpec[2,1]:=-4; DSpec[2,2]:=0;
      DSpec[3,1]:=0;  DSpec[3,2]:=-4; DSpec[4,1]:=4;  DSpec[4,2]:=0;
      DSpec[5,1]:=0;  DSpec[5,2]:=4;

      SSpec[1,1]:=-3; SSpec[1,2]:=-3; SSpec[2,1]:=-3; SSpec[2,2]:=3;
      SSpec[3,1]:=3;  SSpec[3,2]:=3;  SSpec[4,1]:=3;  SSpec[4,2]:=-3;
      SSpec[5,1]:=-3; SSpec[5,2]:=-3;

      TSpec[1,1]:=0;  TSpec[1,2]:=-4; TSpec[2,1]:=3; TSpec[2,2]:=4;
      TSpec[3,1]:=-3; TSpec[3,2]:=4;  TSpec[4,1]:=0; TSpec[4,2]:=-4;
      TSpec[5,1]:=0;  TSpec[5,2]:=-4;

      CSpec[1,1]:=-3; CSpec[1,2]:=-3; CSpec[2,1]:=3;  CSpec[2,2]:=3;
      CSpec[3,1]:=0;  CSpec[3,2]:=0;  CSpec[4,1]:=3;  CSpec[4,2]:=-3;
      CSpec[5,1]:=-3; CSpec[5,2]:=3;
END;









PROCEDURE Opt(VAR max,min,lmin,li:DOUBLE; VAR power:STRING; VAR tks:INTEGER);

VAR span,rescale,scale,ScaleDeterminer,nmax,nmin,ns,lmax,LogBase,Ln10:DOUBLE;
    start,len,err,cp,IPower:INTEGER;  ExpStr:STRING;

BEGIN  LogBase:=10.0; Ln10:=ln(LogBase);
       IF max=min THEN max:=max+1.0; span:=max-min;
       IF (span>ABS(max)) AND (span>ABS(min))
       THEN ScaleDeterminer:=span
       ELSE IF ABS(max)>ABS(min) THEN ScaleDeterminer:=ABS(max)
                                 ELSE ScaleDeterminer:=ABS(min);

       IF ScaleDeterminer=0.0
       THEN IPower:=0
       ELSE IF ABS(ScaleDeterminer)<1.0
            THEN IPower:=TRUNC( ln(ABS(ScaleDeterminer))/Ln10 ) -1
            ELSE IPower:=TRUNC( ln(ABS(ScaleDeterminer))/Ln10 );

       IntegerToString(IPower,power);
       IF IPower<0 THEN ExpStr:='E' ELSE ExpStr:='E+';  { work around for  }
       power:=ExpStr+power;                             { SUN pascal bug   }
       DblVAL( '1.0'+power , scale, err);
       nmax:=max/scale; nmin:=min/scale;
       ns:=span/scale; rescale:=1.0;
       WHILE (ns<1.0) AND (rescale>0.01) DO BEGIN ns:=ns*10;
                                                  rescale:=rescale/10
                                            END;
       IF ns>5 THEN li:=2.0*rescale
               ELSE IF ns>3 THEN li:=1.0*rescale
                            ELSE IF ns>1.8 THEN li:=0.5*rescale
                                           ELSE IF ns>1.2 THEN li:=0.3*rescale
                                                          ELSE li:=0.2*rescale;
       lmin:=li*ROUND(nmin/li);
       IF lmin>nmin+0.00000001 THEN lmin:=lmin-li;
       tks:=TRUNC( (nmax-lmin)/li );
       IF (lmin+tks*li)<nmax-0.000000001 THEN tks:=tks+1;
       lmax:=lmin+tks*li;
       min:=lmin*scale; max:=lmax*scale;
       IF (power='E+0') THEN power := '';
 END;




PROCEDURE SetForDrawing;
BEGIN WITH P.ViewPort DO SetClipArea(P.PlotWinPtr^,Left,Top,Right,Bottom);
END;



PROCEDURE SetMainTitle;
BEGIN P.Title:=T END;


PROCEDURE SetXLegend;
BEGIN P.XLegnd:=Xl; END;


PROCEDURE SetYLegend;
BEGIN P.YLegnd:=Yl; END;






PROCEDURE SetScales;

VAR FrmLenX,FrmLenY: INTEGER;

BEGIN WITH P
      DO BEGIN PlotMinX:=MinX; PlotMaxX:=MaxX;
               PlotMinY:=MinY; PlotMaxY:=MaxY;
               Opt( PlotMaxX,PlotMinX,LabMinX,LabIncX,PowerX,TicksX);
               Opt( PlotMaxY,PlotMinY,LabMinY,LabIncY,PowerY,TicksY);
               WITH Frame
               DO BEGIN FrmLenX:= Right - Left;
                        FrmLenY:= Bottom - Top;
                        FrmLenX:= TicksX*ROUND( FrmLenX/TicksX );
                        FrmLenY:= TicksY*ROUND( FrmLenY/TicksY );
			Right  := Left + FrmLenX;
			Top    := Bottom - FrmLenY;
		  END;
	       WITH ViewPort
	       DO BEGIN Left  :=Frame.Left+1;
			Right :=Frame.Right-1;
			Top   :=Frame.Top+1;
			Bottom:=Frame.Bottom-1;
		  END;
	       OffsetX := Frame.Left;
	       OffsetY := Frame.Bottom;
	       ScaleX  := FrmLenX/(PlotMaxX-PlotMinX);
	       ScaleY  := FrmLenY/(PlotMinY-PlotMaxY);
	 END;
END;



PROCEDURE WriteTicks( VAR P:PlotInfo );

VAR Tn,Yt,X1,X2,X3,X4,Xt,Y1,Y2,Y3,Y4:INTEGER;
    FrmLenX,FrmLenY,TickLenX,TickLenY,TickDispX,TickDispY:INTEGER;

BEGIN WITH P,Frame
      DO BEGIN FrmLenX:=Right-Left; FrmLenY:=Bottom-Top;
	       TickLenX:=FrmLenX DIV 150;
	       IF TickLenX<2 THEN TickLenX:=2;
	       TickLenY:=FrmLenY DIV 100;
	       IF TickLenY<2 THEN TickLenY:=2;
	       X1:=Left; X2:=X1+TickLenX;
	       X3:=Right; X4:=X3-TickLenX;
	       TickDispY:= FrmLenY DIV TicksY;
	       TickDispX:= FrmLenX DIV TicksX;
	       FOR Tn:=1 TO TicksY-1
	       DO BEGIN Yt:=Top+Tn*TickDispY;
			Line(P.PlotWinPtr^,X1,Yt,X2,Yt);
			Line(P.PlotWinPtr^,X3,Yt,X4,Yt); 
		  END;
	       Y1:=Top; Y2:=Y1+TickLenY;
	       Y3:=Bottom; Y4:=Y3-TickLenY;
	       FOR Tn:=1 TO TicksX
	       DO BEGIN Xt:=Left+Tn*TickDispX;
			Line(PlotWinPtr^,Xt,Y1,Xt,Y2);
			Line(PlotWinPtr^,Xt,Y3,Xt,Y4);
		  END;
	 END;
END;







PROCEDURE WriteXScale( VAR P:PlotInfo );

VAR LabVal:DOUBLE; Os:STRING;
    XPos,YPos,TickNo,TickDisp,TxHt,TxWd,PwWd:INTEGER;

BEGIN WITH P,Frame
      DO BEGIN TickDisp:=(Right-Left) DIV TicksX;
               FOR TickNo:=0 TO TicksX
               DO BEGIN LabVal:=LabMinX+TickNo*LabIncX;
                        RealToString(LabVal,6,Os);
                        TxHt:=TextHeight(Os,PlotWinPtr^);
                        TxWd:=TextWidth(Os,PlotWinPtr^);
	                YPos:=Bottom + ROUND( TxHt*1.2 );     {1.9}
	                XPos:=Left+TickDisp*TickNo-(TxWd DIV 2);
         	        OutTextXY(PlotWinPtr^,XPos,YPos,Os);
			IF TickNo=TicksX
			THEN BEGIN PwWd:=TextWidth(PowerX,PlotWinPtr^);
                                   XPos:=XPos+TxWd-PwWd;
                                   YPos:=YPos+ROUND(1.0*TxHt);    {1.3}
				   OutTextXY(PlotWinPtr^,XPos,YPos,PowerX);
			     END;
		  END;
	 END;
END;







PROCEDURE WriteYScale( VAR P:PlotInfo );

VAR LabVal:DOUBLE; Os,Ds:STRING;
    TxHt,TxWd,XPos,YPos,TickNo,TickDisp:INTEGER;

BEGIN WITH P,Frame
      DO BEGIN TickDisp:=(Bottom-Top) DIV TicksY;
               FOR TickNo:=0 TO TicksY
               DO BEGIN LabVal:=LabMinY+TickNo*LabIncY;
         	        RealToString(LabVal,6,Os);
                        Ds:=Os+'0';
                        TxHt:=TextHeight(Os,PlotWinPtr^);
                        TxWd:=TextWidth(Ds,PlotWinPtr^);
	                YPos:=Bottom - TickDisp*TickNo + (TxHt DIV 2);
	                XPos:=Left-TxWd;
         	        OutTextXY(PlotWinPtr^,XPos,YPos,Os);
			IF TickNo=TicksY
			THEN BEGIN Ds:=PowerY+'0';
                                   XPos:=Left-TextWidth(Ds,PlotWinPtr^);
                                   YPos:=YPos+ROUND(1.3*TxHt);
				   OutTextXY(PlotWinPtr^,XPos,YPos,PowerY);
			     END;
		  END;
	 END;
END;










PROCEDURE WriteMainTitle( VAR P:PlotInfo );

VAR Xpos,Ypos,TxLen,Fa,Fd,Sa,Sd,Dr:INTEGER;  OldFont:FontID;  
    T:CString;  FntP:FontID;

BEGIN WITH P
      DO BEGIN SaveCurFont(PlotWinPtr^,OldFont);
               IF DoubleSizeTitle
		  THEN SetFont(PlotWinPtr^,TitleFontPtr);
               TxLen:=TextWidth(Title,PlotWinPtr^);
               IF TxLen>(Frame.Right-Frame.Left)
                  THEN SetFont(PlotWinPtr^,OldFont);
               T:=Title; T[Length(Title)+1]:=Chr(0);
               TextExtents(PlotWinPtr^,T,length(Title),Fa,Fd,Sa,Sd);
	       Ypos:=Frame.Top-Fd-2;
	       Xpos:=(Frame.Left+Frame.Right-TxLen) DIV 2;
	       OutTextXY(PlotWinPtr^,Xpos,Ypos,Title);
               SetFont(PlotWinPtr^,OldFont) 
	 END;
END;      



PROCEDURE WriteXLegend( VAR P:PlotInfo );

VAR Xpos,Ypos,TxWd,TxHt:INTEGER;

BEGIN WITH P
      DO BEGIN TxWd:=TextWidth(XLegnd,PlotWinPtr^);
               TxHt:=TextHeight('X',PlotWinPtr^);
	       Xpos:=(Frame.Left+Frame.Right-TxWd) DIV 2;
	       Ypos:=Frame.Bottom+ROUND(3.0*TxHt);     {4.5}
	       OutTextXY(PlotWinPtr^,Xpos,Ypos,XLegnd);
	 END;
END;



PROCEDURE ListMap;

VAR Temp:DOUBLE; Pn:INTEGER;

BEGIN IF (I.NoOfValues <1 )
      THEN O.NoOfPoints:=0
      ELSE BEGIN O.NoOfPoints:=I.NoOfValues;
		 FOR Pn:=1 TO O.NoOfPoints
		 DO BEGIN Temp:=I.ListPtr^[Pn].X - P.PlotMinX;
			  Temp:=P.OffsetX + Temp*P.ScaleX;
			  IF Temp>MaxLongInt THEN Temp:=MaxLongInt;
			  IF Temp<-MaxLongInt THEN Temp:=-MaxLongInt;
			  O.ListPtr^[Pn].across:=ROUND(Temp);
			  Temp:=I.ListPtr^[Pn].Y - P.PlotMinY;
			  Temp:=P.OffsetY + Temp*P.ScaleY;
			  IF Temp>MaxLongInt THEN Temp:=MaxLongInt;
			  IF Temp<-MaxLongInt THEN Temp:=MaxLongInt;
			  O.ListPtr^[Pn].down:=ROUND(Temp);
		    END;
           END;

END;



PROCEDURE WriteYLegend( VAR P:PlotInfo );

VAR Xpos,Ypos,YCent,Cn,StLen,Fa,Fd,Sa,Sd,SLa,SLd,Dr:INTEGER; 
    Os:STRING; T:CString; { SbCur,SbLst:XCharStruct;}   FntP:FontID;

BEGIN WITH P
      DO BEGIN FntP:=PlotWinPtr^.OwnFontInfo; 
               T[1]:=' '; T[2]:=CHR(0);            
               YCent:=(Frame.Bottom+Frame.Top) DIV 2;
	       Xpos:=Frame.Left-ROUND( 8.0*TextWidth('0',PlotWinPtr^) );
               StLen:=0;
               FOR Cn:=1 TO Length(YLegnd)
                   DO BEGIN T[1]:=YLegnd[Cn];
                            TextExtents(PlotWinPtr^,T,1,Fa,Fd,SLa,SLd);
                            StLen:=StLen+SLa+SLd+4;
                      END;
               Ypos:=YCent+(StLen DIV 2);
               Os:=' ';
               FOR Cn:= Length(YLegnd) DOWNTO 1
                   DO BEGIN Os[1]:=YLegnd[Cn]; 
                            IF Os[1]=' ' THEN T[1]:='A' ELSE T[1]:=Os[1];
                            TextExtents(PlotWinPtr^,T,1,Fa,Fd,Sa,Sd);
                            IF Cn<Length(YLegnd) 
                              THEN Ypos:=Ypos-SLa-Sd-4;
                            OutTextXY(PlotWinPtr^,Xpos,Ypos,Os);
                      END;
	 END;
END;











PROCEDURE DrawFrame;

BEGIN DisableClipping(P.PlotWinPtr^);
      WITH P.Frame DO DrawRectangle( P.PlotWinPtr^, Left,Top,Right,Bottom );
      WriteTicks(P);
      IF NOT P.SuppressXScale THEN WriteXScale(P);
      IF NOT P.SuppressYScale THEN WriteYScale(P);
      IF Length(P.Title)>0 THEN WriteMainTitle(P);
      IF Length(P.XLegnd)>0 THEN WriteXLegend(P);
      IF Length(P.YLegnd)>0 THEN WriteYLegend(P);
      SetForDrawing(P);
      FlushDisplay;
END;















PROCEDURE MarkAt;

VAR TM:MarkSpec; i,X1,X2,Y1,Y2:INTEGER;

BEGIN CASE M OF
           Square     : TM:=SSpec;
	   Diamond    : TM:=DSpec;
	   Triangle   : TM:=TSpec;
	   Cross      : TM:=CSpec;
           Dot        : ;
           OpenCircle : ;
      END;
      IF M=OpenCircle
	 THEN Circle(W,X,Y,3)
	 ELSE IF M=Dot
	      THEN Circle (W,X,Y,1)
    	      ELSE FOR i:=1 TO 4 DO 
                   BEGIN X1:=X+TM[i,1];   Y1:=Y+TM[i,2];
                         X2:=X+TM[i+1,1]; Y2:=Y+TM[i+1,2];
                         Line(W,X1,Y1,X2,Y2);
                   END;

END;




PROCEDURE MarkPnts;

VAR i:INTEGER;

BEGIN FOR i:=1 TO P.NoOfPoints DO WITH P.ListPtr^[i] DO MarkAt(W,across,down,M);
END;

BEGIN
END.

