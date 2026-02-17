
{*****************************************************************************}
{*                                                                           *}
{*                     PROGRAM Contour       Rev 5.06                        *}
{*                                                                           *}
{*                              SUN X11 version                              *}
{*                                                                           *}
{*    Author: WSC Gurney                           Last revision: 16/2/98    *}
{*   (Revised by S. Tobia)                                                   *}
{*                                                                           *}
{*****************************************************************************}
PROGRAM Contour(input, output);




{*****************************************************************************}
{*                                                                           *}
{*                              DEPENDENCIES                                 *}
{*                                                                           *}
{*****************************************************************************}


USES WinProcs,WinTypes,TurboP,MSWinLib,PlotLib,MxFiler,Matrix;




{*****************************************************************************}
{*                                                                           *}
{*                          USER PROBLEM DEFINITION                          *}
{*                                                                           *}
{*****************************************************************************}

{$I Contour.def}

{*****************************************************************************}
{*                                                                           *}
{*                                  PROMPTS                                  *}
{*                                                                           *}
{*****************************************************************************}

CONST PD='INPUT: number of variable to be displayed';
      PS='INPUT: displayed and hidden variable limits';
      PC='INPUT: constant values';
      PG='INPUT: trial start position';
      P1='N)ew seg, A)lter consts, C)hange limits, F)resh start, or Q)uit ';
      P1Chars = ['n','N','a','A','c','C','f','F','q','Q'];
      P2      ='go L)eft, R)ight, U)p, D)own';
      P2Chars = ['l','L','r','R','u','U','d','D'];
      TrM='TRACKING SEGEMENT: Hit any key to interrupt';
      OwM='O)verwrite, A)ppend or R)ename ';
 

      Version ='5.06';






{*****************************************************************************}
{*                                                                           *}
{*                              GLOBAL CONSTANTS                             *}
{*                                                                           *}
{*****************************************************************************}


      VeryTiny    = 1E-20;    Tiny        = 1E-10;
      Huge        = 1E10;     Zero_Offset = 1E-5;    G_Inc       = 1E-3;
      MaxTrials   = 20;       Tolerance   = 1E-10;
      (* XWindows*)
      {ParaWinTop   = 20;    ParaWinLeft      = 20;
      ParaWinWidth = 800;    ParaWinMaxHeight = 600;

      PlotWinTop   = 250;    PlotWinLeft      = 325;
      PlotWinWidth = 800;    PlotWinHeight    = 600;}

      (*SVGA*)
      {ParaWinTop   = 10;    ParaWinLeft      = 10;
      ParaWinWidth = 785;    ParaWinMaxHeight = 600;

      PlotWinTop   = 30;     PlotWinLeft      = 80;
      PlotWinWidth = 755;    PlotWinHeight    = 488;}

      (*VGA *)
      ParaWinTop   = 0;      ParaWinLeft      = 0;
      ParaWinWidth = 628;    ParaWinMaxHeight = 480;
      
      PlotWinTop   = 24;     PlotWinLeft      = 72;
      PlotWinWidth = 604;    PlotWinHeight    = 380;
      BannerFontName = 'Bannerfontname';

      LineHt_Ch = 1.2;
      (*XWindows*) 
     (* LCol_Ch=27;     CCol_Ch=47;      RCol_Ch=67;*)

      (*SVGA*)
      (*LCol_Ch=27;     CCol_Ch=42;      RCol_Ch=57;*)    (*XWindow-->MSWindow*)
      
      (*VGA as Suns*)
      LCol_Ch=27;      CCol_Ch=47;      RCol_Ch=67;

      LMarg=20;       TopLine_Ch=6;   

       (* XWindows 
      FrmHeight      = 0.7;           FrmWidth    = 0.8;
      FrmBotMarg     = 0.12;           FrmLeftMarg = 0.15;*)

      FrmHeight      = 0.60;           FrmWidth    = FrmHeight*1.14;
      FrmBotMarg     = 0.19;           FrmLeftMarg = 0.15;


      StartUpMode=TRUE;                UpdateMode=FALSE;

   

{*****************************************************************************}
{*                                                                           *}
{*                              TYPE DEFINITIONS                             *}
{*                                                                           *}
{*****************************************************************************}



TYPE ScreenDir  = (across,up);
     Buffer     = ARRAY[1..32000] OF INTEGER;
     OpResult   = (FP_FND,FP_NC,FP_OR,SP_FND,SP_NC,SEG_AB,SEG_FIN,
                        TRACK_OK,TRACK_LOST);
     CoMatrix   = ARRAY[FuncVarNum] OF FuncVec;
     LU_Info    = RECORD Singular  :BOOLEAN;
                         Indx      :ARRAY[FuncVarNum] OF FuncVarNum;
                   END;
     DispVarPair = ARRAY[ScreenDir] OF StVarNum;

    
     WinSetRec   = RECORD Mfill,Mtxt,Mbdr,Dfill,NBgd  :ColorID;
                          CntMs,BxMs,EoE,NulSt        :BOOLEAN;              
                   END;
     SearchInf   = RECORD ParaDir                    : ScreenDir;
                          SearchSign                 : DOUBLE;
                          DispVar                    : DispVarPair;
                          ScanMin,ScanMax,ScanInc    : StateVec;
                          CurConsts                  : ConsVec;
                          LastOpResult               : OpResult;
                          MxFileOpen                 : BOOLEAN;
                          MxFileName                 : String;
                          MxId                       : MxFilid;
                          MxFileRow                  : INTEGER;
                   END;








{*****************************************************************************}
{*                                                                           *}
{*                               GLOBAL VARIABLES                            *}
{*                                                                           *}
{*****************************************************************************}



VAR LastPoint,NextPoint,LastStart          :StateVec;
    P                                      :PlotInfo;
    S                                      :SearchInf;
    Con                                    :CHAR;
    Done,OK                                :BOOLEAN;
    Os,space,LineBlank                     :STRING;
    ParaWin,PlotWin                        :WinRec;
    BannerFont                             :FontID;
    NrmChrHt,NrmChrWd,NrmLineHt            :INTEGER;
    WinCenX,PromptY,BnrChrHt,CV_Y,DS_Y     :INTEGER;
    LColX,CColX,RColX,SL_Y,GS_Y            :INTEGER;
    PlotWinCenX,StateDisplayY              :INTEGER;
    ParaWinHeight,GetFileRow               :INTEGER;














































