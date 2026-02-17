{***************************************************************************}
{*                                                                         *}
{*                                  WINLIB.P                               *}
{*                                                                         *}
{*    Implementation for Sun Pascal X11 toolkit - compiled to WinLib.o     *}
{*                                                                         *}
{*                                                                         *}
{*  Author W.S.C. Gurney                            Last Update: 22/09/95  *}
{*  Modified: S. Tobia                                                     *}
{*  Updated: G Watt                                                        *}
{***************************************************************************}

#ifndef OSF1
module WinLib;
#else
module WinLib(output);
#endif

#include "TurboP.def"  
#include "WinLib.def"      { Include WinLib header file      }
#include "XBinding.def"    { Include all X windows bindings  }


VAR
#ifdef OSF1
    CurWinName : GLOBAL STRING;
#endif
    SysInf      : SysRec;
    DisplayOpen : BOOLEAN :=FALSE;
    StrTerm     : STRING  := ' ';

CONST XKhome =65360;      XKleft =65361;     XKup   =65362;
      XKright=65363;      XKdown =65364;     XKprior=65365;
      XKnext =65366;      XKend  =65367;     XKbegin=65368;
      XKdel  =65535;      XKins  =65379;

CONST NUL=0; BEL=7; BS=8; LF=10; CR=13; ESC=27;


PROCEDURE Translate( VAR E:XEvent; VAR K:KeyStr ); FORWARD ;

GLOBAL
FUNCTION GetColorID ( N :STRING ):ColorID;

VAR Temp:CString;  Result:INTEGER; Ex,Act:XColor;

BEGIN 
      mkcstr(N,Temp);
      WITH SysInf
         DO BEGIN Result:= XAllocNamedColor(Dpy,DefColorMap,Temp,Ex,Act);
                  IF Result<>0
                     THEN GetColorID:=Act.PixVal
                     ELSE GetColorID:= XWhitePixel(Dpy,Scr);
            END;
END;











GLOBAL
PROCEDURE SetClipArea(VAR W:WinRec; Left,Top,Right,Bottom:INTEGER );

VAR Rect:XRectangle; 

BEGIN WITH Rect
      DO BEGIN  X:=Left; Y:=Top; Width:=Right-Left; Height:=Bottom-Top; END;
      W.ClipLeft:=Left;  W.ClipRight :=Right; 
      W.ClipTop :=Top;   W.ClipBottom:=Bottom;
      WITH SysInf,W
      DO BEGIN  XSetClipRectangles(Dpy,WinGC,0,0,Rect,1,UnSorted );
                IF Shadowed
                  THEN XSetClipRectangles(Dpy,PixGC,0,0,Rect,1,UnSorted );
                ClipDisabled:=FALSE;
         END;
END;

GLOBAL
FUNCTION KeyPressed  ( VAR W:WinRec ):BOOLEAN;

VAR E:XEvent; Found:BOOLEAN;

BEGIN WITH SysInf,W
      DO IF Length( KeyBuf)=0
         THEN REPEAT Found:=(XCheckWindowEvent(Dpy,Win,KeyPressMask,E)=1);
                     IF Found THEN Translate(E,KeyBuf);
              UNTIL (Length(KeyBuf)>0) OR (NOT Found) ;
      KeyPressed:=Length(W.KeyBuf)>0;
END;

GLOBAL  
PROCEDURE StartDisplay;

VAR Temp    : CString;  

BEGIN WITH SysInf
      DO BEGIN StrTerm[1]  :=  Chr(0); mkcstr(StrTerm,Temp);
               Dpy         :=  XOpenDisplay( Temp );
               IF Dpy = NIL THEN BEGIN WriteLn; WriteLn; WriteLn;
                  WriteLn('SOLVER : Aborted - Could not open display');
                  WriteLn('Check DISPLAY environment variable is set');
                  halt;
               END;
               Scr         :=  XDefaultScreen(Dpy);    
               Root        :=  XRootWindow(Dpy,Scr);
               LoadFont(DefaultFontName,DefFontInfo);
               StoreShadow :=  DefaultStoreShadow;
               GetInput    :=  DefaultGetInput;
               DefColorMap :=  XDefaultColormap( Dpy, Scr );
               RootDepth   :=  XDefaultDepth( Dpy, Scr );
               IF RootDepth=1
               THEN BEGIN DefFgd  :=XBlackPixel(Dpy,Scr);
                          DefBgd  :=XWhitePixel(Dpy,Scr);
                          DefBdr  :=DefFgd;  DefMfill:=DefBgd; 
                          DefDfill:=DefBgd;
                    END
               ELSE BEGIN 
                	  DefFgd  :=GetColorID( DefaultDrawColorName );
                          DefBgd  :=GetColorID( DefaultFillColorName );
                          DefBdr  :=GetColorID( DefaultBorderColorName );
                          DefMfill:=GetColorID( DefaultMsgFillName );
                          DefDfill:=GetColorID( DefaultDataFillName );
                    END;
          END;
     DisplayOpen:=TRUE; CurWinName:=DefaultWinName;
END;


GLOBAL
PROCEDURE FlushDisplay;
BEGIN  XFlush(SysInf.Dpy) END;



GLOBAL
PROCEDURE CloseDisplay;
BEGIN  XCloseDisplay(SysInf.Dpy); DisplayOpen:=FALSE; END;



GLOBAL
PROCEDURE SaveDefaults ( VAR Buffer:SysRec );
BEGIN Buffer:=SysInf END;


GLOBAL
PROCEDURE RestoreDefaults ( VAR B:SysRec );

