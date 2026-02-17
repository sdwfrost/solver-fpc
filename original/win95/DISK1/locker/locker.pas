
{*************************************************************************}
{*                                                                       *}
{*                                LOCKER.P                               *}
{*                                                                       *}
{*  Author: W Gurney                             Last Revision : 27/1/93 *}
{*                                                                       *}
{*************************************************************************}

{*************************************************************************}
{*  Iterates a circle-map defined by "map.def" to see if the process     *}
{*  reaches a stable cycle. If stable cycle is found the stationary      *}
{*  phases are tested against the condition defined in "map.exc" to      *}
{*  look for extinction.                                                 *}
{*************************************************************************}

program LOCKER(input,output);

{*************************************************************************}
{*                              DEPENDENCIES                             *}
{*************************************************************************}

USES TurboP,MSWinLib,PlotLib;

{*************************************************************************}
{*                     FUNCTION ModOne(X) - returns X MOD 1              *}
{*************************************************************************}

FUNCTION ModOne( X:DOUBLE ):DOUBLE;
BEGIN X:=(X-trunc(X)); 
      IF X>=0.0 THEN ModOne:=X ELSE ModOne:=1.0+X; 
END;


CONST {Qx=400;  Qy=30;  Ax=400;  Ay=60;  Cx=0.5; Cy=0.87;}
      Qx=300;  Qy=20; { Ax=400;  Ay=60; Cx=0.5; Cy=0.87; Redundant }

      FinMes =  'FINISHED: Hit a key twice to continue';

      MaxColor  = 15;
      Color0    = 'White';              Color1  = 'ForestGreen';
      Color2    = 'Red';                Color3  = 'Blue';
      Color4    = 'LightGrey';          Color5  = 'Magenta';
      Color6    = 'Cyan';               Color7  = 'Plum';
      Color8    = 'Turquoise';          Color9  = 'Maroon';
      Color10   = 'Green';              Color11 = 'Navy';
      Color12   = 'Sienna';             Color13 = 'Yellow';
      Color14   = 'FireBrick';          Color15 = 'Black';


     { OpWinTop = 100;    OpWinLeft =100;
      OpWinWidth = 800;  OpWinHeight=600;}

      OpWinTop       = 15;  OpWinLeft      = 15;
      OpWinWidth     = 600; OpWinHeight    = 430;

      FrmHeight      = 0.55;          FrmWidth    = FrmHeight*1.14;
      FrmBotMarg     = 0.3;           FrmLeftMarg = 0.19;

      Version='5.06';

      BannerFontName = 'Bannerfontname';

      LineHt_Ch =1.2;

      LMarg=20 ;   LCol=200;   RCol=400;








{*************************************************************************}
{*                         USER PROBLEM DEFINITION                       *}
{*************************************************************************}

{$I map.def}



{*************************************************************************}
{*                         TYPE DEFINITIONS                              *}
{*************************************************************************}

TYPE MapRec =RECORD XVarNum,YVarNum              :INTEGER;
                    Caption,MTitle,XTitle,YTitle :STRING;
                    Coeffs                       :CfVec;
             END;
     SeqRec =RECORD MaxLen:INTEGER;   RptLen:INTEGER;
		    RptFound:BOOLEAN; Acc,LocalAcc:DOUBLE;
		    Theta:ARRAY[0..2100] OF DOUBLE;
	     END;
     ScanRec=RECORD Kmn,Kmx,Ksc,Tmn,Tmx,Tsc:DOUBLE;
		    PixInc                 :INTEGER;
	     END;
     WinSetRec = RECORD Mfill,Mtxt,Mbdr,Dfill,NBgd : ColorID;
                        CntMs,BxMs,EoE,NulSt       : BOOLEAN;
                 END;
     PalArray  = ARRAY[0..MaxColor] OF ColorID;





{***************************************************************************}
{*                         EXTINCTION DEFINITION                           *}
{***************************************************************************}

{$I map.exc}




{***************************************************************************}
{*                           GLOBAL VARIABLES                              *}
{***************************************************************************}