{*****************************************************************************}
{*                                                                           *}
{*                           PROCEDURES AND FUNCTIONS                        *}
{*                                                                           *}
{*****************************************************************************}


FUNCTION WinHeight(LineHt:INTEGER):INTEGER;

VAR Wh,DispHt,ScanHt,ConstHt,StateHt:INTEGER;

BEGIN DispHt:=TopLine_Ch+3;
      ScanHt:=1;
      IF StateDim>7 THEN ScanHt:=ScanHt+7 ELSE ScanHt:=ScanHt+StateDim;
      ConstHt:=1+( NoOfCons DIV 3);
      IF ConstHt>6 THEN ConstHt:=8 ELSE ConstHt:=ConstHt+2;
      StateHt:=1+(StateDim DIV 3);
      IF StateHt>6 THEN StateHt:=8 ELSE StateHt:=StateHt+2;
      Wh:=LineHt*(DispHt+ScanHt+ConstHt+StateHt+3);
      IF Wh>ParaWinMaxHeight THEN WinHeight:=ParaWinMaxHeight
                             ELSE WinHeight:=Wh;
END;



PROCEDURE InitContour( VAR S:SearchInf );

VAR Cn,Sn,Lh,Pch:INTEGER; B:SysRec;  BlackID,WhiteID,GreyID:ColorID;

BEGIN StartDisplay;
      LoadFont(BannerFontName,BannerFont);

      CurWinName:='CONTOUR Rev '+Version+'   (Plot)'; 
      OpenWindow(PlotWin,PlotWinLeft,PlotWinTop,PlotWinWidth,PlotWinHeight);
      CurWinName:='CONTOUR Rev '+Version+'   (Parameters)'; 

      Pch:=TextHeight('ABCDEFGHIJKLMNOPQRTSUVWXYZ',PlotWin);
      Lh:=ROUND(LineHt_Ch*Pch);
      ParaWinHeight:=WinHeight(Lh);
      OpenWindow(ParaWin,ParaWinLeft,ParaWinTop,ParaWinWidth,ParaWinHeight);

      MakeBuddies(ParaWin,PlotWin);

      NrmChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRTSUVWXYZ',ParaWin);
      NrmChrWd:=TextWidth('a',ParaWin);
      NrmLineHt:=ROUND(LineHt_Ch*NrmChrHt); 
      WinCenX:=ParaWin.MaxWidth DIV 2;
      ParaWin.NullStart:=TRUE;       PlotWin.NullStart:=TRUE;
      ParaWin.CenterMessages:=TRUE;  PlotWin.CenterMessages:=TRUE;
      S.MxFileOpen:=FALSE;   S.MxFileName:='';
      S.DispVar[across]:=1;  S.DispVar[up]:=2;
      LColX:=LCol_Ch*NrmChrWd;  
      CColX:=CCol_Ch*NrmChrWd;
      RColX:=RCol_Ch*NrmChrWd;
      PromptY:=2*NrmLineHt;
      PlotWinCenX:=PlotWin.MaxWidth DIV 2;
      StateDisplayY:=2*NrmChrHt;
      space:=' '; LineBlank:='';
      FOR Sn:=1 TO 80 DO LineBlank:=LineBlank+space;
      GetFileRow:=ParaWin.MaxHeight-6*NrmLineHt;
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


FUNCTION UpperCase( C:CHAR ):CHAR;
BEGIN IF C IN ['a'..'z'] THEN UpperCase:=CHR( ORD(C)-32 ) END;


PROCEDURE LowerCase( VAR S:STRING );

VAR i,asc:INTEGER;

BEGIN FOR i:=1 TO Length(S)
      DO BEGIN asc:=Ord(S[i]);
               IF (asc>65) AND (asc<91) THEN S[i]:=CHR(asc+32);
         END;
END;

PROCEDURE DisplayState( M:STRING; S:StateVec );

VAR I:INTEGER;  NS:STRING;  B:WinSetRec;

BEGIN FOR I:=1 TO StateDim
          DO BEGIN RealToString(S[I],4,NS);
                   IF Length(M)<80 THEN M:=M+'  '+NS;
             END;
      WHILE Length(M)<77 DO M:=M+' ';
      WHILE Length(M)>77 DO Delete(M,Length(M),1);
      DisplayMessage(PlotWin,M,PlotWinCenX,StateDisplayY);
      RestoreClipping(PlotWin);
END;


PROCEDURE EraseStateDisplay;
BEGIN EraseMessage(PlotWin,LineBlank,PlotWinCenX,StateDisplayY); END;


FUNCTION ScreenX( DataX:DOUBLE; VAR P:PlotInfo ):INTEGER;
BEGIN WITH P DO ScreenX:=ROUND(OffsetX + ScaleX*(DataX-PlotMinX)); END;


FUNCTION ScreenY( DataY:DOUBLE; VAR P:PlotInfo ):INTEGER;
BEGIN WITH P DO ScreenY:=ROUND(OffsetY + ScaleY*(DataY-PlotMinY)); END;







PROCEDURE WriteLogo( VAR BoxBot:INTEGER );

VAR BoxWd,BoxHt,BoxCentX,BoxCentY,BoxTop,BoxLt,BoxRt:INTEGER;
    MesY,BannerX,BannerY:INTEGER;    WinBuf:WinSetRec;
    NormFont:FontID; NormBgd,NormFgd:ColorID;  Os:STRING;