BEGIN WITH SysInf 
      DO BEGIN DefFgd:=B.DefFgd; DefBgd:=B.DefBgd;  DefBdr:=B.DefBdr;
               StoreShadow:=B.StoreShadow;   GetInput:=B.GetInput;
         END;
END;


GLOBAL 
PROCEDURE DisableClipping( VAR W:WinRec );

VAR Rect:XRectangle; 

BEGIN WITH Rect
      DO BEGIN  X:=0; Y:=0; Width:=W.MaxWidth; Height:=W.MaxHeight;
         END;
      WITH SysInf,W
      DO BEGIN  XSetClipRectangles(Dpy,WinGC,0,0,Rect,1,UnSorted );
                IF Shadowed
                  THEN XSetClipRectangles(Dpy,PixGC,0,0,Rect,1,UnSorted );
                ClipDisabled:=TRUE;
         END;
END;



GLOBAL 
PROCEDURE RestoreClipping( VAR W:WinRec );

VAR Rect:XRectangle; 

BEGIN WITH Rect
      DO BEGIN  X:=W.ClipLeft; Y:=W.ClipTop;
                Width:=W.ClipRight-W.ClipLeft; 
                Height:=W.ClipBottom-W.ClipTop;
         END;
      WITH SysInf,W
      DO BEGIN  XSetClipRectangles(Dpy,WinGC,0,0,Rect,1,UnSorted );
                IF Shadowed
                  THEN XSetClipRectangles(Dpy,PixGC,0,0,Rect,1,UnSorted );
                ClipDisabled:=FALSE; 
         END;
END;


GLOBAL  
PROCEDURE CloseWindow ( VAR W:WinRec );

BEGIN  XDestroyWindow( SysInf.Dpy, W.Win );
       IF W.Shadowed THEN  XFreePixmap( SysInf.Dpy, W.Pix );
       XFreeGC( SysInf.Dpy, W.WinGC );
       IF W.Shadowed THEN  XFreeGC( SysInf.Dpy, W.PixGC );
END;



GLOBAL
FUNCTION Damaged ( VAR W:WinRec ) : BOOLEAN;

VAR E:XEvent;  Found,Exposed:BOOLEAN;

BEGIN Found:=FALSE;
      Exposed:=FALSE;
      WITH SysInf,W
      DO REPEAT Found:=(XCheckWindowEvent(Dpy,Win,ExposureMask,E)=1);
                IF Found 
                THEN IF ((E.Kind=Expose) AND (E.XExpose.Count=0))
                     THEN Exposed:=TRUE;
         UNTIL NOT Found;
      Damaged:=Exposed;
END;




GLOBAL
PROCEDURE CopyFromShadow ( VAR W:WinRec ); 

VAR ClippingWasOn : BOOLEAN;

BEGIN ClippingWasOn:=NOT W.ClipDisabled;
      IF ClippingWasOn THEN DisableClipping(W);
      WITH SysInf,W
      DO IF Shadowed
            THEN BEGIN  XCopyArea(Dpy,Pix,Win,WinGC,0,0,
                                                MaxWidth,MaxHeight,0,0);
                        XFlush(Dpy);
                 END;
      IF ClippingWasOn THEN RestoreClipping(W);
END;


PROCEDURE SetDefaults( VAR Win:WinRec;VAR S:SysRec; Lt,Tp,Wd,Ht:INTEGER );

BEGIN IF NOT DisplayOpen THEN StartDisplay;

      Win.Win         :=0;               Win.Pix            :=0;
      Win.Shadowed    :=S.StoreShadow;   Win.GetKeyPr       :=S.GetInput;
      Win.KeyBuf      :='';              Win.Fgd            :=S.DefFgd;
      Win.Bgd         :=S.DefBgd;        Win.Bdr            :=S.DefBdr;
      Win.MaxWidth    :=Wd;              Win.MaxHeight      :=Ht;
      Win.OwnFontInfo :=S.DefFontInfo;   Win.GoodChar       :=[];
      Win.NullStart   :=FALSE;           Win.BoxMessages    :=TRUE;
      Win.EraseOnExit :=TRUE;            Win.CenterMessages :=TRUE;
      Win.MsgTxtColor :=Win.Fgd;         Win.MsgBdrColor    :=Win.Fgd;
      Win.MsgFillColor:=S.DefMfill;      Win.DataFillColor  :=S.DefDfill;
      Win.MsgWorkSpace:=0;               Win.NoOfBuddies    :=0;
      Win.ClipLeft    :=Lt;              Win.ClipRight      :=Lt+Wd;
      Win.ClipTop     :=Tp;              Win.ClipBottom     :=Tp+Ht;
      Win.ClipDisabled:=FALSE;
END;


GLOBAL
PROCEDURE OpenWindow( VAR W:WinRec; Left,Top,Width,Height:INTEGER );

VAR Hint:XSizeHints; WHint:XWMHints; Dummy:XGCValues;  Name:CString;
    Event:XEvent;  Emask:Mask;  FI:FSPtr;