VAR Map                                :MapRec;
    StatPhases                         :SeqRec;
    Scan                               :ScanRec;
    K,Fx,Fy                            :DOUBLE;
    Va,Vd,Vo,Ha,Hd,Ho,PixelColor,LkNm  :INTEGER;
    NrmChrHt,NrmChrWd,WinCenX,BnrChrHt :INTEGER;
    LastLine,NrmLineHt                 :INTEGER;
    OwExt,EmExt,Dump,NoFind,again      :BOOLEAN;
    Dummy                              :KeyStr;
    OS,space,Nx,Ny                     :STRING;
    P                                  :PlotInfo;
    Palette                            :PalArray;
    OpWin                              :WinRec;
    BannerFont                         :FontID;
    WinState                           :WinSetRec;





PROCEDURE InitLocker;

VAR Cn:INTEGER; B:SysRec;  BlackID,WhiteID,GreyID:ColorID;

BEGIN space:=' ';  StatPhases.Acc:=1E-5;  OpWin.NullStart:=TRUE;
      StartDisplay;
      BlackID:=GetColorID('Black');
      WhiteID:=GetColorID('White');
      GreyID:=GetColorID('LightGrey');
      SaveDefaults(B);
        B.DefFgd:=BlackID;   
        B.DefBgd:=WhiteID;
        B.DefBdr:=BlackID; 
      RestoreDefaults(B);     
      LoadFont(BannerFontName,BannerFont);
      CurWinName:='LOCKER Rev '+Version; 
      OpenWindow(OpWin,OpWinLeft,OpWinTop,OpWinWidth,OpWinHeight);
      OpWin.MsgFillColor:=WhiteID;
      OpWin.DataFillColor:=GreyID;
      Palette[0]:=OpWin.Bgd;              
      IF MonoDisplay
      THEN FOR Cn:=1 TO MaxColor DO Palette[Cn]:=OpWin.Fgd
      ELSE 
      BEGIN Palette[1]:=GetColorID(Color1); Palette[9]:=GetColorID(Color9);
            Palette[2]:=GetColorID(Color2); Palette[10]:=GetColorID(Color10);
            Palette[3]:=GetColorID(Color3); Palette[11]:=GetColorID(Color11);
            Palette[4]:=GetColorID(Color4); Palette[12]:=GetColorID(Color12);
            Palette[5]:=GetColorID(Color5); Palette[13]:=GetColorID(Color13);
            Palette[6]:=GetColorID(Color6); Palette[14]:=GetColorID(Color14);
            Palette[7]:=GetColorID(Color7); Palette[15]:=GetColorID(Color15);  
            Palette[8]:=GetColorID(Color8);
      END; 
      NrmChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRTSUVWXYZ',OpWin);
      NrmChrWd:=TextWidth('a',OpWin);
      NrmLineHt:=ROUND(LineHt_Ch*NrmChrHt); 
      WinCenX:=OpWin.MaxWidth DIV 2;
      OpWin.NullStart:=TRUE; 
END;




PROCEDURE SaveState( VAR W:WinRec; VAR B:WinSetRec );
BEGIN B.Mfill:=W.MsgFillColor;   B.Mtxt:=W.MsgTxtColor;
      B.Mbdr:=W.MsgBdrColor;     B.Dfill:=W.DataFillColor;
      B.NBgd:=W.Bgd;             B.CntMs:=W.CenterMessages; 
      B.BxMs:=W.BoxMessages;     B.EoE:=W.EraseOnExit;
      B.NulSt:=W.NullStart;      DisableClipping(W);
END;





PROCEDURE RestoreState( VAR W:WinRec; VAR B:WinSetRec );
BEGIN W.MsgFillColor:=B.Mfill;    W.MsgTxtColor:=B.Mtxt;
      W.MsgBdrColor:=B.Mbdr;      W.DataFillColor:=B.Dfill;
      W.Bgd:=B.NBgd;              W.CenterMessages:=B.CntMs;
      W.BoxMessages:=B.BxMs;      W.EraseOnExit:=B.EoE;
      W.NullStart:=B.NulSt;       RestoreClipping(W);
END;





PROCEDURE WriteLogo( VAR BoxBot:INTEGER );