BEGIN SaveState(ParaWin,WinBuf);
      BoxWd:=ROUND(TextWidth(' Parametric Curve Tracer ', ParaWin ) );
      WITH ParaWin 
      DO BEGIN CenterMessages:=TRUE;           BoxMessages:=FALSE; 
               SaveCurFont(ParaWin,NormFont);  SetFont(ParaWin,BannerFont);
               NormFgd:=Fgd;                   NormBgd:=Bgd;
         END;
      IF BnrChrHt=0
        THEN BnrChrHt:=TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ',ParaWin);
      (*BoxWd:=ROUND(2.0*TextWidth('CONTOUR', ParaWin ) );*)  (*String formally Solver*)
      BoxHt:=ROUND( 4.0*BnrChrHt );
      BoxCentX:=ParaWin.MaxWidth DIV 2;
      BoxCentY:=ROUND( 0.8*BoxHt );
      BoxTop:=BoxCentY-(BoxHt DIV 2);
      BoxBot:=BoxTop+BoxHt;
      BoxLt:=BoxCentX-(BoxWd DIV 2 );
      BoxRt:=BoxLt+BoxWd;
      BannerX:=BoxCentX;
      BannerY:=BoxTop+ROUND(1.0*BnrChrHt);

      SetColor(ParaWin,ParaWin.MsgFillColor);
      FillRectangle(ParaWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(ParaWin,ParaWin.MsgBdrColor);
      DrawRectangle(ParaWin,BoxLt,BoxTop,BoxRt,BoxBot);
      SetColor(ParaWin,NormFgd);
      DisplayMessage(ParaWin,'CONTOUR',BannerX,BannerY);
      SetFont(ParaWin,NormFont);
      MesY:=BannerY+ROUND(1.0*BnrChrHt);
      DisplayMessage(ParaWin,'Rev '+Version,BannerX,MesY);
      MesY:=BoxBot-ROUND(1.5*NrmChrHt);
      DisplayMessage(ParaWin,'Parametric Curve Tracer',BannerX,MesY);
      RestoreState(ParaWin,WinBuf);
      BoxBot:=BoxBot+3*NrmLineHt;
END;





PROCEDURE CheckOverWrite( VAR C:CHAR; N,Pad:STRING; El:INTEGER );

VAR B:WinSetRec;

BEGIN SaveState(ParaWin,B); Beep;
      ParaWin.EraseOnExit:=TRUE;
      ParaWin.GoodChar:=['O','o','A','a','R','r'];
      DisplayMessage(ParaWin,N+' exists !',LMarg,El);
      GetChar(ParaWin,C,OwM,LMarg,El+NrmLineHt);
      EraseMessage(ParaWin,Pad,LMarg,El);
      RestoreState(ParaWin,B);
END;










PROCEDURE MakeNewFile( N:STRING; VAR S:SearchInf; ErLn:INTEGER);

VAR fem:STRING;

BEGIN NewMX(S.MxId,N,StateDim);
      fem:='Can"t open '+N;
      IF MxResult=0
      THEN BEGIN S.MxFileName:=N; S.MxFileOpen:=TRUE; S.MxFileRow:=1;
           END
      ELSE BEGIN S.MxFileOpen:=FALSE;  S.MxFileRow:=0; Beep; 
                 DisplayMessage(ParaWin,fem,LMarg,ErLn);
           END;
END;






PROCEDURE AppendToFile( N:STRING; VAR S:SearchInf; El:INTEGER );

VAR fem:STRING; rws,cls:LONGINT;

BEGIN OpenMX(S.MxId,N,rws,cls);
      IF MxResult<>0
      THEN BEGIN S.MxFileOpen:=FALSE; S.MxFileRow:=0; 
                 fem:='Can"t open '+N;  Beep;
                 DisplayMessage(ParaWin,fem,LMarg,El);
           END
      ELSE IF cls=StateDim
           THEN BEGIN S.MxFileOpen:=TRUE; S.MxFileRow:=rws+1;
                      S.MxFileName:=N;
                END
           ELSE BEGIN CloseMX(S.MxId); Beep;
                      fem:='Can"t append to '+N+' - wrong width';
                      DisplayMessage(ParaWin,fem,LMarg,El);
                      S.MxFileOpen:=FALSE;  S.MxFileRow:=0;
                END;                    
END;



PROCEDURE PlotSeg( L,N:StateVec; VAR S:SearchInf; VAR P:PlotInfo);

VAR Xv,Yv:StVarNum;  Lx,Ly,Nx,Ny:INTEGER;

BEGIN Xv:=S.DispVar[ across ];
      Yv:=S.DispVar[ up ];
      Lx:=ScreenX( L[Xv], P );  Ly:=ScreenY( L[Yv], P );
      Nx:=ScreenX( N[Xv], P );  Ny:=ScreenY( N[Yv], P );
      Line(PlotWin,Lx,Ly,Nx,Ny);
      DisplayState('Root -->',N)
END;











PROCEDURE GetOutputFile( VAR S:SearchInf; ScrRow:INTEGER );

VAR B:WinSetRec; FileName:STRING; MkNew,Nowhere:BOOLEAN; CC:CHAR;
    Pad:STRING;  ErrorLine:INTEGER;

BEGIN SaveState(ParaWin,B); 
      FileName:=S.MxFileName;
      WITH ParaWin
      DO BEGIN MsgFillColor:=B.NBgd; 
               NullStart:=FALSE;         CenterMessages:=FALSE;
               EraseOnExit:=FALSE;       BoxMessages:=FALSE;
         END;
      Pad:=''; WHILE Length(Pad)<60 DO Pad:=Pad+space;
      ErrorLine:=ScrRow+2*NrmLineHt;
      {**IF FileName='' THEN FileName:=OutPath;**}
      {Default output path is same as problem path - HD (14/6/96)}
      REPEAT GetString(ParaWin,FileName,45,'Output ---> ',LMarg,ScrRow);
             EraseMessage(ParaWin,Pad,LMarg,ErrorLine);
             LowerCase(FileName); 
             Trim(FileName);
             Nowhere:= ((Length(FileName)=0) OR (FileName=OutPath));
             IF NOT Nowhere
                THEN IF index(FileName,'.mx')=0 THEN FileName:=FileName+'.mx';
             IF (FileName<>S.MxFileName) AND S.MxFileOpen
                THEN BEGIN CloseMX(S.MxId); S.MxFileOpen:=FALSE END;
             IF NOT S.MxFileOpen
             THEN IF nowhere
                  THEN BEGIN S.MxFileName:=''; S.MxFileRow:=0; END
                  ELSE BEGIN IF FileExists(FileName)
                             THEN CheckOverWrite(CC,FileName,Pad,ErrorLine)
                             ELSE CC:='O';
                             CASE CC OF
                               'O','o' : MakeNewFile(FileName,S,ErrorLine);
                               'A','a' : AppendToFile(FileName,S,ErrorLine);
                               'R','r' : ;
                             END;
                       END;
      UNTIL S.MxFileOpen OR Nowhere;
      RestoreState(ParaWin,B);
END;





PROCEDURE TitlePage( VAR S:SearchInf );

VAR dummy:INTEGER;

BEGIN WriteLogo(dummy);
      GetOutputFile(S,GetFileRow);
      Clear(ParaWin);
END;



PROCEDURE GetDisplaySpec( VAR S:SearchInf; VAR CurY:INTEGER);

VAR B:WinSetRec; CurX,Xv,Yv:INTEGER;

BEGIN SaveState(ParaWin,B); Xv:=S.DispVar[across]; Yv:=S.DispVar[up];
       WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                       END;
      DisplayMessage(ParaWin,PD,WinCenX,PromptY);
      WITH ParaWin DO BEGIN NullStart:=FALSE; MsgFillColor:=B.NBgd;
                            BoxMessages:=FALSE; CenterMessages:=TRUE;
                            EraseOnExit:=FALSE;
                      END;
      DisplayMessage(ParaWin,'CALCULATION PARAMETERS',WinCenX,CurY);
      CurX:=LMarg;   CurY:=CurY+3*NrmLineHt;  
      ParaWin.CenterMessages:=FALSE;
      DisplayMessage(ParaWin,'DISPLAY  ---------->',CurX,CurY);
      CurX:=LColX;
      REPEAT GetInteger(ParaWin,Xv,3,'Xvar = ',CurX,CurY);
             IF (Xv<1) OR (Xv>StateDim) THEN Beep;
      UNTIL (Xv>0) AND (Xv<=StateDim);
      CurX:=CColX;
      REPEAT GetInteger(ParaWin,Yv,3,'Yvar = ',CurX,CurY);
             IF (Yv<1) OR (Yv>StateDim) OR (Yv=Xv) THEN Beep;
      UNTIL (Yv>0) AND (Yv<=StateDim) AND (Yv<>Xv);
      S.DispVar[across]:=Xv;  S.DispVar[up]:=Yv;
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                      END;
      EraseMessage(ParaWin,LineBlank,WinCenX,PromptY);
      RestoreState(ParaWin,B);
END;



FUNCTION OutOfBox( VAR P:StateVec;  VAR S:SearchInf ):BOOLEAN;

VAR Xv:StVarNum;   Ob:BOOLEAN;

BEGIN Ob:=FALSE;
      FOR Xv:=1 TO StateDim
          DO Ob:= Ob OR (P[Xv]>S.ScanMax[Xv]) OR (P[Xv]<S.ScanMin[Xv]);
      OutOfBox:=Ob;
END;



PROCEDURE TerminateFileSeg( VAR S:SearchInf );

VAR Col:INTEGER;

BEGIN IF S.MxFileOpen
      THEN BEGIN FOR Col:=1 TO StateDim
                 DO WriteElement(S.MxId,S.MxFileRow,Col,NoEntry);
                 S.MxFileRow:=S.MxFileRow+1;
           END;
END;











PROCEDURE GetScanLimits( VAR S:SearchInf; VAR CurY:INTEGER; BlankMode:BOOLEAN);

VAR B:WinSetRec; V_No,VX:INTEGER; Sr,ScanSpan:DOUBLE;  
    PStr:STRING; NotDispVar:BOOLEAN;

BEGIN SaveState(ParaWin,B);
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                       END;
      DisplayMessage(ParaWin,PS,WinCenX,PromptY);
      WITH ParaWin DO BEGIN MsgFillColor:=B.NBgd;  BoxMessages:=FALSE; 
                            CenterMessages:=FALSE; EraseOnExit:=FALSE;
                      END;
      CurY:=CurY+NrmLineHt; 
      FOR  V_No:=1 TO StateDim
      DO WITH S
         DO BEGIN ParaWin.NullStart:=B.NulSt;
                  IF V_No<7 THEN CurY:=CurY+NrmLineHt
                            ELSE EraseMessage(ParaWin,LineBlank,LMarg,CurY);
                  REPEAT NotDispVar:= (V_No<>DispVar[across]) 
                                       AND (V_No<>DispVar[up]);
                         IF NotDispVar THEN Sr:=0.03 ELSE Sr:=0.01;
                         IntegerToString(V_No,PStr);
                         IF V_No=1 THEN PStr:='SCAN     Var '+PStr
                                   ELSE PStr:='         Var '+PStr;
                         IF V_No<10 THEN PStr:=PStr+' ---->' 
                                    ELSE PStr:=PStr+' --->';
                         DisplayMessage(ParaWin,PStr,LMarg,CurY);
                         IF (BlankMode) OR (NotDispVar) 
                         THEN 
                         BEGIN GetReal(ParaWin,ScanMin[V_No],6,'Min  = ',LColX,CurY);
                               GetReal(ParaWin,ScanMax[V_No],6,'Max  = ',CColX,CurY);
                         END;
                         ScanSpan:=ScanMax[V_No]-ScanMin[V_No];
                         IF B.NulSt THEN ScanInc[V_No]:=Sr*ScanSpan;
                         ParaWin.NullStart:=FALSE;
                         GetReal(ParaWin,ScanInc[V_No],6,'Inc  = ',RColX,CurY);
                         IF ScanInc[V_No]<=0 THEN Beep;
                  UNTIL ScanInc[V_No]>0;
            END;
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                      END;
      EraseMessage(ParaWin,LineBlank,WinCenX,PromptY);
      RestoreState(ParaWin,B);
END;




PROCEDURE PlonkPoint( VAR X:StateVec; VAR S:SearchInf; VAR P:PlotInfo );

VAR  RealX,RealY:DOUBLE;  ScrX,ScrY:INTEGER;

BEGIN RealX:=X[ S.DispVar[across]];
      RealY:=X[ S.DispVar[up]];
      ScrX:=ScreenX( RealX, P);
      ScrY:=ScreenY( RealY, P);
      Point(PlotWin,ScrX,ScrY);
END;










PROCEDURE GetConstVals( VAR S:SearchInf; VAR CurY:INTEGER );

VAR B:WinSetRec;  PStr:STRING;   Cn,CurX:INTEGER;

BEGIN SaveState(ParaWin,B);
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                       END;
      DisplayMessage(ParaWin,PC,WinCenX,PromptY);
      WITH ParaWin DO BEGIN MsgFillColor:=B.NBgd;  BoxMessages:=FALSE; 
                            CenterMessages:=FALSE; EraseOnExit:=FALSE;
                      END;
      CurY:=CurY+2*NrmLineHt; CurX:=LMarg;
      DisplayMessage(ParaWin,'CONSTANTS --------->',CurX,CurY);
      FOR Cn:=1 TO NoOfCons
      DO BEGIN IF (Cn>1) AND (((Cn-1) MOD 3)=0)
               THEN IF (Cn<18) THEN CurY:=CurY+NrmLineHt
                               ELSE EraseMessage(ParaWin,LineBlank,LMarg,CurY);
               IntegerToString(Cn,PStr);
               PStr:='C['+PStr;
               IF Cn>9 THEN PStr:=PStr+']= '  ELSE PStr:=PStr+'] = ';
               IF (Cn MOD 3) = 1 THEN CurX:=LColX
                                 ELSE IF (Cn MOD 3) = 2 THEN CurX:=CColX
                                                        ELSE CurX:=RColX;
               GetReal(ParaWin,S.CurConsts[Cn],6,PStr,CurX,CurY);
         END;
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                      END;
      EraseMessage(ParaWin,LineBlank,WinCenX,PromptY);
      RestoreState(ParaWin,B);
END;



PROCEDURE GetParameters( VAR S:SearchInf; VAR DL,LL,CL,GL:INTEGER );

VAR CurLine:INTEGER;

BEGIN DL:=TopLine_Ch*NrmLineHt;
      CurLine:=DL;
      GetDisplaySpec(S,CurLine);
      LL:=CurLine;
      GetScanLimits(S,CurLine,StartUpMode);
      CL:=CurLine;
      GetConstVals(S,CurLine);
      GL:=CurLine;
END;    



PROCEDURE FileOutPut( VAR S:SearchInf; VAR L:StateVec );

VAR Col:StVarNum;

BEGIN IF S.MxFileOpen
      THEN BEGIN FOR Col:=1 TO StateDim
                 DO WriteElement( S.MxId, S.MxFileRow, Col, L[Col] );
                 S.MxFileRow:=S.MxFileRow+1;
           END;
END;







PROCEDURE GetGuess( VAR L:StateVec; VAR S:SearchInf; CurY:INTEGER );

VAR B:WinSetRec;  PStr:STRING;   Sn,CurX:INTEGER;   

BEGIN SaveState(ParaWin,B);    
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                       END;
      DisplayMessage(ParaWin,PG,WinCenX,PromptY);
      WITH ParaWin DO BEGIN MsgFillColor:=B.NBgd;  BoxMessages:=FALSE;
                            CenterMessages:=FALSE; EraseOnExit:=FALSE;
                      END;
      CurY:=CurY+2*NrmLineHt; CurX:=LMarg;
      DisplayMessage(ParaWin,'TRIAL START ------->',CurX,CurY);
      FOR Sn:=1 TO StateDim
      DO BEGIN IF (Sn>1) AND (((Sn-1) MOD 3)=0)
               THEN IF (Sn<18) THEN CurY:=CurY+NrmLineHt
                               ELSE EraseMessage(ParaWin,LineBlank,LMarg,CurY);
               IntegerToString(Sn,PStr);
               PStr:='S['+PStr;
               IF Sn>9 THEN PStr:=PStr+']= '  ELSE PStr:=PStr+'] = ';
               IF (Sn MOD 3) = 1 THEN CurX:=LColX
                                 ELSE IF (Sn MOD 3) = 2 THEN CurX:=CColX
                                                        ELSE CurX:=RColX;
               GetReal(ParaWin,L[Sn],6,PStr,CurX,CurY);
         END;
      WITH ParaWin DO BEGIN BoxMessages:=TRUE; CenterMessages:=TRUE;
                      END;
      EraseMessage(ParaWin,LineBlank,WinCenX,PromptY);
      RestoreState(ParaWin,B);
END;






{*****************************************************************************}
{*                                                                           *}
{*                          PROCEDURE GetScales                              *}
{*                                                                           *}
{*  A service routine for LU_DeComp. Scans matrix A row-wise, returning the  *}
{*  inverse of ABS( max element ) of each row in Scale. If the process       *}
{*  succeeds then S.Singular is returned FALSE  but if one or more rows      *}
{*  contain all zeros then S.Singular is returned TRUE                       *}
{*                                                                           *}
{*****************************************************************************}


PROCEDURE GetScales( VAR A:CoMatrix; VAR Scale:FuncVec; VAR S:LU_Info );

VAR I,J:INTEGER;    RowMax:DOUBLE;

BEGIN S.Singular:=FALSE;
      FOR I:=1 TO FuncDim
      DO BEGIN RowMax:=0.0;
               FOR J:=1 TO FuncDim
                 DO IF (ABS(A[I,J])>RowMax) THEN RowMax:=ABS(A[I,J]);
               S.Singular:=S.Singular OR (RowMax=0.0);
               IF NOT S.Singular THEN Scale[I]:=1.0/RowMax;
         END;
END;





{*****************************************************************************}
{*                                                                           *}
{*                          PROCEDURE LU_DeComp                              *}
{*                                                                           *}
{*  A Pastran routine translated from LUDCMP (Numerical Receipes p 35).      *}
{*  Given a NewtDim*NewtDim square matrix it performs an in-place            *}
{*  decomposition into lower and upper triangles of a row-wise permutation   *}
{*  of itself. Information about the success of the procedure is returned in *}
{*  the record S. If all is well then S.Singular is false and S.Indx         *}
{*  contains the row permutation effected by partial pivoting. If the        *}
{*  has failed because A is singular then S.Singular is set true.            *}
{*                                                                           *}
{*****************************************************************************}


PROCEDURE LU_DeComp( VAR A:CoMatrix; VAR S:LU_Info );

VAR I,Imax,J,K:INTEGER;    AAMax,Sum,Dum:DOUBLE;    VV:FuncVec;

BEGIN GetScales( A, VV, S );
      IF NOT S.Singular
      THEN FOR J:=1 TO FuncDim
           DO BEGIN IF J>1
                    THEN FOR I:=1 TO J-1
                         DO BEGIN Sum:=A[I,J];
                                  IF I>1
                                  THEN BEGIN FOR K:=1 TO I-1
                                                 DO Sum:=Sum-A[I,K]*A[K,J];
                                             A[I,J]:=Sum;
                                       END;
                            END;
                    AAMax:=0.0;
                    FOR I:=J TO FuncDim
                    DO BEGIN Sum:=A[I,J];
                             IF (J>1)
                             THEN BEGIN FOR K:=1 TO J-1
                                            DO Sum:=Sum-A[I,K]*A[K,J];
                                        A[I,J]:=Sum;
                                  END;
                             Dum:=VV[I]*ABS(Sum);
                             IF Dum>=AAMax THEN BEGIN Imax:=I; AAMax:=Dum;
                                                END;
                       END;
                    IF J<>Imax
                    THEN BEGIN FOR K:=1 TO FuncDim
                               DO BEGIN Dum:=A[Imax,K]; A[Imax,K]:=A[J,K];
                                        A[J,K]:=Dum;
                                  END;
                               VV[Imax]:=VV[J];
                         END;
                     S.Indx[J]:=Imax;
                     IF J<>FuncDim
                     THEN BEGIN IF A[J,J]=0.0 THEN A[J,J]:=Tiny;
                                Dum:=1.0/A[J,J];
                                FOR I:=J+1 TO FuncDim
                                    DO A[I,J]:=A[I,J]*Dum;
                          END;
              END;
      IF NOT S.Singular
         THEN IF (A[FuncDim,FuncDim]=0.0) THEN A[FuncDim,FuncDim]:=VeryTiny;
END;





{****************************************************************************}
{*                                                                          *}
{*                          PROCEDURE LU_BackSub                            *}
{*                                                                          *}
{*  Another Pastran routine translated from LUBKSB (Numerical Receipes p36) *}
{*  Solves the set of linear equations A.X = B, provided that A has         *}
{*  previously been LU decomposed by LU_DeComp, which also sets S.Indx      *}
{*  appropriately. In true Fortran style the answer is returned in B !      *}
{*                                                                          *}
{****************************************************************************}


PROCEDURE LU_BackSub( VAR A:CoMatrix; VAR S:LU_Info; VAR B:FuncVec );

VAR   I,J,Ii,Ll:INTEGER;      Sum:DOUBLE;

BEGIN  IF S.Singular
       THEN BEGIN WriteLn;
                  WriteLn('LU_BackSub called with invalid matrix');
                  halt;
            END
       ELSE BEGIN Ii:=0;
                  FOR I:=1 TO FuncDim
                  DO BEGIN Ll:=S.Indx[I];
                           Sum:=B[Ll];
                           B[Ll]:=B[I];
                           IF Ii<>0
                              THEN FOR J:=Ii TO I-1 DO Sum:=Sum-A[I,J]*B[J]
                              ELSE IF Sum<>0.0 THEN Ii:=I;
                           B[I]:=Sum;
                     END;
                  FOR I:=FuncDim DOWNTO 1
                  DO BEGIN Sum:=B[I];
                           IF I<FuncDim
                             THEN FOR J:=I+1 TO FuncDim DO Sum:=Sum-A[I,J]*B[J];
                           B[I]:=Sum/A[I,I];
                     END;
             END;
END;



{****************************************************************************}
{*                                                                          *}
{*                           PROCEDURE LinSolve                             *}
{*                                                                          *}
{*     A nice Pascal style routine to solve the linear equation A.X = B.    *}
{*     If the procedure succeeds then S.Singular is set to FALSE, if it     *}
{*     fails because A is singular then S.Singular is TRUE.                 *}
{*     WARNING - don't change first arguement to call by reference since    *}
{*     LU_DeComp overwrites local copy of A.                                *}
{*                                                                          *}
{****************************************************************************}


PROCEDURE LinSolve( A:CoMatrix;  B:FuncVec;  VAR X:FuncVec;  VAR S:LU_Info );

BEGIN  X:=B;
       LU_DeComp( A, S );
       IF NOT S.Singular THEN LU_BackSub( A, S, X );
END;





PROCEDURE CurveNewt( Skip:StVarNum; VAR Guess:StateVec;  VAR Cv:ConsVec;
                                                          VAR Found:BOOLEAN );

VAR  Guard,I,J,Z:INTEGER;      Flow,Fhigh,Rhs,Xinc:FuncVec;   Xhigh:StateVec;
     BlowUp     :BOOLEAN;      Err,Dx             :DOUBLE;
     CfMx       :CoMatrix;     S                  :LU_Info;

BEGIN Guard:=0; BlowUp:=FALSE; Found:=FALSE;
      WHILE StateOK(Guess,Cv) AND (Guard<MaxTrials) AND NOT (BlowUp OR Found)
      DO BEGIN GetFunction( Flow, Guess, Cv );
               Err:=0.0;
               FOR I:=1 TO FuncDim DO Err:=Err+ABS(Flow[I]);
               Found:=(Err<=Tolerance);
               IF NOT Found
               THEN BEGIN FOR I:=1 TO FuncDim
                          DO BEGIN IF I<Skip THEN Z:=I ELSE Z:=I+1;
                                   Rhs[I]:=-Flow[I];
                                   Xhigh:=Guess;
                                   IF Guess[Z]<Tiny THEN Dx:=Tiny
                                                    ELSE Dx:=Guess[Z]*G_Inc;
                                   Xhigh[Z]:=Xhigh[Z]+Dx;
                                   GetFunction( Fhigh, Xhigh, Cv );
                                   FOR J:=1 TO FuncDim
                                   DO CfMx[J,I]:=(Fhigh[J]-Flow[J])/Dx;
                             END;
                          LinSolve( CfMx, Rhs, Xinc, S );
                          IF S.Singular
                          THEN FOR I:=1 TO FuncDim
                               DO BEGIN IF I<Skip THEN Z:=I ELSE Z:=I+1;
                                        Guess[Z]:=Guess[Z]+Zero_Offset;
                                  END
                          ELSE FOR I:=1 TO FuncDim
                               DO BEGIN IF I<Skip THEN Z:=I ELSE Z:=I+1;
                                        Guess[Z]:=Guess[Z]+Xinc[I];
                                        BlowUp:=BlowUp OR (ABS(Guess[Z])>Huge);
                                  END;
                    END;
               Guard:=Guard+1;
         END;
END;



PROCEDURE UpdateConstants( VAR S:SearchInf );

VAR CurY:INTEGER;

BEGIN RaiseWindow(ParaWin); CurY:=CV_Y;
      GetConstVals(S,CurY);
END;


PROCEDURE UpdateLimits( VAR S:SearchInf);

VAR CurY:INTEGER;

BEGIN RaiseWindow(ParaWin);  CurY:=SL_Y;
      GetScanLimits(S,CurY,UpdateMode);
END;







{****************************************************************************}
{*                                                                          *}
{*                        PROCEDURE TrackCurve                              *}
{*                                                                          *}
{*  On entry LastPoint and NextPt MUST both lie on the curve to be followed *}
{*  Checks that current param variable is optimum choice and if not swaps   *}
{*  to alternate. Increments parametric variable by P.DefInc[ParaVar] and   *}
{*  guesses likely value of rest of state using derivative w.r.t. ParaVar.  *}
{*  CurveNewts to bring guess down onto real solution. If newt succeeds     *}
{*  P.LastOpOK returns TRUE, LastPt<--NextPt,  NextPt<--New Value. If not   *}
{*  then routine tries up to three more times with smaller increments.      *}
{*  If all fails it admits defeat and returns P.LastOpOK FALSE              *}
{****************************************************************************}


PROCEDURE TrackCurve( VAR LastPt,NextPt:StateVec; VAR P:SearchInf );

VAR  ParaVar,AltVar,I:StVarNum;            AltDir,TDir :ScreenDir;
     RelDelP,RelDelA,Grad,DeltaPVar,DeltaAVar,CurInc,T :DOUBLE;
     Guess :StateVec;                           Guard  :INTEGER;
     LastOpOK:BOOLEAN;

BEGIN WITH P DO
      BEGIN AltDir  := ScreenDir( (Ord(ParaDir)+1) MOD 2 );
            ParaVar := DispVar[ParaDir];
            AltVar  := DispVar[AltDir];
            DeltaPVar := NextPt[ParaVar] - LastPt[ParaVar];
            RelDelP   := DeltaPVar/(ScanMax[ParaVar] - ScanMin[ParaVar]);
            DeltaAVar := NextPt[AltVar] - LastPt[AltVar];
            RelDelA   := DeltaAVar/(ScanMax[AltVar] - ScanMin[AltVar]);
            IF ABS(RelDelP)<ABS(RelDelA)
            THEN BEGIN TDir:=ParaDir; ParaDir:=AltDir; AltDir:=TDir;
                       I:=ParaVar; ParaVar:=AltVar; AltVar:=I;
                       T:=DeltaPVar; DeltaPVar:=DeltaAVar; DeltaAVar:=T;
                       SearchSign:=DeltaPVar/ABS(DeltaPVar);
                 END;
            CurInc:=SearchSign*ScanInc[ParaVar];
            Guard:=0;
            REPEAT FOR I:=1 TO StateDim DO
                   BEGIN IF I=ParaVar
                         THEN Guess[I]:=NextPt[I]+CurInc
                         ELSE BEGIN Grad:=(NextPt[I]-LastPt[I])/DeltaPVar;  (*RTE*)
                                    Guess[I]:=NextPt[I]+Grad*CurInc;
                              END;
                    END;
                    CurveNewt(ParaVar,Guess,CurConsts,LastOpOK);
                    IF LastOpOK
                       THEN BEGIN LastPt:=NextPt; NextPt:=Guess; END
                       ELSE BEGIN CurInc:=0.1*CurInc; Guard:=Guard+1 END;
            UNTIL LastOpOK OR (Guard>2);
            IF LastOpOK THEN S.LastOpResult:=TRACK_OK 
                        ELSE S.LastOpResult:=TRACK_LOST;
         END;
END;












{*****************************************************************************}
{*                       PROCEDURE FindFirstPoint                            *}
{*****************************************************************************}
{*   Asks user to guess trial first position. Tries to converge in both x    *}
{*   directions. If it succeeds and the root found is in the current hyper-  *}
{*   cube S.LastOpResult is returned set to FP_FND. If root is found but is  *}
{*   outside hypercube returns FP_OR, while failure to converge gives FP_NC  *}
{*****************************************************************************}


PROCEDURE FindFirstPoint( VAR L:StateVec; VAR S:SearchInf; VAR P:PlotInfo );

VAR RootFound:BOOLEAN;        B:WinSetRec;       CC:CHAR;
    Pv,Av:StVarNum;           Ad:ScreenDir;      Os:STRING;

BEGIN SaveState(ParaWin,B); 
      WITH ParaWin DO BEGIN EraseOnExit:=TRUE; CenterMessages:=TRUE END;
      GetGuess(LastStart,S,GS_Y);   
      L:=LastStart;
      Pv:=S.DispVar[S.ParaDir];
      CurveNewt( Pv, L, S.CurConsts, RootFound );
      IF RootFound
      THEN BEGIN DisplayState('Root -->',L);
                 IF OutOfBox(L,S) 
                    THEN S.LastOpResult:=FP_OR
                    ELSE BEGIN S.LastOpResult:=FP_FND;
                                     PlonkPoint(L,S,P);
                         END;
           END
      ELSE BEGIN L:=LastStart;
                 Ad:=ScreenDir( (ORD(S.ParaDir)+1) MOD 2  );
                 Av:=S.DispVar[Ad];
                 CurveNewt(Av,L,S.CurConsts,RootFound);
                 IF RootFound 
                    THEN BEGIN S.ParaDir:=Ad; 
                               IF OutOfBox(L,S)
                                  THEN S.LastOpResult:=FP_OR
                                  ELSE S.LastOpResult:=FP_FND 
                         END
                    ELSE S.LastOpResult:=FP_NC;
           END;
      RestoreState(ParaWin,B);
END;























{****************************************************************************}
{*                      PROCEDURE FindSecondPoint                           *}
{****************************************************************************}
{*                                                                          *}
{*    Assumes L lies on curve at entry. Asks user to select direction of    *}
{*    movement or abandon segment. If attempt to track fails, user can      *}
{*    try a different direction or abandon the attempt. At exit L,N both    *}
{*    lie on curve if the track has worked, in which case S.LastOpResult    *}
{*    is SP_FND. If seg is abandoned then SEG_AB is returned.               *}
{*                                                                          *}
{****************************************************************************}


PROCEDURE FindSecondPoint( VAR L,N:StateVec; VAR S:SearchInf; VAR P:PlotInfo);

VAR Pv,Xv,Yv:StVarNum;  LX,LY,NX,NY:INTEGER;  Os:STRING;    
    CC:CHAR;            B:WinSetRec;          RootFound:BOOLEAN;

BEGIN  SaveState(ParaWin,B);
       WITH ParaWin DO BEGIN EraseOnExit:=TRUE; CenterMessages:=TRUE END;
       Os:='ROOT FOUND: '+P2+', A)bandon seg ';
       WITH ParaWin 
       DO BEGIN GoodChar:=P2Chars+['a','A'];
                NullStart:=TRUE;
          END;
       GetChar(ParaWin,CC,Os,WinCenX,PromptY);
       CC:=UpperCase(CC);
       IF (CC = 'A')
       THEN S.LastOpResult:=SEG_AB
       ELSE REPEAT CASE CC OF
                      'L' : BEGIN S.ParaDir:=across; S.SearchSign:=-1.0 END;
                      'R' : BEGIN S.ParaDir:=across; S.SearchSign:=1.0  END;
                      'U' : BEGIN S.ParaDir:=up;     S.SearchSign:=1.0  END;
                      'D' : BEGIN S.ParaDir:=up;     S.SearchSign:=-1.0 END;
                   END;
                   Pv:=S.DispVar[ S.ParaDir ] ;
                   N:=L;
                   N[Pv]:=N[Pv]+S.SearchSign*S.ScanInc[Pv]*0.1;
                   CurveNewt(Pv,N,S.CurConsts,RootFound);
                   IF RootFound
                   THEN BEGIN S.LastOpResult:=SP_FND;
                              PlotSeg(L,N,S,P);
                              FileOutPut(S,L);
                              FileOutPut(S,N);
                        END
                   ELSE BEGIN EraseStateDisplay;
                              Os:='LOST TRACK: '+P2+', S)top trying ';
                              ParaWin.GoodChar:=P2Chars+['s','S'];
                              ParaWin.NullStart:=TRUE;
                              GetChar(ParaWin,CC,Os,WinCenX,PromptY);
                              CC:=UpperCase(CC);
                              IF CC='S' THEN S.LastOpResult:=SEG_AB
                                        ELSE S.LastOpResult:=SP_NC;
                        END;
            UNTIL RootFound OR (S.LastOpResult=SEG_AB);
            RestoreState(ParaWin,B);;
END;









PROCEDURE MakeFrame( VAR P:PlotInfo; VAR S:SearchInf );

VAR Xmin,Xmax,Ymin,Ymax:DOUBLE;    Xv,Yv:StVarNum;     Xs,Ys:String;

BEGIN Clear(PlotWin);
      Xv:=S.DispVar[across];         Yv:=S.DispVar[up];
      IntegerToString(Xv,Xs);        IntegerToString(Yv,Ys);
      Xmin:=S.ScanMin[Xv];           Ymin:=S.ScanMin[Yv];
      Xmax:=S.ScanMax[Xv];           Ymax:=S.ScanMax[Yv];
      DefineFrame(FrmHeight,FrmWidth,FrmBotMarg,FrmLeftMarg,PlotWin,P);
      SetScales(Xmin,Xmax,Ymin,Ymax,P);
      S.ScanMin[Xv]:=Xmin;           S.ScanMin[Yv]:=Ymin;
      S.ScanMax[Xv]:=Xmax;           S.ScanMax[Yv]:=Ymax;
      SetMainTitle('Contour plot',P);
      SetXLegend('Var '+Xs,P);
      SetYLegend('Var '+Ys,P);
      DrawFrame( P );
      SetForDrawing(P);
END;


FUNCTION MainMenuChoice( R:OpResult ):CHAR;

VAR Os:STRING; B:WinSetRec;

BEGIN SaveState(ParaWin,B);
      CASE R OF
         FP_NC     : Os:='NO CONVERGENCE:  ';
         FP_OR     : Os:='ROOT OUT OF RANGE: ';
         SEG_AB    : Os:='SEG ABANDONED:  ';
         SEG_FIN   : Os:='SEG FINISHED:  '; 
         TRACK_LOST: Os:='LOST TRACK:  ';
         TRACK_OK  : Os:='SEG STOPPED:  '; 
         ELSE        Os:='??????? '; 
      END;
      Os:=Os+P1;
      WITH ParaWin DO BEGIN NullStart:=TRUE;
                            GoodChar:=P1Chars
                      END;
      GetChar(ParaWin,Con,Os,WinCenX,PromptY);
      RestoreState(ParaWin,B);
      MainMenuChoice:=UpperCase(Con);
END;
























{*****************************************************************************}
{*                                                                           *}
{*                               MAIN PROGRAM                                *}
{*                                                                           *}
{*****************************************************************************}

     
BEGIN InitContour(S); Con:='N';
      REPEAT TitlePage(S);
             GetParameters(S,DS_Y,SL_Y,CV_Y,GS_Y);
             MakeFrame( P,S );
             REPEAT IF Con='A' THEN UpdateConstants(S); 
                    IF Con='C' THEN UpdateLimits(S);
                    FindFirstPoint( LastPoint ,S, P );
                    ParaWin.NullStart:=FALSE;
                    IF S.LastOpResult=FP_FND
                    THEN
                    BEGIN FindSecondPoint( LastPoint, NextPoint, S, P );
                          IF S.LastOpResult=SP_FND
                          THEN
                          BEGIN RaiseWindow(PlotWin);
                                DisplayMessage(ParaWin,TrM,WinCenX,PromptY);
                                REPEAT TrackCurve( LastPoint,NextPoint,S );
                                       Done:=OutOfBox(NextPoint,S);
                                       IF S.LastOpResult=TRACK_OK
                                       THEN
                                       BEGIN PlotSeg(LastPoint,NextPoint,S,P);
                                             FileOutPut(S,NextPoint);
                                       END;
                                       IF Damaged(PlotWin)
                                           THEN CopyFromShadow(PlotWin);
                                       IF Damaged(ParaWin) 
                                           THEN CopyFromShadow(ParaWin);
                                       IF Done THEN S.LastOpResult:=SEG_FIN;
                                UNTIL    Done 
                                      OR (S.LastOpResult=TRACK_LOST)
                                      OR KeyPressed(ParaWin);
                                TerminateFileSeg(S);
                           END;
                      END;
                      Con:=MainMenuChoice(S.LastOpResult);
                      RaiseWindow(ParaWin);
            UNTIL  (Con='Q') OR (Con='F');
            Clear(PlotWin); Clear(ParaWin);
            ParaWin.NullStart:=FALSE;
      UNTIL Con='Q'; 
      IF S.MxFileOpen THEN CloseMX(S.MxId);
      CloseWindow(PlotWin); CloseWindow(ParaWin);
END.