BEGIN SetDefaults( W,SysInf,Left,Top,Width,Height);
      FI:=SysInf.DefFontInfo;              { Cast generic PTR to ^XFontStruct }

      WHint.Flags    :=InputHint;           WHint.Input    := 1;
 
      Hint.X         :=Left;                Hint.Y         :=Top;
      Hint.Min_Width :=Width DIV 5;         Hint.Max_Width :=Width;
      Hint.Min_Height:=Height DIV 5;        Hint.Max_Height:=Height;
      Hint.Flags     :=USPosition + PMinSize + PMaxSize;

      WITH SysInf,W
      DO BEGIN Win:= XCreateSimpleWindow(SysInf.Dpy,Root,Left,Top,Width,Height,
                                                  1,Bdr,Bgd);
               WinGC:= XCreateGC(Dpy,Win,GCAllDefaults,Dummy);
               XSetForeground(Dpy,WinGC,Fgd);
               XSetBackground(Dpy,WinGC,Bgd);
               XSetFont(Dpy,WinGC,FI^.FID);

               IF Shadowed
               THEN Pix:= XCreatePixmap(Dpy,Win,Width,Height,RootDepth)
               ELSE Pix:=0;
              
               IF Pix<>0 
               THEN BEGIN  PixGC:= XCreateGC(Dpy,Pix,GCAllDefaults,Dummy);
                           XSetForeground(Dpy,PixGC,Bgd);
                           XSetBackground(Dpy,PixGC,Bgd);
                           XSetFont(Dpy,PixGC,FI^.FID);
                    END
               ELSE BEGIN Shadowed:=FALSE; Hint.Flags:=USPosition; END;
                     
               XSetNormalHints(Dpy,Win,Hint);
               XSetWMHints(Dpy,Win,WHint);
               mkcstr(CurWinName,Name);
               XStoreName(Dpy,Win,Name);

               Emask:=StructureNotifyMask + ExposureMask;
               IF GetKeyPr THEN Emask:=Emask + KeyPressMask;
               XSelectInput(Dpy,Win,Emask);

               IF Shadowed
               THEN BEGIN  XFillRectangle(Dpy,Pix,PixGC,0,0,Width,Height);
                           XSetForeground(Dpy,PixGC,Fgd);
                    END;
               XMapWindow(Dpy,Win);
               XFlush(Dpy);
               SetClipArea(W,0,0,MaxWidth,MaxHeight);

               REPEAT  XWindowEvent(Dpy,Win,StructureNotifyMask,Event)
               UNTIL Event.Kind=MapNotify;
         END;
END;



GLOBAL
PROCEDURE HideWindow ( VAR W:WinRec );

BEGIN  XUnmapWindow( SysInf.Dpy, W.Win );  XFlush(SysInf.Dpy) END;


GLOBAL
PROCEDURE ShowWindow ( VAR W:WinRec );

VAR dummy:BOOLEAN;  Event:XEvent;

BEGIN WITH SysInf,W
      DO BEGIN  XMapWindow(Dpy,Win);   XFlush(Dpy);
                IF W.Shadowed
                THEN
                BEGIN REPEAT  XWindowEvent(Dpy,Win,StructureNotifyMask,Event)
                      UNTIL Event.Kind=MapNotify;
                      XCopyArea(Dpy,Pix,Win,WinGC,0,0,
                                                   MaxWidth,MaxHeight,0,0);
                      XFlush(Dpy);
                      dummy:=Damaged(W);
                END;
         END;
END;


GLOBAL
PROCEDURE Point (VAR W:WinRec; X1,Y1:INTEGER ); 

BEGIN  XDrawPoint(SysInf.Dpy,W.Win,W.WinGC,X1,Y1);
       IF W.Shadowed
          THEN  XDrawPoint(SysInf.Dpy,W.Pix,W.PixGC,X1,Y1);
END;


GLOBAL 
PROCEDURE Line ( VAR W:WinRec; X1,Y1,X2,Y2: INTEGER ); 

BEGIN  XDrawLine( SysInf.Dpy, W.Win, W.WinGC, X1, Y1, X2, Y2 );
       IF W.Shadowed
          THEN  XDrawLine( SysInf.Dpy, W.Pix, W.PixGC, X1, Y1, X2, Y2 );
END;


GLOBAL
PROCEDURE Circle(VAR W:WinRec; X1,Y1,R:INTEGER);

VAR Top,Left,Width,Height,A1,A2:INTEGER;

BEGIN  Left:=X1-R; Width:=2*R; Top:=Y1-R; Height:=2*R;
       A1:=0; A2:=23040;
       XDrawArc(SysInf.Dpy,W.Win,W.WinGC,Left,Top,Width,Height,A1,A2);
       IF W.Shadowed
         THEN  XDrawArc(SysInf.Dpy,W.Pix,W.PixGC,Left,Top,Width,Height,A1,A2);
END;

GLOBAL
PROCEDURE OutTextXY ( VAR W:WinRec; X,Y:INTEGER; S:String);

VAR T:CString; Len:INTEGER;

BEGIN 
      mkcstr(S,T);
      Len:=length(S);
      WITH SysInf,W
        DO BEGIN  XDrawImageString(Dpy,Win,WinGC,X,Y,T,Len);
                  IF Shadowed
                  THEN  XDrawImageString(Dpy,Pix,PixGC,X,Y,T,Len );
           END;
END;

GLOBAL 
PROCEDURE Rectangle( VAR W:WinRec;Left,Top,Right,Bottom:INTEGER );

VAR Width,Height:INTEGER;

BEGIN WITH SysInf,W
      DO BEGIN Width:=Right-Left;
               Height:=Bottom-Top;
               XDrawRectangle(Dpy,Win,WinGC,Left,Top,Width,Height);
               IF Shadowed
               THEN  XDrawRectangle(Dpy,Pix,PixGC,Left,Top,Width,Height);
         END;
END;

GLOBAL
PROCEDURE FillRectangle( VAR W:WinRec; Left,Top,Right,Bottom:INTEGER );

VAR Width,Height:INTEGER;

BEGIN WITH SysInf,W
      DO BEGIN Width:=Right-Left; 
               Height:=Bottom-Top;
               XFillRectangle(Dpy,Win,WinGC,Left,Top,Width,Height);
               IF Shadowed
               THEN  XFillRectangle(Dpy,Pix,PixGC,Left,Top,Width,Height);
         END;