VAR BoxWd,BoxHt,BoxCentX,BoxCentY,BoxTop,BoxLt,BoxRt:INTEGER;
    MesY,BannerX,BannerY:INTEGER;    WinBuf:WinSetRec;
    NormFont:FontId; NormBgd,NormFgd:ColorID;  Os:STRING;

BEGIN SaveState(OpWin,WinBuf);
      OpWin.CenterMessages:=TRUE;      OpWin.BoxMessages:=FALSE;
      SaveCurFont(OpWin,NormFont);     SetFont(OpWin,BannerFont);
      NormFgd:=OpWin.Fgd;              NormBgd:=OpWin.Bgd;
      IF BnrChrHt=0
        THEN BnrChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',OpWin);
      BoxWd:=ROUND( 2.0*TextWidth('SOLVER', OpWin ) );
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
      DrawRectangle(OpWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(OpWin,NormFgd);
      DisplayMessage(OpWin,'LOCKER',BannerX,BannerY);
      SetFont(OpWin,NormFont);
      MesY:=BannerY+ROUND(1.0*BnrChrHt);
      DisplayMessage(OpWin,'Rev '+Version,BannerX,MesY);
      MesY:=BoxBot-ROUND(1.5*NrmChrHt);
      DisplayMessage(OpWin,'Copyright: Univ Strathclyde',BannerX,MesY);
      RestoreState(OpWin,WinBuf);
      {BoxBot:=BoxBot+3*NrmLineHt;}
      BoxBot:=BoxBot+NrmLineHt;   {Sun->PC}
END;



PROCEDURE GetNextSequence( M:MapRec; VAR S:SeqRec );

VAR ThetaM:DOUBLE; Sp:INTEGER;

BEGIN Sp:=0;
      REPEAT Sp:=Sp+1;
             S.Theta[Sp]:=Next(S.Theta[Sp-1],M.Coeffs);
	     S.RptFound:=ABS(S.Theta[Sp]-S.Theta[0])<S.LocalAcc;
     UNTIL (Sp>S.MaxLen) OR S.RptFound;
     IF S.RptFound THEN S.RptLen:=Sp ELSE S.RptLen:=0;
END;



PROCEDURE GetStationaryPhases( VAR S:SeqRec; VAR M:MapRec );
BEGIN WITH S,M
      DO BEGIN MaxLen:=8;
               Theta[MaxLen]:=0.2;
               REPEAT Theta[0]:=Theta[MaxLen];
		      LocalAcc:=Acc*Theta[0];
	              MaxLen:=MaxLen*2;
	              GetNextSequence(M,S);
               UNTIL RptFound OR (MaxLen>1024);
	 END;
END;



PROCEDURE PutBlock( H,V,Sz:INTEGER; PaletteNo:INTEGER; VAR Fr:ScreenBox);

VAR i,j,Ha,Va:INTEGER;

BEGIN SetColor(OpWin,Palette[PaletteNo]);
      FOR i:=(Sz-1) DOWNTO 0
      DO BEGIN Ha:=H-i;
	       IF (Ha<Fr.Right) AND (Ha>Fr.Left)
	       THEN FOR j:=(Sz-1) DOWNTO 0
	       DO BEGIN Va:=V+j; IF (Va>Fr.Top) AND (Va<Fr.Bottom)
			         THEN Point(OpWin,Ha,Va);
		  END;
	 END;
END;








PROCEDURE DisplayLockKey;

VAR B:WinSetRec; Plus:STRING;

CONST {Kx=100; Ky=560;}
       Kx=50; Ky=OpWinHeight-40;   

VAR i,C:INTEGER;  OS:STRING;  OCM:BOOLEAN; Mx:INTEGER;

BEGIN SaveState(OpWin,B); 
      OpWin.CenterMessages:=FALSE; Plus:='+';
      OS:='Lock -->  '; WHILE Length(OS)<49 DO OS:=OS+space;
      DisplayMessage(OpWin,OS,Kx,Ky);
      OpWin.MsgTxtColor:=Palette[MaxColor];  
      Mx:=Kx+TextWidth('Lock -->  ',OpWin);
      FOR i:=1 TO MaxColor-2
      DO BEGIN IntegerToString(i,OS);
	       IF i=MaxColor-2 THEN OS:=OS+Plus;
	       OpWin.MsgFillColor:=Palette[i];
	       DisplayMessage(OpWin,OS,Mx,Ky); 
               Mx:=Mx+TextWidth(OS+'22',OpWin);
	 END;
      Mx:=Mx+TextWidth('22',OpWin);
      OpWin.MsgTxtColor:=Palette[0];
      OpWin.MsgFillColor:=Palette[MaxColor];
      DisplayMessage(OpWin,'No Lock',Mx,Ky);
      Mx:=Mx+TextWidth('No Lock    ',OpWin);
      OpWin.MsgTxtColor:=Palette[MaxColor];
      OpWin.MsgFillColor:=Palette[0];
      DisplayMessage(OpWin,'Extinct',Mx,Ky);
      RestoreState(OpWin,B);
END;













PROCEDURE GetScanSpec( VAR S:ScanRec; VAR Cl:INTEGER );

VAR OS:STRING; B:WinSetRec; Dummy:KeyStr; 

BEGIN SaveState(OpWin,B); 
      WITH OpWin
      DO BEGIN IF NullStart
               THEN BEGIN S.Tmn:=0.0;   S.Tmx:=1.0;
		          S.Kmn:=0.0;   S.Kmx:=1.0;  S.PixInc:=1;
    	            END;
                NullStart:=FALSE;     CenterMessages:=FALSE; 
                EraseOnExit:=FALSE;   BoxMessages:=FALSE;
                MsgFillColor:=B.NBgd;
         END;
      Cl:=Cl+NrmLineHt;
      OS:='HORIZONTAL SCAN ----->';
      DisplayMessage(OpWin,OS,LMarg,Cl);
      GetReal(OpWin,S.Kmn,6,'Low  = ',LCol,Cl);
      REPEAT GetReal(OpWin,S.Kmx,6,'High  = ',RCol,Cl);
	     IF (S.Kmx<=S.Kmn) THEN Beep;
      UNTIL (S.Kmx>S.Kmn);
      Cl:=Cl+NrmLineHt;  OS:='VERTICAL SCAN ------->'; 
      DisplayMessage(OpWin,OS,LMarg,Cl);
      GetReal(OpWin,S.Tmn,6,'Low  = ',LCol,Cl);
      REPEAT GetReal(OpWin,S.Tmx,6,'High  = ',RCol,Cl);
	     IF (S.Tmx<=S.Tmn) THEN Beep;
      UNTIL (S.Tmx>0.0);
      Cl:=Cl+NrmLineHt; OS:='RESOLUTION ---------->'; 
      DisplayMessage(OpWin,OS,LMarg,Cl);
      REPEAT GetInteger(OpWin,S.PixInc,3,'Pixels per Inc = ',LCol,Cl);
	     IF (S.PixInc<1) OR (S.PixInc>=10) THEN Beep;
      UNTIL (S.PixInc>=1) AND (S.PixInc<10);
      WHILE KeyPressed(OpWin) DO ReadKey(OpWin,Dummy);
      RestoreState(OpWin,B);
END;



PROCEDURE MakeFrame( VAR M:MapRec; VAR S:ScanRec; VAR P:PlotInfo );

VAR TS:STRING;

BEGIN {DefineFrame(0.65,0.70,0.18,0.20,OpWin,P);}
      DefineFrame(FrmHeight,FrmWidth,FrmBotMarg,FrmLeftMarg,OpWin,P);
      WITH S DO BEGIN SetScales(Kmn,Kmx,Tmn,Tmx,P);
		      Kmn:=P.PlotMinX; Tmn:=P.PlotMinY;
		      Kmx:=P.PlotMaxX; Tmx:=P.PlotMaxY;
                END;
      WITH P DO BEGIN S.Ksc:=(PlotMaxX-PlotMinX)/(Frame.Right-Frame.Left);
                      S.Tsc:=(PlotMaxY-PlotMinY)/(Frame.Bottom-Frame.Top);
		END;
      SetMainTitle(M.MTitle,P);
      SetXLegend(M.XTitle,P);
      SetYLegend(M.YTitle,P);
      DrawFrame(P);
      DisableClipping(OpWin);
END;








PROCEDURE GetTitles( VAR M:MapRec; VAR Cl:INTEGER );

VAR B:WinSetRec;  

BEGIN SaveState(OpWin,B);
      WITH OpWin
      DO BEGIN IF NullStart
                   THEN BEGIN IntegerToString(M.XVarNum,M.XTitle);
                              M.XTitle:='Coefficient '+M.XTitle;
                              IntegerToString(M.YVarNum,M.YTitle);
                              M.YTitle:='Coefficient '+M.YTitle;
                              M.MTitle:='Lock Numbers';
                              M.Caption:='';
                        END;
                NullStart:=FALSE;   CenterMessages:=FALSE;  
                EraseOnExit:=FALSE; BoxMessages:=FALSE;
                MsgFillColor:=B.NBgd;
          END;
     Cl:=Cl+2*NrmLineHt;
     DisplayMessage(OpWin,'Caption --->',LMarg,Cl);
     GetString(OpWin,M.MTitle,44,'',LCol,Cl);
     Cl:=Cl+NrmLineHt;
     DisplayMessage(OpWin,'X Legend -->  ',LMarg,Cl);
     GetString(OpWin,M.XTitle,44,'',LCol,Cl);
     Cl:=Cl+NrmLineHt;
     DisplayMessage(OpWin,'Y Legend -->',LMarg,Cl);
     GetString(OpWin,M.YTitle,30,'',LCol,Cl); 
     RestoreState(OpWin,B);
END;





PROCEDURE GetMapSpec( VAR M:MapRec; VAR Cl:INTEGER );

VAR OS:STRING;  B:WinSetRec; 

BEGIN SaveState(OpWin,B);
      WITH OpWin 
      DO BEGIN MsgFillColor:=B.NBgd;
               IF NullStart 
                  THEN  BEGIN M.XVarNum:=1; M.YVarNum:=2; END;
               CenterMessages:=FALSE; NullStart:=FALSE;
               EraseOnExit:=FALSE;    BoxMessages:=FALSE;
         END;
      Cl:=Cl+NrmLineHt;
      OS:='SCAN VARIABLES ------>';
      DisplayMessage(OpWin,OS,LMarg,Cl);
      REPEAT GetInteger(OpWin,M.XVarNum,9,'XVar <---> ',LCol,Cl);
             IF (M.XVarNum<=0) OR (M.XVarNum>NoOfCoeffs) THEN Beep;
      UNTIL (M.XVarNum>0) AND (M.XVarNum<=NoOfCoeffs);
      REPEAT GetInteger(OpWin,M.YVarNum,9,'YVar <---> ',RCol,Cl);
             IF (M.YVarNum<=0) OR (M.YVarNum>NoOfCoeffs) THEN Beep;
      UNTIL (M.YVarNum>0) AND (M.YVarNum<=NoOfCoeffs);
      RestoreState(OpWin,B);
END;









PROCEDURE GetSpareCoeffs( VAR M:MapRec; VAR Ll:INTEGER );

CONST Hs='NON-SCANNED COEFFICIENT VALUES';

VAR B:WinSetRec; Rx,Cn,OCn,Cdx:INTEGER;  Ps:STRING;

BEGIN SaveState(OpWin,B);
      Cdx:=30*NrmChrWd;
      WITH OpWin
      DO BEGIN EraseOnExit:=FALSE;   CenterMessages:=FALSE;
               BoxMessages:=FALSE;   MsgFillColor:=B.NBgd;
         END;
      IF NoOfCoeffs>2
      THEN BEGIN {Ll:=Ll+3*NrmLineHt;}
                 Ll:=Ll+ROUND(1.3*NrmLineHt);  {Sun->PC}
                 OCn:=0; 
                 OpWin.CenterMessages:=TRUE;
                 DisplayMessage(OpWin,Hs,WinCenX,Ll);
                 OpWin.CenterMessages:=FALSE;
                 Ll:=Ll+NrmLineHt;
                 FOR Cn:=1 TO NoOfCoeffs
                 DO IF (Cn<>M.XVarNum) AND (Cn<>M.YVarNum)
                 THEN BEGIN OCn:=OCn+1;
                            IntegerToString(Cn,Ps);
                            Ps:='C['+Ps+'] = ';
                            IF ((OCn-1) MOD 3) = 0
                               THEN IF OCn<15
                                    THEN Ll:=Ll+NrmLineHt;
                            Rx:=LMarg+ ( (OCn-1) MOD 3 )*Cdx;
                            GetReal(OpWin,M.Coeffs[Cn],6,Ps,Rx,Ll);
                      END;
           END;
      RestoreState(OpWin,B);
END;

































{****************************************************************************}
{*                                                                          *}
{*                                MAIN PROGRAM                              *}
{*                                                                          *}
{****************************************************************************}

BEGIN InitLocker;                     
      REPEAT WriteLogo(LastLine);
             GetMapSpec( Map, LastLine);
	     GetScanSpec(Scan,LastLine );
             GetTitles(Map, LastLine );
             GetSpareCoeffs( Map, LastLine);
             Clear(OpWin);
             MakeFrame(Map,Scan,P);
	     DisplayLockKey;
             Ho:=P.Frame.Left;       Vo:=P.Frame.Bottom;      Vd:=0;
             OS:='   ';  NoFind:=FALSE;
             DisplayMessage(OpWin,'Hit any key to interrupt',Qx,Qy);
             REPEAT Vd:=Vd+Scan.PixInc;  Va:=Vo-Vd;
   	            WITH Scan,Map DO Coeffs[YVarNum]:=Tmn+Vd*Tsc;
	            Hd:=0;
	            REPEAT Hd:=Hd+Scan.PixInc;  Ha:=Ho+Hd;
		           WITH Scan,Map DO Coeffs[XVarNum]:=Kmn+Hd*Ksc;
		           GetStationaryPhases( StatPhases, Map );
		           IF StatPhases.RptFound
		           THEN
			   BEGIN IF Extinct(StatPhases,Map.Coeffs)
                                 THEN PixelColor:=0
                                 ELSE IF StatPhases.RptLen>=MaxColor-2
                                      THEN PixelColor:=MaxColor-2
			              ELSE PixelColor:=StatPhases.RptLen;
			   END
		           ELSE
			   BEGIN PixelColor:=MaxColor;
			   END;
                           PutBlock(Ha,Va,Scan.PixInc,PixelColor,P.Frame);
                           IF Damaged(OpWin) THEN CopyFromShadow(OpWin); {Sun->PC}
	            UNTIL (Ha>=P.Frame.Right-1) OR KeyPressed(OpWin);
                    IF Damaged(OpWin) THEN CopyFromShadow(OpWin);
             UNTIL (Va<=P.Frame.Top+1) OR KeyPressed(OpWin);
             WHILE KeyPressed(OpWin) DO ReadKey(OpWin,Dummy);
             SetColor(OpWin,Palette[MaxColor]);
             DrawFrame(P); 
             OpWin.NullStart:=TRUE;
             WHILE KeyPressed(OpWin) DO ReadKey(OpWin,Dummy);
             DisplayMessage(OpWin,FinMes,Qx,Qy);
             ReadKey(OpWin,Dummy);
             EraseMessage(OpWin,FinMes,Qx,Qy);
             ReadKey(OpWin,Dummy);
             IF NoFind
	     THEN BEGIN RealToString(Fy,6,Ny);  RealToString(Fx,6,Nx);
                        OS:='Stationary Solution Failure(s)  - ';
		        OS:=OS+' Last one at ('+Nx+Ny+')';
			WriteLn; WriteLn;
                        WriteLn('LOCKER: Warning !!!!');
                        WriteLn(OS); WriteLn; WriteLn;
		 END;
             OpWin.NullStart:=TRUE; 
             GetBoolean(OpWin,again,'More ',Qx,Qy);
	     Clear(OpWin);   OpWin.NullStart:=FALSE;
      UNTIL NOT again;
      CloseWindow(OpWin);
END.