END;



GLOBAL 
PROCEDURE SetColor (VAR W:WinRec; C:ColorID );

BEGIN  XSetForeground(SysInf.Dpy,W.WinGC,C);
       XSetForeground(SysInf.Dpy,W.PixGC,C);
       W.Fgd:=C; 
END;



GLOBAL 
PROCEDURE SetBkColor  (VAR W:WinRec; C:ColorID );

BEGIN  XSetBackground(SysInf.Dpy,W.WinGC,C);
       XSetBackground(SysInf.Dpy,W.PixGC,C);
END;




GLOBAL
PROCEDURE Clear ( VAR W:WinRec );

BEGIN  XClearWindow(SysInf.Dpy,W.Win);
       IF W.Shadowed
       THEN WITH SysInf,W
            DO BEGIN  DisableClipping(W);
                      XSetForeground(Dpy,PixGC,Bgd);
                      XFillRectangle(Dpy,Pix,PixGC,0,0,MaxWidth,MaxHeight);
                      XSetForeground(Dpy,PixGC,Fgd);
                      RestoreClipping(W);
               END;
       XFlush(SysInf.Dpy);
END;

GLOBAL
FUNCTION GetMaxX(VAR W:WinRec):INTEGER;

BEGIN GetMaxX:=W.MaxWidth; END;


GLOBAL
FUNCTION GetMaxY(VAR W:WinRec):INTEGER;

BEGIN GetMaxY:=W.MaxHeight; END;

GLOBAL 
FUNCTION TextWidth (S:String; VAR W:WinRec):INTEGER; 

VAR Temp:CString;

BEGIN 
      mkcstr(S,Temp);
      TextWidth:= XTextWidth( W.OwnFontInfo, Temp, length(S) );
END;

GLOBAL 
FUNCTION TextHeight (S:String; VAR W:WinRec ):INTEGER; 

VAR Temp:CString; Dr,Fa,Fd:INTEGER;  Sb:XCharStruct;

BEGIN 
      mkcstr(S,Temp);
      XTextExtents(W.OwnFontInfo,Temp,length(S),Dr,Fa,Fd,Sb);
      TextHeight:=Sb.ascent+Sb.descent;
END;


FUNCTION IsCursorKey( K:KeySym ):BOOLEAN;

BEGIN IsCursorKey:=    (K=XKins) OR (K=XKdel)
                    OR ( (K>=XKhome) AND (K<=XKbegin) );
END;


PROCEDURE Translate;

VAR S:CString;  Ks:KeySym; Count:INTEGER;

BEGIN K := '  '; K[1]:=Chr(0); K[2]:=Chr(0); K:='';
      Count:= XLookupString(E,S,20,Ks,NIL);   S[Count+1]:=Chr(0);
      IF Count>0
      THEN IF Ord(S[1])<127
           THEN S[2]:=Chr(0)
           ELSE BEGIN S[1]:=Chr(27); S[2]:='d';  {catch chr del and }
                      S[3]:=Chr(0);              {treat as Ks=XKdel }
                END
      ELSE IF IsCursorKey(Ks)
           THEN BEGIN S[1]:=Chr(27); S[3]:=Chr(0);
                      CASE Ks OF
                          XKhome : S[2]:='H';    XKleft : S[2]:='L';
                          XKright: S[2]:='R';    XKup   : S[2]:='U';
                          XKdown : S[2]:='D';    XKprior: S[2]:='P';
                          XKnext : S[2]:='N';    XKbegin: S[2]:='B';
                          XKend  : S[2]:='E';    XKdel  : S[2]:='d';
                          XKins  : S[2]:='i';
                      END;
                END
           ELSE BEGIN S[1]:=Chr(0); S[2]:=Chr(0); END;
      IF Ord(S[1])>0 THEN K:=K+S[1]; IF Ord(S[2])>0 THEN K:=K+S[2];
END;


GLOBAL
PROCEDURE ReadKey( VAR W:WinRec;  VAR K:KeyStr );

VAR Bn:INTEGER;  

BEGIN REPEAT IF Damaged(W) THEN 
                  begin
                      IF W.Shadowed THEN 
                           begin
                             CopyFromShadow(W);
                        end;
                  end; 
             FOR Bn:=1 TO W.NoOfBuddies
                DO IF Damaged(W.BuddyWins[Bn]^) 
                   THEN IF W.BuddyWins[Bn]^.Shadowed 
                        THEN CopyFromShadow(W.BuddyWins[Bn]^);
      UNTIL KeyPressed(W);
      K:=W.KeyBuf; W.KeyBuf:='';
END;




PROCEDURE PurgeKbd( VAR W:WinRec );

VAR junk:KeyStr;

BEGIN WHILE KeyPressed(W) DO ReadKey(W,junk); END;




GLOBAL
PROCEDURE ReSizeFocusWindow(NewWidth,NewHeight:INTEGER);

VAR Dpy        :DispPtr;  Scr:Screen;  Root,RetRoot,RetChild:Window;
    D1,D2,D3,D4:INTEGER;  KB :Mask;  Dummy : CString;
    Dummy1                :String;

BEGIN Dummy1:='';
      mkcstr(Dummy1,Dummy);
      Dpy :=  XOpenDisplay(Dummy);
      Scr :=  XDefaultScreen(Dpy);
      Root:=  XRootWindow(Dpy,Scr);
      XQueryPointer(Dpy,Root,RetRoot,RetChild,D1,D2,D3,D4,KB);
      XResizeWindow(Dpy,RetChild,NewWidth,NewHeight);
      XFlush(Dpy);
      XCloseDisplay(Dpy);
END;



PROCEDURE DefineBox(W:WinRec; X,Y,Len:INTEGER; VAR Lt,Tp,Rt,Bt:INTEGER);

VAR Pad:STRING; Sb:XCharStruct; i,Fa,Fd:INTEGER;  T:CString;

BEGIN Pad:=''; FOR i:=1 TO Len DO Pad:=Pad+'A';  
      mkcstr(Pad,T);
      XTextExtents(W.OwnFontInfo,T,Length(Pad),i,Fa,Fd,Sb);
      Tp:=Y-Fa;           Bt:=Y+Fd;
      Lt:=X-Sb.lbearing-1;  Rt:=X+Sb.rbearing+1; 
END; 


PROCEDURE PutCursor( VAR W:WinRec; K:KeyStr; Cx,Cy:INTEGER );

VAR T:CString; Dhint,Fa,Fd,Lt,Rt,Tp,Bt:INTEGER;  Sb:XCharStruct;

BEGIN 
      mkcstr(K,T);
      XTextExtents(W.OwnFontInfo,T,1,Dhint,Fa,Fd,Sb);
      Lt:=Cx-Sb.lbearing;
      Rt:=Cx+Sb.rbearing;
      Bt:=Cy+Fd;
      Tp:=Cy-Fa;
      SetColor(W,W.MsgTxtColor);
      FillRectangle(W,Lt,Tp,Rt,Bt);
      SetColor(W,W.DataFillColor);
      SetBkColor(W,W.MsgTxtColor);
      OutTextXY(W,Cx,Cy,K);
      FlushDisplay;
END;

PROCEDURE BlankCursor( VAR W:WinRec; K:KeyStr; Cx,Cy:INTEGER );

VAR T:CString; Dhint,Fa,Fd,Lt,Rt,Tp,Bt:INTEGER;  Sb:XCharStruct;

BEGIN
      mkcstr(K,T);
      XTextExtents(W.OwnFontInfo,T,1,Dhint,Fa,Fd,Sb);
      Lt:=Cx-Sb.lbearing;
      Rt:=Cx+Sb.rbearing;
      Bt:=Cy+Fd;
      Tp:=Cy-Fa;
      SetColor(W,W.Bgd);
      FillRectangle(W,Lt,Tp,Rt,Bt);
END;

FUNCTION StrX( VAR W:WinRec; S:String; BoxX:INTEGER ):INTEGER;

VAR Tem:CString; Sl,Dhint,Fa,Fd,i:INTEGER;  
    Sb:XCharStruct;    Pad:STRING;

BEGIN Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'A';
      mkcstr(S+Pad,Tem);
      Sl:=Length(S)+Length(Pad);
      XTextExtents(W.OwnFontInfo,Tem,Sl,Dhint,Fa,Fd,Sb);
      IF W.CenterMessages
      THEN StrX:=BoxX-(Sb.width DIV 2)
      ELSE IF W.BoxMessages
           THEN StrX:=BoxX+Sb.lbearing+TextWidth(' ',W)
           ELSE StrX:=BoxX;
END;

FUNCTION StrY( VAR W:WinRec; S:String; BoxY:INTEGER ):INTEGER;

VAR Tem:CString; Sl,Dhint,Fa,Fd,i:INTEGER;   
    Sb:XCharStruct;  Pad:STRING;

BEGIN Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'A';
      mkcstr(S+Pad,Tem);
      Sl:=Length(S)+Length(Pad);
      XTextExtents(W.OwnFontInfo,Tem,Sl,Dhint,Fa,Fd,Sb);

      IF W.CenterMessages
      THEN StrY:=BoxY+( (Fa+Fd) DIV 2 )
      ELSE IF W.BoxMessages
           THEN StrY:=BoxY+Fa+((Fa+Fd) DIV 2)
           ELSE StrY:=BoxY+Fa;
END;


GLOBAL 
PROCEDURE Beep;
BEGIN  XBell(SysInf.Dpy,0) END;


FUNCTION FirstChar( S:String ):CHAR;
BEGIN IF Length(S)=0 THEN FirstChar:=' ' ELSE FirstChar:=S[1] END; 


FUNCTION LastChar( S:String ):CHAR;
BEGIN IF Length(S)=0 THEN LastChar:=' ' ELSE LastChar:=S[Length(S)] END;




GLOBAL
PROCEDURE DisplayMessage( VAR W:WinRec; S:String; X,Y:INTEGER );
VAR Sx,Sy,Left,Right,Top,Bottom,Sl,Cw,Chh:INTEGER;   SaveFgd:ColorID;
    Tem:CString; Dhint,Fa,Fd,i:INTEGER; Pad:STRING; Sb:XCharStruct;

BEGIN SaveFgd:=W.Fgd;     DisableClipping(W);
      Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'A';
      Sx:=StrX(W,S,X);    Sy:=StrY(W,S,Y);
      IF W.BoxMessages
      THEN BEGIN Cw:=TextWidth('A',W);
                 mkcstr(S+Pad,Tem);
		 Sl:=Length(S)+Length(Pad);
                 XTextExtents(W.OwnFontInfo,Tem,Sl,Dhint,Fa,Fd,Sb);
                 Chh:=(Fa+Fd) DIV 2;
                 Left:=Sx-Sb.lbearing-Cw;   Right:=Sx+Sb.rbearing+Cw+1;
                 Bottom:=Sy+Fd+Chh;         Top:=Sy-Fa-Chh;
                 SetColor(W,W.MsgFillColor);
                 FillRectangle(W,Left,Top,Right,Bottom);
                 SetColor(W,W.MsgBdrColor);
                 Rectangle(W,Left,Top,Right,Bottom);
           END;  
      SetColor(W,W.MsgTxtColor);
      SetBkColor(W,W.MsgFillColor);
      OutTextXY(W,Sx,Sy,S);
      SetBkColor(W,W.Bgd);
      SetColor(W,SaveFgd);
      FlushDisplay;
END;





















PROCEDURE EditString( VAR W:WinRec; X,Y:INTEGER; VAR S:String;
                                              MaxLen,StartChar:INTEGER );

VAR Fs,Cs:String; BxTp,BxBt,BxRt,BxLt,Cp,CursorX,CursorY:INTEGER;  
    K:KeyStr; SaveFgd:ColorID;  

BEGIN SaveFgd:=W.Fgd;  CursorY:=Y; 
      DefineBox(W,X,Y,MaxLen,BxLt,BxTp,BxRt,BxBt);
      Cp:=StartChar; 
      IF Cp>Length(S) THEN Cp:=Length(S);
      IF Cp<1 THEN Cp:=1;

      REPEAT IF Length(S)=0 THEN Fs:='' ELSE Fs:=substr(S,1,Cp-1);  
             CursorX:=X+TextWidth(Fs,W);   Cs:=' ';
             IF (Length(S)>0) AND (Cp<=Length(S))
                THEN Cs[1]:=S[Cp];
             SetColor(W,W.DataFillColor);
             FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
             SetColor(W, W.MsgTxtColor);
             SetBkColor(W, W.DataFillColor );
             OutTextXY(W,X,Y,S);
             PutCursor(W,Cs,CursorX,CursorY);
             ReadKey(W,K);
             BlankCursor(W,Cs,CursorX,CursorY);

            IF Length(K)=1
             THEN IF (K[1]=CHR(BS)) AND (Cp>1)
                  THEN BEGIN Cp:=Cp-1; Delete(S,Cp,1); 
                       END
                  ELSE BEGIN IF (ORD(K[1])>31) AND (ORD(K[1])<127)
                             THEN IF (Cp>Length(S)) AND (Cp<=MaxLen)
                                  THEN BEGIN S:=S+K;
                                             IF Cp<MaxLen THEN Cp:=Cp+1
                                       END
                                  ELSE BEGIN S[Cp]:=K[1];
                                             IF Cp<MaxLen THEN Cp:=Cp+1
                                       END
                             ELSE IF K[1]<>CHR(CR) THEN Beep;
                       END
             ELSE CASE K[2] OF
                       'R' : IF(Cp<Length(S))
                                OR ((Cp<Length(S)+1) AND (Length(S)<MaxLen))
                             THEN Cp:=Cp+1;
                       'L' : IF Cp>1 THEN Cp:=Cp-1;
                       'i' : IF Length(S)< MaxLen THEN Insert(' ',S,Cp);
                       'd' : IF (Cp<=Length(S)) THEN Delete(S,Cp,1); 
                  otherwise {ignore it};
                  END;
      UNTIL K[1]=CHR(CR);
      WHILE (Length(S)>0) AND (FirstChar(S)=' ') DO Delete(S,1,1); 
      WHILE (Length(S)>0) AND (LastChar(S)=' ')  DO Delete(S,Length(S),1);
      SetColor(W,W.MsgFillColor);
      FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
      SetColor(W, W.MsgTxtColor);      SetBkColor(W, W.MsgFillColor);
      OutTextXY(W,X,Y,S);
      SetColor(W, SaveFgd);            SetBkColor(W, W.Bgd);
END;









GLOBAL
PROCEDURE EraseMessage( VAR W:WinRec; S:String; X,Y:INTEGER );

VAR Sl,Sx,Sy,Cw,Chh,Left,Right,Top,Bottom:INTEGER;   SaveFgd:ColorID;
    Tem:CString; Dhint,Fa,Fd,i:INTEGER; Pad:STRING; Sb:XCharStruct;


BEGIN Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'A';
      mkcstr(S+Pad,Tem);
      Sl:=Length(S)+Length(Pad);
      XTextExtents(W.OwnFontInfo,Tem,Sl,Dhint,Fa,Fd,Sb);
      SaveFgd:=W.Fgd;
      Sx:=StrX(W,S,X);     Sy:=StrY(W,S,Y);
      IF W.BoxMessages
      THEN BEGIN Cw:=TextWidth('A',W);       Chh:=(Fa+Fd) DIV 2;
                 Left:=Sx-Sb.lbearing-Cw-1;  Right:=Sx+Sb.rbearing+Cw+2;
                 Bottom:=Sy+Fd+Chh+1;        Top:=Sy-Fa-Chh-1;
           END
      ELSE BEGIN Left:=Sx-Sb.lbearing-2;     Right:=Sx+Sb.rbearing+1;
                 Top:=Sy-Fa-1;               Bottom:=Sy+Fd+1;
           END;
      SetColor(W,W.Bgd);
      FillRectangle(W,Left,Top,Right,Bottom);
      SetColor(W,SaveFgd);
      FlushDisplay;
END;



GLOBAL 
PROCEDURE GetBoolean( VAR W:WinRec; VAR B:BOOLEAN; P:STRING; X,Y:INTEGER );

VAR Cx,Cy,BxBt,BxTp,BxLt,BxRt,SaveWrkSp:INTEGER;  NK,K:KeyStr;  
    SaveFgd:ColorID;  GdInp:BOOLEAN;

BEGIN SaveFgd:=W.Fgd;  
      SaveWrkSp:=W.MsgWorkSpace;  W.MsgWorkSpace:=1;
      IF W.NullStart THEN K:='?'
                     ELSE IF B THEN K:='Y'
                               ELSE K:='N';
      Cy:=StrY(W,P,Y);      Cx:=StrX(W,P,X)+TextWidth(P,W);
      DefineBox(W,Cx,Cy,1,BxLt,BxTp,BxRt,BxBt);
      DisplayMessage(W,P,X,Y);
      SetColor(W,W.DataFillColor); FillRectangle(W,BxLt,BxTp,BxRt,BxTp);
      REPEAT PutCursor(W,K,Cx,Cy);  ReadKey(W,NK);
             IF Length(NK)>1 THEN K:=' '
                             ELSE IF NK[1]<>CHR(CR) THEN K:=NK;
             GdInp := (K[1] IN ['y','Y','n','N' ] );
             IF NOT GdInp THEN Beep;
      UNTIL GdInp;
      B:=K[1] IN ['y','Y'];
      IF W.EraseOnExit
         THEN EraseMessage(W,P,X,Y)
         ELSE BEGIN SetColor(W,W.MsgFillColor);
                    FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
                    SetColor(W,W.MsgTxtColor);
                    SetBkColor(W,W.MsgFillColor);
                    OutTextXY(W,Cx,Cy,K);
              END;
      SetColor(W,SaveFgd);  SetBkColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWrkSp;
END;




GLOBAL
PROCEDURE GetChar ( VAR W:WinRec; VAR C:CHAR; P:STRING; X,Y:INTEGER );

VAR NK,K:KeyStr;  SaveFgd:ColorID;   Good:BOOLEAN;
    BxTp,BxLt,BxRt,BxBt,Cx,Cy,SaveWrkSp:INTEGER;

BEGIN SaveFgd:=W.Fgd;    K:=' ';
      IF W.NullStart THEN K[1]:='?'
                     ELSE K[1]:=C;
      SaveWrkSp:=W.MsgWorkSpace;  W.MsgWorkSpace:=1;
      Cy:=StrY(W,P,Y);
      Cx:=StrX(W,P,X)+TextWidth(P,W);
      DefineBox(W,Cx,Cy,1,BxLt,BxTp,BxRt,BxBt);
      DisplayMessage(W,P,X,Y);
      SetColor(W,W.DataFillColor); 
      FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
      PurgeKbd( W );
      REPEAT PutCursor(W,K,Cx,Cy);
             ReadKey(W,NK);
             IF NK[1]<>CHR(CR) THEN K:=NK;
             Good:=    (Length(K)=1)
                   AND (ORD(K[1])>31)
                   AND (ORD(K[1])<127);
             IF NOT Good THEN K:=' ';
             IF (W.GoodChar<>[])
                THEN Good:=Good AND (K[1] IN W.GoodChar);
             IF NOT Good THEN Beep;
      UNTIL Good;
      C:=K[1];
      IF W.EraseOnExit
         THEN EraseMessage(W,P,X,Y)
         ELSE BEGIN SetColor(W,W.MsgFillColor);
                    FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
                    SetColor(W,W.MsgTxtColor);
                    SetBkColor(W,W.MsgFillColor);
                    OutTextXY(W,Cx,Cy,K);
              END;
      SetColor(W,SaveFgd);  SetBkColor(W,W.Bgd);  
      W.MsgWorkSpace:=SaveWrkSp;
END;


GLOBAL 
PROCEDURE GetString ( VAR W:WinRec; VAR S:String; Len:INTEGER;
                                          P:STRING; X,Y:INTEGER ) ;

VAR SaveFgd:ColorID; SaveWkSp,Ex,Ey:INTEGER;

BEGIN SaveFgd:=W.Fgd; SaveWkSp:=W.MsgWorkSpace;
      W.MsgWorkSpace:=Len;
      IF W.NullStart THEN S:=' ';
      Ex:=StrX(W,P,X)+TextWidth(P,W);   Ey:=StrY(W,P,Y);
      DisplayMessage(W,P,X,Y);
      EditString(W,Ex,Ey,S,Len,1);
      IF W.EraseOnExit THEN EraseMessage(W,P,X,Y);
      SetColor(W,SaveFgd);      SetBkColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWkSp;
      FlushDisplay;
END;







GLOBAL 
PROCEDURE GetInteger(VAR W:WinRec; VAR I:INTEGER; f:INTEGER;
                                           P:STRING; X,Y:INTEGER ) ;

VAR Ns:String; NewI,Ex,Ey,errpos,SaveWkSp,BxLt,BxTp,BxRt,BxBt:INTEGER; 
    SaveFgd:ColorID;    GoodNum:BOOLEAN;

BEGIN SaveFgd:=W.Fgd;  SaveWkSp:=W.MsgWorkSpace; 
      IF W.NullStart THEN Ns:=' '
                     ELSE BEGIN IntegerToString(I,Ns); Trim(Ns) END;
      IF Length(Ns)>f THEN f:=Length(Ns);
      W.MsgWorkSpace:=f;
      Ex:=StrX(W,P,X)+TextWidth(P,W);
      Ey:=StrY(W,P,Y);
      DefineBox(W,Ex,Ey,f,BxLt,BxTp,BxRt,BxBt);
      DisplayMessage(W,P,X,Y);
      errpos:=1;
      REPEAT EditString(W,Ex,Ey,Ns,f,errpos);
             IF Length(Ns)=0 THEN errpos:=1 ELSE IntVAL(Ns,NewI,errpos);
             GoodNum:=(Length(Ns)>0) AND (errpos=0);
             IF NOT GoodNum THEN Beep;
      UNTIL GoodNum;
      I:=NewI;
      IF W.EraseOnExit
         THEN EraseMessage(W,P,X,Y)
         ELSE BEGIN IntegerToString(I,Ns);    Trim(Ns);
                    SetColor(W,W.MsgFillColor);
                    FillRectangle(W,BxLt,BxTp,BxRt,BxBt); 
                    SetColor(W,W.MsgTxtColor);
                    SetBkColor(W,W.MsgFillColor);
                    OutTextXY(W,Ex,Ey,Ns);
              END;
      SetColor(W,SaveFgd);      SetBkColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWkSp;
END;


GLOBAL 
PROCEDURE SaveCurFont( VAR W:WinRec; VAR Buf:PTR ); 
BEGIN Buf:=W.OwnFontInfo END;

GLOBAL 
PROCEDURE SetFont ( VAR W:WinRec; Buf:PTR );

VAR P:FSPtr;

BEGIN P:=Buf;            { CAST generic PTR to Point to X Font Struct }
      W.OwnFontInfo:=P;
      XSetFont(SysInf.Dpy,W.WinGC,P^.FID);
      IF W.Shadowed THEN  XSetFont( SysInf.Dpy, W.PixGC, P^.FID );
END;















GLOBAL 
PROCEDURE LoadFont (Name:STRING; VAR FIP:PTR );

VAR Temp:CString;
    FontArr:array[1..3] of STRING;
    count : integer;

BEGIN 
      IF Name = 'BANNERFONT' THEN BEGIN 
	FontArr[1]:= '*times-bold-r*34-240*';
        FontArr[2]:= '*new*-medium-r*34-240*';
        FontArr[3]:= 'times-bold-34';
      END ELSE IF Name = 'TITLEFONT' THEN BEGIN
	FontArr[1]:= '*new*-bold-r*180*';
        FontArr[2]:= '*times-bold-r*18-180*';
        FontArr[3]:= 'times-bold-18'; 
      END ELSE IF Name = 'DEFAULTFONT' THEN BEGIN
        FontArr[1]:= '*courier*bold-r*14-140*';
	FontArr[2]:= '*times-bold-r*14-140*';
        FontArr[3]:= 'courier-bold-14';
      END;
      count := 0;
      REPEAT
        count := count+1;
      	mkcstr(FontArr[count],Temp);
        FIP:= XLoadQueryFont(SysInf.Dpy,Temp);
      UNTIL (count = 3) OR NOT (FIP = NIL);
      IF FIP = NIL THEN BEGIN
	    WriteLn; WriteLn; WriteLn;
            WriteLn('SOLVER : Aborted - ''', FontArr[1],''' unavailable');
            WriteLn('                 - ''', FontArr[2],''' unavailable');
            WriteLn('                 - ''', FontArr[3],''' unavailable');
            halt;
      END;
END;































GLOBAL 
PROCEDURE GetReal(VAR W:WinRec; VAR R:DOUBLE; f:INTEGER;
                                           P:STRING; X,Y:INTEGER ) ;

VAR Ns:String; SaveFgd:ColorID;  GoodNum:BOOLEAN; NewR:DOUBLE;
    SaveWkSp,Ex,Ey,errpos,Field,BxLt,BxRt,BxTp,BxBt:INTEGER;
    
BEGIN SaveFgd:=W.Fgd; SaveWkSp:=W.MsgWorkSpace;
      IF f>16 THEN f:=16; IF f<2 THEN f:=2;
      Field:=f+7;   
      W.MsgWorkSpace:=Field;
      IF W.NullStart THEN Ns:=' '
                     ELSE RealToString(R,f,Ns);
      Ex:=StrX(W,P,X)+TextWidth(P,W);
      Ey:=StrY(W,P,Y);
      DefineBox(W,Ex,Ey,Field,BxLt,BxTp,BxRt,BxBt);
      DisplayMessage(W,P,X,Y);
      errpos:=1;
      REPEAT EditString(W,Ex,Ey,Ns,Field,errpos);
             IF Length(Ns)=0 THEN errpos:=1 ELSE DblVAL(Ns,NewR,errpos);
             GoodNum:=(Length(Ns)>0) AND (errpos=0);
             IF NOT GoodNum THEN Beep;
      UNTIL GoodNum;
      R:=NewR;
      IF W.EraseOnExit
         THEN EraseMessage(W,P,X,Y)
         ELSE BEGIN RealToString(R,f,Ns);
                    SetColor(W,W.MsgFillColor);
                    FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
                    SetColor(W,W.MsgTxtColor);
                    SetBkColor(W,W.MsgFillColor);
                    OutTextXY(W,Ex,Ey,Ns);
              END;
      SetColor(W,SaveFgd);
      SetBkColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWkSp;
END;


GLOBAL 
FUNCTION MonoDisplay:BOOLEAN;
BEGIN IF DisplayOpen THEN MonoDisplay:=(SysInf.RootDepth=1) 
                     ELSE MonoDisplay:=TRUE;
END;


GLOBAL
PROCEDURE MakeBuddies (VAR Win1,Win2: VOLATILE WinRec);

BEGIN WITH Win1 
      DO BEGIN IF NoOfBuddies<MaxBuddies 
                  THEN NoOfBuddies:=NoOfBuddies+1;
               BuddyWins[NoOfBuddies]:=addr(Win2);
         END;
      WITH Win2
      DO BEGIN IF NoOfBuddies<MaxBuddies
                  THEN NoOfBuddies:=NoOfBuddies+1;
               BuddyWins[NoOfBuddies]:=addr(Win1);
         END;
END;

#ifdef OSF1
END.
#endif
