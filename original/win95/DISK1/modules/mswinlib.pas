{***************************************************************************}
{*                                                                         *}
{*                                MSWINLIB.PAS                             *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*                 MS Windows convertion of XWindows WinLib                *}
{*                                                                         *}
{*  Author: Stephen Tobia                           Last Update:16/5/94    *}
{*                                                                         *}
{***************************************************************************}

                                  
UNIT MSWinLib;

INTERFACE
USES WinProcs,WinTypes,Strings,WinCrt,TurboP,win31;



{***************************************************************************}
{*                  CONSTANT & VARIABLE DEFINITIONS                        *}
{***************************************************************************}

CONST DefaultStoreShadow     =  TRUE;
      DefaultGetInput        =  TRUE;
      DefaultWinName         =  'MSWinLib Rev 5.02';
      MaxBuddies             =  20;

CONST LibWin = 'MSWinLibWindow';

VAR CurWinName:PChar;
    TTEnabled:TRasterizer_Status;
    SaveExit:Pointer;

{***************************************************************************}
{*                              TYPE DEFINITIONS                           *}
{***************************************************************************}


TYPE XResID   = INTEGER;              ColorID  = TColorRef;
     CharSet  = SET OF CHAR;          KeyStr   = String;
     FontID   = HFont;

     BuddyReg = ARRAY[1..MaxBuddies] OF ^WinRec;
     SysRec   = RECORD DefFontInfo                : HFont;
                       DefFgd,DefBgd,DefBdr       : ColorID;
                       DefDfill,DefMfill          : ColorID;
                       StoreShadow,GetInput       : BOOLEAN;
                END; 
     WinRec   = RECORD Win                            : HWnd;
                       Pix,OldBitMap,SPix             : HBitmap;
                       Shadowed,GetKeyPr,ClipDisabled : BOOLEAN;
                       KeyBuf                         : KeyStr;
                       Fgd,Bgd,Bdr                    : ColorID;
                       MaxWidth,MaxHeight             : INTEGER;
                       ClipLeft,ClipRight             : INTEGER;
                       ClipTop,ClipBottom             : INTEGER;
                       WinGC,PixGC,SPixGC             : HDC;
                       Pen                            : HPen;
                       OwnFontInfo                    : HFont;
                       CenterMessages,BoxMessages     : BOOLEAN;
                       EraseOnExit, NullStart         : BOOLEAN;
                       GoodChar                       : CharSet;
                       MsgBdrColor,MsgTxtColor        : ColorID;
                       MsgFillColor,DataFillColor     : ColorID;
                       MsgWorkSpace,NoOfBuddies       : INTEGER;
                       BuddyWins                      : BuddyReg;
                       Met                            : TTextMetric;
                       SavePen,PixPen                 : HPen;
                       SaveFont,PixFont,SPixFont      : HFont;
                       OriginalPix,OriginalSPix       : HBitMap;
                END;

    CString = String;

{***************************************************************************}
{*                                                                         *}
{*                       WINDOW CONTROL ROUTINES                           *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{* PROC OpenWindow( Win, Left, Top, Width, Height )                        *}
{* PROC CloseWindow( Win )                                                 *}
{* PROC MakeBudies(Win1,Win2)                                              *}
{*                                                                         *}
{*      Opens a window of given "width" and "height" with its top lefthand *}
{*      corner at "left","top". The details of the window are stored in    *}
{*      variable "win" by which the window is subsequently identified. The *}
{*      foreground, background and border colors of the window are set to  *}
{*      the current default values. If the current default behaviour is    *}
{*      "shadowed" then a parallel pixmap is established  which can be     *}
{*      used to repair the window if an expose event occurs. All windows   *}
{*      solicit expose and mapping notify events. If the default behavour  *}
{*      is "getinput" then keypress events are also solicted.              *}
{*      CloseWindow closes and destroys the window refered to by "win"     *}
{*      MakeBuddies registers Win2 as a "buddy" of Win1 and vice versa.    *}
{*                                                                         *}
{* PROC SaveDefaults( Buffer )                                             *}
{* PROC RestoreDefaults( Buffer )                                          *}
{*                                                                         *}
{*      Save (restore) all window defaults and display info in (from) the  *}
{*      variable "buffer" which is of type "sysrec". The default behaviour *}
{*      of new windows can be altered by saving into "buffer", altering    *}
{*      the appropriate fields and then restoring. The only fields which   *}
{*      can be altered in the way are "DefFgd", "DefBgd", "DefBdr" which   *}
{*      control colors, and "StoreShadow" which makes the window shadowed  *}
{*      if TRUE, and "GetInput" which causes the solicitation of Keypress  *}
{*      events.                                                            *}
{*                                                                         *}
{* PROC HideWindow( Win )                                                  *}
{* PROC ReShowWindow( Win )                                                *}
{*                                                                         *}
{*      Hide (reveal) an open and active window. If the window is shadowed *}
{*      then the info revealed will include all information written to the *}
{*      window while it was hidden. Not to be confused with Close & Open   *}
{*                                                                         *}
{* FUNC Damaged( Win )                                                     *}
{*                                                                         *}
{*      Boolean function which returns TRUE if there are Expose events for *}
{*      this window waiting to be processed.                               *}
{*                                                                         *}
{* PROC CopyFromShadow( Win )                                              *}
{*                                                                         *}
{*      Refresh the info displayed in "win" from its shadow (if it exists) *}
{*                                                                         *}
{***************************************************************************}

PROCEDURE DefineBox(W:WinRec; X,Y,Len:INTEGER; VAR Lt,Tp,Rt,Bt:INTEGER);
PROCEDURE OpenCharWindow;

PROCEDURE OpenWindow( VAR W:WinRec; Left,Top,Width,Height:INTEGER ); 
PROCEDURE CloseWindow( VAR W:WinRec );
PROCEDURE MakeBuddies( VAR Win1,Win2:WinRec);
PROCEDURE SaveDefaults( VAR Buffer:SysRec );
PROCEDURE RestoreDefaults( VAR B:SysRec );
PROCEDURE HideWindow( VAR W:WinRec );
PROCEDURE RaiseWindow( VAR W:WinRec );
PROCEDURE ReShowWindow( VAR W:WinRec );
FUNCTION  Damaged( VAR W:WinRec ) : BOOLEAN;
PROCEDURE CopyFromShadow( VAR W:WinRec ); 



{***************************************************************************}
{*                                                                         *}
{*                            DISPLAY CONTROL                              *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{* PROC StartDisplay                                                       *}
{*                                                                         *}
{*      Open diaplay and initialise defaults. Called automatically by      *}
{*      OpenWindow if system is uninitialised. CAN be called prior to call *}
{*      to OpenWindow to facilitate opening windows with window default    *}
{*      values not set to the global defaults.                             *}
{*                                                                         *}
{* PROC CloseDisplay                                                       *}
{*                                                                         *}
{*      Close down display connection and free up memory used thereby      *}
{*                                                                         *}
{* PROC FlushDisplay                                                       *}
{*                                                                         *}
{*      Flush display message buffer and force processing of drawing       *}
{*      requests                                                           *}
{*                                                                         *}
{***************************************************************************}

PROCEDURE StartDisplay;
PROCEDURE CloseDisplay;
PROCEDURE FlushDisplay;






{***************************************************************************}
{*                                                                         *}
{*                  MISCELLANEOUS INFORMATION FUNCTIONS                    *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{* FUNC GetColorID( Name )   - return colorID which yields color "name"    *}
{*                                                                         *}
{* FUNC GetMaxX( Win )       - return max X possible in window "win"       *}
{*                                                                         *}
{* FUNC GetMaxY( Win )       - return max Y possible in window "win"       *}
{*                                                                         *}
{* FUNC TextWidth( S, Win )  - return width of "S" when written to "win"   *}
{*                                                                         *}
{* FUNC TextHeight( S, Win ) - return height of "S" when written to "win"  *}
{*                                                                         *}
{***************************************************************************}

FUNCTION GetColorID( N:String               ): ColorID;
FUNCTION GetMaxX   ( VAR W:WinRec           ): INTEGER;
FUNCTION GetMaxY   ( VAR W:WinRec           ): INTEGER;
FUNCTION TextWidth ( S:String; VAR W:WinRec ): INTEGER;
FUNCTION TextHeight( S:String; VAR W:WinRec ): INTEGER;










{***************************************************************************}
{*                                                                         *}
{*                            DRAWING ROUTINES                             *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{* PROC Point( Win, X1,Y1)                                                 *}
{* PROC Line( Win, X1,Y1,X2.Y2 )                                           *}
{* PROC Circle( Win, X1,Y1, R)                                             *}
{*                                                                         *}
{*      Draw a point, line or circle in "Win" using current foreground     *}
{*      color and (where appropriate) linestyle for that window. Point     *}
{*      falls at "X1","Y1". Line runs from "X1","Y1" to "X2","Y2". Circle  *}
{*      is centered at "X1","Y1" and has radius "R".                       *}
{*                                                                         *}
{* PROC Rectangle( Win, Left, Top, Right, Bottom )                         *}
{* PROC FillRectangle( Win, Left, Top, Right, Bottom )                     *}
{*                                                                         *}
{*      Draw (fill) a rectangle in "win" using current foreground color    *}
{*      and style                                                          *}
{*                                                                         *}
{* PROC OutTextXY( Win, X,Y, Text )                                        *}
{*                                                                         *}
{*      Write the string "text" into "win" at "X","Y" using current fore-  *}
{*      ground color. N.B. string is drawn with a opaque background, so it *}
{*      obliterates any underlying information.                            *}
{*                                                                         *}
{* PROC SetClipArea( Win, Left, Top, Right, Bottom)                        *}
{* PROC DisableClipping( Win )                                             *}
{* PROC RestoreClipping( Win )                                             *}
{*                                                                         *}
{*      SetClipArea sets the clipping area for window "win" and its        *} 
{*      associated pixmap to the rectangle defined by "left", "right",     *}
{*      "top" and "bottom".                                                *}
{*      DisableClipping forces clipping area up to the full area of "win"  *}
{*      RestoreClipping restores clipping to area last set by SetClipArea  *}
{*                                                                         *}
{* PROC SetColor( Win, Color )                                             *}
{* PROC SetBgColor( Win, Color )                                           *}
{*                                                                         *}
{*      Sets the current foreground (background) color for drawing in      *}
{*     "win" to the colorId (pixel) held in "color".                       *}
{*                                                                         *}
{* PROC Clear( Win)                                                        *}
{*                                                                         *}
{*      Clear down "win" and its associated pixmap to current Bgd color    *}
{*                                                                         *}
{***************************************************************************}

PROCEDURE Point( VAR W:WinRec; X1,Y1:INTEGER      );
PROCEDURE Line( VAR W:WinRec; X1,Y1,X2,Y2:INTEGER );
PROCEDURE Circle( VAR W:WinRec; X1,Y1,R:INTEGER);
PROCEDURE DrawRectangle( VAR W:WinRec; Left,Top,Right,Bottom:INTEGER );
PROCEDURE FillRectangle( VAR W:WinRec;
                            Left,Top,Right,Bottom:INTEGER);
PROCEDURE OutTextXY( VAR W:WinRec; X,Y:INTEGER; S:String );
PROCEDURE SetClipArea( VAR W:WinRec; Left,Top,Right,Bottom:INTEGER);
PROCEDURE DisableClipping( VAR W:WinRec );
PROCEDURE RestoreClipping( VAR W:WinRec );
PROCEDURE SetColor( VAR W:WinRec; C:ColorID );
PROCEDURE SetBgColor( VAR W:WinRec; C:ColorID);
PROCEDURE Clear( VAR W:WinRec );





{*************************************************************************}
{*                                                                       *}
{*                         FONT CONTROL ROUTINES                         *}
{*                                                                       *}
{*************************************************************************}
{*                                                                       *}
{* PROC LoadFont( Name,FIP )                                             *}
{*                                                                       *}
{*      Load font specified by "name" and set FIP to point to FontInfo   *}
{*                                                                       *}
{* PROC SaveCurFont( Win, Buf );                                         *}
{* PROC SetFont( Win, Buf );                                             *}
{*                                                                       *}
{*      Save (set) the current font for window "win" to (from) "buf"     *}
{*                                                                       *}
{*************************************************************************}

PROCEDURE LoadFont( Name:STRING; VAR FIP:FontID );
PROCEDURE SaveCurFont( VAR W:WinRec; VAR Buf:FontID );
PROCEDURE SetFont( VAR W:WinRec; Buf:FontID );
PROCEDURE TextExtents(W:WinRec;T:CString;Len:INTEGER ;
                      VAR FontA,FontD,StringA,StringD:INTEGER );





{*************************************************************************}
{*                                                                       *}
{*                           KEYBOARD SERVICE                            *}
{*                                                                       *}
{*************************************************************************}
{*                                                                       *}
{* FUNC KeyPressed( Win )                                                *}
{*                                                                       *}
{*      Returns TRUE iff there is a valid character waiting in the       *}
{*      keyboard buffer of window "win" or in the X event queue for that *}
{*      window                                                           *}
{*                                                                       *}
{* PROC ReadKey( Win, K )                                                *}
{*                                                                       *}
{*      Read a key press from the keyboard without echo. Processing is   *}
{*      blocked until a valid keypress is received. Result is returned   *}
{*      in the STRING K. Normal characters are returned as a string of   *}
{*      length 1 set to the read character. Cursor keys are returned as  *}
{*      a string of length 2 the first character being ESC and the       *}
{*      second indicating the nature of the cursor movement required:    *}
{*      left-L, right-R, up-U, down-D, home-H, end-E, prior-P, next-N    *}
{*      insert-i, delete-d                                               *}
{*                                                                       *}
{* PROC Beep                                                             *}
{*                                                                       *}
{*      Sound a single beep on the system horn                           *}
{*                                                                       *}
{*************************************************************************}


FUNCTION  KeyPressed( VAR W:WinRec ):BOOLEAN;
PROCEDURE ReadKey(    VAR W:WinRec; VAR K:KeyStr );
PROCEDURE Beep;


{***************************************************************************}
{*                                                                         *}
{*                         SCREEN I/O ROUTINES                             *}
{*                                                                         *}
{***************************************************************************}
{*    All routines output at a screen position defined by absolute pixel   *}
{*    coordinates in the specified window. All routines are controlled by  *}
{*    a set of constants held in the window information record.            *}
{*    All routines leave the clipping area set to full window. A call to   *}
{*    RestoreClipping resets it to the value last set by SetClipArea.      *}
{***************************************************************************}
{*                                                                         *}
{*  PROC GetBoolean      - Display Prompt P, aquire new value for B        *}
{*  PROC GetChar         - Display prompt P, aquire new value for C        *}
{*  PROC GetString       - Display promt P, aquire new value for S         *}
{*  PROC GetInteger      - Display prompt P, aquire new value for I        *}
{*  PROC GetReal         - Display prompt P, aquire new value for R        *}
{*  PROC DisplayMessage  - Displays message P                              *}
{*  PROC EraseMessage    - Erases message P (or string of same length)     *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*    NullStart      - TRUE -->Routines start with clean slate             *}
{*                     FALSE(default) --> Routines display value on entry  *}
{*    CenterMessages - TRUE (default) --> Display centred at X,Y           *}
{*                     FALSE --> Display has top left corner at X,Y        *}
{*    BoxMessages    - TRUE(default) --> Display enclosed in box           *}
{*                   - FALSE --> No box.                                   *}
{*    EraseOnExit    - TRUE(default) --> Display erased on exit from proc  *}
{*                   - FALSE --> Data echoed and disply left on exit       *}
{*    GoodChar       - A set of characters (empty by default) which is     *}
{*                     validate input to GM_GetChar. Ignored if set empty  *}
{*    MsgTxtColor    - Color to write messages                             *}
{*    MsgFillColor   - Message Background color                            *}
{*    DataFillColor  - Data background filled in this color                *}
{*    MsgBdrColor    - If boxing ON then box drawn in this color           *}
{*                                                                         *}
{***************************************************************************}

PROCEDURE GetBoolean(VAR W:WinRec; VAR B:BOOLEAN; P:STRING;                                                  X,Y:INTEGER);
PROCEDURE GetChar( VAR W:WinRec; VAR C:CHAR; P:STRING; X,Y:INTEGER);
PROCEDURE GetString( VAR W:WinRec; VAR S:STRING; Len:INTEGER;
                                            P:STRING; X,Y:INTEGER);
PROCEDURE GetInteger( VAR W:WinRec; VAR I:INTEGER; f:INTEGER;
                                           P:STRING;  X,Y:INTEGER);
PROCEDURE GetReal( VAR W:WinRec; VAR R:DOUBLE; f:INTEGER;
                                           P:STRING;  X,Y:INTEGER); 
PROCEDURE DisplayMessage( VAR W:WinRec; S:STRING; X,Y:INTEGER);
PROCEDURE EraseMessage( VAR W:WinRec; S:STRING;  X,Y:INTEGER);


















{*************************************************************************}
{*                                                                       *}
{*                     MISCELLANEOUS ODDS AND SODS                       *}
{*                                                                       *}
{*************************************************************************}
{*                                                                       *}
{* PROC ReSizeFocusWindow( Width, Height );                              *}
{*                                                                       *}
{*      Resize the window currently holding the keyboard focus to        *}
{*      "width" by "height" in pixels. Useful for forcing a resize in    *}
{*      windows owned by other applications - eg the terminal emulator   *}
{*                                                                       *}
{* FUNC MonoDisplay:BOOLEAN                                              *}
{*                                                                       *}
{*      Returns TRUE if current display is mono, FALSE otherwise         *}
{*                                                                       *}
{*************************************************************************}

PROCEDURE ReSizeFocusWindow( NewWidth,NewHeight:INTEGER );
FUNCTION  MonoDisplay:BOOLEAN;                                    

IMPLEMENTATION

VAR SysInf            : SysRec;
    DisplayOpen,BandW : BOOLEAN; 
    MFIle             : TEXT;

CONST XKhome =65360;      XKleft =65361;     XKup   =65362;
      XKright=65363;      XKdown =65364;     XKprior=65365;
      XKnext =65366;      XKend  =65367;     XKbegin=65368;
      XKdel  =65535;      XKins  =65379;

      NUL=0; BEL=7; BS=8; LF=10; CR=13; ESC=27;

FUNCTION WindowProc(Window: HWnd; Message, WParam: Word;
  LParam: Longint): Longint; EXPORT;

BEGIN WindowProc := 0;
      CASE Message OF
           Wm_Destroy: PostQuitMessage(0);
      ELSE  
           WindowProc := DefWindowProc(Window, Message, WParam, LParam);
      END;
END;



PROCEDURE StartDisplay;

VAR Dummy:HDC;  LF:TLogFont;
    
BEGIN WITH SysInf
      DO BEGIN DefFontInfo := GetStockObject(ANSI_Fixed_Font);
               GetObject(DefFontInfo,Sizeof(TLogFont),addr(LF));
               LF.LFHeight:=16; 
               LF.LFWidth :=7;  
               LF.LFPitchAndFamily := Fixed_Pitch OR FF_Modern;
               LF.LFWeight:=FW_Bold; 
               LF.LFQuality:=Proof_Quality;  
               LF.LFOutPrecision:=OUT_TT_ONLY_PRECIS;
               LF.LFClipPrecision:=CLIP_CHARACTER_PRECIS;
               StrCopy(@lf.lfFaceName,'Courier New Bold'); 
               DefFontInfo:=CreateFontIndirect(LF); (*Probably never removed*)
               StoreShadow:=DefaultStoreShadow;
               GetInput   :=DefaultGetInput;
               DefFgd  :=RGB(255,255,255);
               DefBgd  :=RGB(0,0,150);   (*Not necessarily the eventual value*)
               DefBdr  :=RGB(255,255,255);
               DefMfill:=RGB(64,0,0);    
               DefDfill:=RGB(0,0,0);
          END;
     DisplayOpen:=TRUE;  CurWinName:=DefaultWinName;  
END;



PROCEDURE FlushDisplay;
BEGIN  END;



PROCEDURE CloseDisplay;
BEGIN DisplayOpen:=FALSE; END;


PROCEDURE TidyUp ( VAR W:WinRec );

VAR Font    : HFont;
    LastPen : HPen;
    PixMap  : HBitMap;  
BEGIN
   WITH W
   DO BEGIN LastPen:=SelectObject(WinGC,SavePen);
            Font:=SelectObject(WinGC,SaveFont);
            ReleaseDC(Win,WinGC);
            DeleteObject(LastPen);  
            DeleteObject(Font);               
            DeleteObject(SavePen);  
            DeleteObject(SaveFont); 
            IF Shadowed
            THEN BEGIN LastPen:=SelectObject(PixGC,PixPen);
                       DeleteObject(LastPen); 
                       DeleteObject(PixPen);
                       Font:=SelectObject(PixGC,PixFont);
                       DeleteObject(Font);  
                       DeleteObject(PixFont); 
                       PixMap:=SelectObject(PixGC,OriginalPix);
                       DeleteObject(PixMap);
                       DeleteDC(PixGC);
                       DeleteObject(OriginalPix);  

                       Font:=SelectObject(SPixGC,SPixFont);
                       DeleteObject(Font);
                       DeleteObject(SPixFont);  
                       PixMap:=SelectObject(SPixGC,OriginalSPix);
                       DeleteObject(PixMap);
                       DeleteDC(SPixGC);
                       DeleteObject(OriginalSPix);
                 END;
      END;

END;


PROCEDURE CloseWindow; { ( VAR W:WinRec ) }

VAR    Message : TMsg;

BEGIN TidyUp(W);
      DestroyWindow(W.Win);      
      DisplayOpen:=FALSE;      
END;

PROCEDURE SetDefaults( VAR Win:WinRec; VAR S:SysRec; Lt,Tp,Wd,Ht:INTEGER );

BEGIN IF NOT DisplayOpen THEN StartDisplay; 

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



PROCEDURE OpenWindow; {( VAR W:WinRec; Left,Top,Width,Height:INTEGER )}
VAR
 FI:HFont;              Name:PChar;   
 Rect:TRect;            Brush : HBrush;
 F: File;               PFace:PChar;
CONST
  SB = 8;
  MB = 11;
  Window1Class: TWndClass = (
    style: cs_ByteAlignWindow;
    lpfnWndProc: @WindowProc;
    cbClsExtra: 0;
    cbWndExtra: 0;
    hInstance: 0;
    hIcon: 0;
    hCursor: 0;
    hbrBackground: 0;
    lpszMenuName: nil;
    lpszClassName: LibWin); 

BEGIN
  SetDefaults( W,SysInf,Left,Top,Width,Height);
  Window1Class.hInstance := HInstance;
  Window1Class.hIcon := LoadIcon(HInstance, MakeIntResource('WinLib'));
  Window1Class.hCursor := LoadCursor(0, idc_Arrow);
  RegisterClass(Window1Class);
  WITH W  
  DO BEGIN Win := CreateWindow(LibWin,CurWinName,ws_OverlappedWindow,
                        Top,Left,Width+SB,Height+(2*SB)+MB,0,0,HInstance,nil);
           WinGC:=GetDC(W.Win);
           SysInf.DefBgd:=GetNearestColor(WinGC,SysInf.DefBgd);
           Bgd:=SysInf.DefBgd;
           IF GetDeviceCaps(WinGC,NumColors)=2
           THEN WITH SysInf
                DO BEGIN DefFgd  :=RGB(0,0,0);
                         DefBgd  :=RGB(255,255,255);
                         DefBdr  :=RGB(255,255,255);
                         DefMfill:=DefBgd;
                         DefDfill:=DefBgd;   

                         Fgd:=DefFgd;
                         Bgd:=DefBgd;
                         Bdr:=DefBdr;
                         MsgTxtColor:=Fgd;
                         MsgBdrColor:=Fgd;
                         MsgFillColor:=DefMfill;
                         DataFillColor:=DefDfill;
                         BandW:=TRUE;
                   END   
           ELSE BandW:=FALSE;
           SetClassWord(Win,GCW_HBRBACKGROUND,CreateSolidBrush(W.Bgd));
           SavePen:=SelectObject(WinGC,CreatePen(Ps_Solid,1,Fgd));
           SetBkColor(WinGC,Bgd);           
           FI:=OwnFontInfo;
           SaveFont:=SelectObject(WinGC,FI);
           GetTextMetrics(WinGC,Met);
           SetTextColor(WinGC,Fgd);
           IF Shadowed
           THEN BEGIN Pix:=CreateCompatiblebitmap(WinGC,Width,Height);
                      SPix:=CreateCompatiblebitmap(WinGC,Width,50);
                END 
           ELSE Pix:=0;

           IF Pix<>0
           THEN BEGIN PixGC:=CreateCompatibleDC(WinGC);
                      OriginalPix:=SelectObject(PixGC,Pix);
                      PixFont:=SelectObject(PixGC,FI);
                      PixPen:=SelectObject(PixGC,CreatePen(Ps_Solid,1,Fgd));
                      SetTextColor(PixGC,Fgd);
                      SetBkColor(SPixGC,Bgd);

                      SPixGC:=CreateCompatibleDC(WinGC);
                      OriginalSPix:=SelectObject(SPixGC,SPix);
                      SPixFont:=SelectObject(SPixGC,FI);
                      SetTextColor(SPixGC,Fgd);
                      SetBkColor(SPixGC,Bgd);
                  END
           ELSE Shadowed:=FALSE;

           IF Shadowed
           THEN BEGIN Brush:=CreateSolidBrush(W.Bgd);
                      Rect.Left:=0;Rect.Top:=0;
                      Rect.Right:=Width;Rect.Bottom:=Height;
                      FillRect(PixGC,Rect,Brush);
                      DeleteObject(Brush);
                END;

           ShowWindow(Win,sw_ShowNormal);
           UpdateWindow(Win);
           SetClipArea(W,0,0,MaxWidth,MaxHeight);
           Clear(W); 

           IF RC_BitBlt AND GetDeviceCaps(WinGC,RasterCaps) = 0 THEN
           BEGIN
               SetTextColor(W.WinGC,RGB(255,0,0));
               TextOut(W.WinGC,150,100,'This Graphics Card Does Not Support Block Moves !',49);
               HALT;
           END;
           GetRasterizerCaps(TTEnabled,SizeOf(TTEnabled));
           IF (TTEnabled.wFlags AND TT_AVAILABLE=0)
           THEN BEGIN MessageBox(W.Win,
                      'This Application Requires TrueType Fonts to be enabled Consult Troubleshooting in Manual',
                     'Solver For Windows',MB_IconExclamation);
                      HALT;
                END;
           IF (GetFreeSystemResources(1)<=30) OR (GetFreeSystemResources(2)<=30)
           THEN BEGIN MessageBox(W.Win,
                      'System Resource too low, reset Windows to ensure normal behaviour',
                     'Solver For Windows',MB_IconExclamation);
                END;
       END;                                 
END;


PROCEDURE HideWindow;   { ( VAR W:WinRec ) }

BEGIN ShowWindow(W.Win,sw_Hide); END;


PROCEDURE ReShowWindow;   { ( VAR W:WinRec ) }

BEGIN WITH W
      DO BEGIN ShowWindow(Win,sw_Show);
               IF Shadowed
               THEN BitBlt(WinGC,0,0,MaxWidth,MaxHeight,PixGC,0,0,SrcCopy);
         END;
END;

PROCEDURE RaiseWindow;

VAR SysCopy:SysRec;

BEGIN SaveDefaults(SysCopy);
      BringWindowToTop(W.Win);
      SetFocus(W.Win);
      BitBlt(W.WinGC,0,0,W.MaxWidth,W.MaxHeight,W.PixGC,0,0,SrcCopy);
END;

PROCEDURE OpenCharWindow;
BEGIN
  WindowOrg.X := 500;
  WindowOrg.Y := 500;
  StrCopy(WindowTitle,'Monitor');
  InitWinCrt;
END;

PROCEDURE SaveDefaults;     { ( VAR Buffer:SysRec ) }
BEGIN Buffer:=SysInf END;



PROCEDURE RestoreDefaults;  { ( VAR B:SysRec ) }

BEGIN WITH SysInf 
      DO BEGIN DefFgd:=B.DefFgd; DefBgd:=B.DefBgd;  DefBdr:=B.DefBdr;
               GetInput:=B.GetInput;
         END;
END;




PROCEDURE DisableClipping{( VAR W:WinRec )};

BEGIN WITH W
      DO BEGIN SelectClipRgn(WinGC,0);
               IF Shadowed THEN SelectClipRgn(PixGC,0);
               ClipDisabled:=TRUE;
         END;
END;


PROCEDURE RestoreClipping{( VAR W:WinRec )};

VAR ClipBoundary : HRgn;

BEGIN
  WITH W
  DO BEGIN
          ClipBoundary:=CreateRectRgn(ClipLeft,ClipTop,ClipRight,ClipBottom);
          SelectClipRgn(WinGC,ClipBoundary);
          IF Shadowed
          THEN SelectClipRgn(PixGC,ClipBoundary);
          DeleteObject(ClipBoundary);
          ClipDisabled:=FALSE;
     END;
END;



PROCEDURE Translate( VAR E:TMsg; VAR K:KeyStr ; VAR W:Winrec);

VAR S:String; Ks:Word; Count,Letters:INTEGER;
    C:TMsg;

BEGIN K[1]:=Chr(0); K[2]:=Chr(0); K:='';
      Ks:=E.WParam;
      Count:= LoWord(E.LParam);
      S:='12';
      S[1]:=Chr(0);S[2]:=Chr(0);
      CASE Ks OF
            vk_Back: BEGIN  S[2]:=Chr(0); S[1]:=Chr(BS); END;
            vk_Return: BEGIN  S[2]:=Chr(0); S[1]:=Chr(CR); END;
            vk_Space: BEGIN  S[2]:=Chr(0); S[1]:=Chr(32); END;
        48..111: BEGIN S[2]:=Chr(0);
                       TranslateMessage(E);
                       IF PeekMessage(C,W.Win,0,0,pm_NoRemove)
                       THEN IF C.Message = Wm_Char
                            THEN BEGIN GetMessage(C,W.Win,0,0);
                                       S[1] := Char(LoWord(C.WParam));                          
                                 END;
                 END;
       186..223: BEGIN S[2]:=Chr(0);
                       TranslateMessage(E);
                       IF PeekMessage(C,W.Win,0,0,pm_NoRemove)
                       THEN IF C.Message = Wm_Char
                            THEN BEGIN GetMessage(C,W.Win,0,0);
                                       S[1] := Char(LoWord(C.WParam));                          
                                 END;
                 END;

       vk_home  : BEGIN S[1]:=Chr(27);S[2]:='H'; END;
       vk_left  : BEGIN S[1]:=Chr(27);S[2]:='L'; END;
       vk_right : BEGIN S[1]:=Chr(27);S[2]:='R'; END;
       vk_up    : BEGIN S[1]:=Chr(27);S[2]:='U'; END;
       vk_down  : BEGIN S[1]:=Chr(27);S[2]:='D'; END;
       vk_prior : BEGIN S[1]:=Chr(27);S[2]:='P'; END;
       vk_next  : BEGIN S[1]:=Chr(27);S[2]:='N'; END;
      (*vk_begin: BEGIN S[1]:=Chr(27);S[2]:='B'; END;*)
       vk_end   : BEGIN S[1]:=Chr(27);S[2]:='E'; END;
       vk_delete: BEGIN S[1]:=Chr(27);S[2]:='d'; END;
       vk_insert: BEGIN S[1]:=Chr(27);S[2]:='i'; END;
     ELSE
       BEGIN TranslateMessage(E); DispatchMessage(E);
             S[1]:=Chr(0); S[2]:=Chr(0);
         END;
     END;
     IF Ord(S[1])>0 THEN K:=K+S[1];
     IF Ord(S[2])>0 THEN K:=K+S[2];
END;



FUNCTION Damaged; (* ( VAR W:WinRec ) : BOOLEAN *)

VAR E:TMsg;
    Exposed:BOOLEAN;
    Bn:INTEGER;

BEGIN WITH W
      DO BEGIN Exposed:=FALSE;
               WHILE PeekMessage(E,0,0,0,pm_Remove)
               DO BEGIN
                  CASE E.Message OF
                  Wm_Paint   : IF E.HWnd = Win
                               THEN Exposed:=TRUE
                               ELSE FOR Bn:=1 TO NoOfBuddies
                                    DO IF BuddyWins[Bn]^.Shadowed AND (BuddyWins[Bn]^.Win = E.HWnd)
                                       THEN CopyFromShadow(BuddyWins[Bn]^);
                                       
                  Wm_Quit : BEGIN TidyUp(W);
                                  DestroyWindow(W.Win);
                                  FOR Bn:=1 TO NoOfBuddies
                                  DO BEGIN TidyUp(BuddyWins[Bn]^);
                                           DestroyWindow(BuddyWins[Bn]^.Win)
                                       END;
                                  Halt;
                            END;

                  Wm_KeyDown : BEGIN IF W.Win = E.HWnd
                                     THEN Translate(E,W.KeyBuf,W);
                                     FOR Bn:=1 TO NoOfBuddies
                                     DO BEGIN IF (BuddyWins[Bn]^.Win = E.HWnd) AND BuddyWins[Bn]^.GetKeyPr
                                              THEN Translate(E,BuddyWins[Bn]^.KeyBuf,BuddyWins[Bn]^);
                                        END;
                               END;
                  END;
                  DispatchMessage(E);
                 
                  IF (E.Message=Wm_NCLButtonDown)
                  THEN IF E.HWnd = Win
                       THEN Exposed:=TRUE
                       ELSE FOR Bn:=1 TO NoOfBuddies
                            DO IF BuddyWins[Bn]^.Shadowed AND (BuddyWins[Bn]^.Win = E.HWnd)
                            THEN CopyFromShadow(BuddyWins[Bn]^);
               END; 
         END;
      Damaged:=Exposed;
END;





PROCEDURE SetClipArea; {(VAR W:WinRec; Left,Top,Right,Bottom:INTEGER ); }

VAR Rect : HRgn;

BEGIN WITH W
      DO BEGIN Rect:=CreateRectRgn(Left,Top,Right,Bottom);
               ClipLeft:=Left;  ClipRight :=Right; 
               ClipTop :=Top;   ClipBottom:=Bottom;
               SelectClipRgn(WinGC,Rect);
               IF Shadowed
               THEN SelectClipRgn(PixGC,Rect);
               ClipDisabled:=FALSE;
         END;
      DeleteObject(Rect);
END;


PROCEDURE SetColor;  {(VAR W:WinRec; C:ColorID ) }

VAR OldPen,APen:HPen;

BEGIN WITH W
      DO BEGIN OldPen:=SelectObject(WinGC,CreatePen(Ps_Solid,1,C));
               DeleteObject(OldPen);
               OldPen:=SelectObject(PixGC,CreatePen(Ps_Solid,1,C));
               DeleteObject(OldPen);

               SetTextColor(WinGC,C);
               SetTextColor(PixGC,C);
               SetTextColor(SPixGC,C);
               Fgd:=C;
         END;       
END;

PROCEDURE SetBgColor;  {(VAR W:WinRec; C:ColorID ) }

BEGIN  SetBkColor(W.WinGC,C);
       SetBkColor(W.PixGC,C);
       SetBkColor(W.SPixGC,C);
END;


PROCEDURE CopyFromShadow;  { ( VAR W:WinRec ); }

VAR ClippingOn:BOOLEAN;

BEGIN ClippingOn:=NOT W.ClipDisabled;
      IF ClippingOn THEN DisableClipping(W);  
      WITH W
      DO IF Shadowed
         THEN BitBlt(WinGC,0,0,MaxWidth,MaxHeight, PixGC, 0, 0, SrcCopy);
      IF ClippingOn THEN RestoreClipping(W);
END; 


PROCEDURE Point; { (VAR W:WinRec; X1,Y1:INTEGER ); }

BEGIN  SetPixel(W.WinGC,X1,Y1,W.Fgd);
       IF W.Shadowed
       THEN SetPixel(W.PixGC,X1,Y1,W.Fgd);
END;          



PROCEDURE Line; { ( VAR W:WinRec; X1,Y1,X2,Y2: INTEGER );  }

BEGIN  MoveTo(W.WinGC,X1,Y1);
       LineTo(W.WinGC,X2,Y2);
       IF W.Shadowed
       THEN BEGIN MoveTo(W.PixGC,X1,Y1);
                  LineTo(W.PixGC,X2,Y2);
            END;
END;

PROCEDURE Circle; {(VAR W:WinRec; X1,Y1,R:INTEGER);}

VAR Top,Left,Width,Height:INTEGER;

BEGIN  Left:=X1-R; Width:=X1+R; Top:=Y1-R; Height:=Y1+R;
       Arc(W.WinGC,Left,Top,Width,Height,X1,Top,X1,Top);
       IF W.Shadowed
       THEN Arc(W.PixGC,Left,Top,Width,Height,X1,Top,X1,Top);
END;

PROCEDURE OutTextXY;  { ( VAR W:WinRec; X,Y:INTEGER; S:String); }

VAR T:PChar;
    Len,Tp,Bt,Lt,Rt:INTEGER;
    Dims:LongInt;
    Rect:TRect;
    Brush :HBrush;
    WidthStruct:TABC;

BEGIN Len:=Length(S)+1;
      GetMem(T,Len);
      StrPCopy(T,S); 
      Bt:=W.Met.tmAscent+W.Met.tmDescent;
      Y:=Y-W.Met.tmAscent;  (*Windows does not use baseline*)
      GetCharABCWidths(W.WinGC,Ord('M'),Ord('M'),WidthStruct);
      Rt:= Length(S)*(WidthStruct.abcA+WidthStruct.abcB+WidthStruct.abcC);
      Rect.Left:=X;Rect.Top:=Y;
      Rect.Right:=X+Rt;Rect.Bottom:=Y+Bt;
      WITH W
        DO BEGIN Brush:=CreateSolidBrush(GetBkColor(WinGC)); (*This wont work if no previous
                                                               BK colour is set, so beware*)
                 FillRect(WinGC,Rect,Brush);
                 SetBkMode(WinGC,1);
                 SetBkMode(PixGC,1);
                 SetBkMode(SPixGC,1);
                 TextOut(WinGC,X,Y,T,Len-1);
                 IF Shadowed
                 THEN BEGIN Rect.Left:=0;Rect.Top:=0;
                            Rect.Right:=Rt; Rect.Bottom:=Bt;
                            FillRect(SPixGC,Rect,Brush);
                            TextOut(SPixGC,0,0,T,Len-1);
                            BitBlt(PixGC,X,Y,Rt,Bt,SPixGC,0,0,SrcCopy);
                      END;
                SetBkMode(WinGC,2);
                SetBkMode(PixGC,2);
                SetBkMode(SPixGC,2);
           END;
     FreeMem(T,Len);
     DeleteObject(Brush);
END;

PROCEDURE DrawRectangle; {( VAR W:WinRec; Left,Top,Right,Bottom:INTEGER );}

VAR Width,Height:INTEGER;
    Rect:TRect; Brush:HBrush;

BEGIN WITH W
      DO BEGIN Brush:=CreateSolidBrush(W.Fgd);
               Rect.Left:=Left;Rect.Top:=Top;
               Rect.Right:=Right+1;Rect.Bottom:=Bottom+1;
               FrameRect(WinGC,Rect,Brush);
               IF Shadowed
               THEN FrameRect(PixGC,Rect,Brush);
               DeleteObject(Brush);
         END;
END;


PROCEDURE FillRectangle; {( VAR W:WinRec; Left,Top,Right,Bottom:INTEGER );}

VAR Width,Height:INTEGER;
    Rect:TRect;  Brush:HBrush;

BEGIN WITH W  
      DO BEGIN Brush:=CreateSolidBrush(W.Fgd);
               Rect.Left:=Left;Rect.Top:=Top;
               Rect.Right:=Right;Rect.Bottom:=Bottom;
               FillRect(WinGC,Rect,Brush);
               IF Shadowed
               THEN FillRect(PixGC,Rect,Brush);           
               DeleteObject(Brush);
         END;
END;

PROCEDURE Clear;  { ( VAR W:WinRec ) }

VAR SaveFgd:ColorID;

BEGIN  SaveFgd:=W.Fgd;
       DisableClipping(W);
       WITH W
       DO BEGIN SetColor(W,W.Bgd);
                FillRectangle(W,0,0,MaxWidth,MaxHeight);
                SetColor(W,SaveFgd);
          END;
       RestoreClipping(W);
END;
          
             
   


FUNCTION GetColorID;

 (*All colors have to be solid to work with locker, because when an area
   is filled it works fine,but when an area is filled using an array of
   pixels (calls to Point) the dithering has no effect,in fact all you
   get is a white area*)

BEGIN GetColorID:=RGB(0,0,0);
      IF N='White'   THEN GetColorID:=RGB(255,255,255);
      IF N='Magenta' THEN GetColorID:=RGB(255,0,128);
      IF N='Red'     THEN GetColorID:=RGB(255,0,0);
      IF N='Cyan'    THEN GetColorID:=RGB(0,255,255);
      IF N='Green'   THEN GetColorID:=RGB(0,255,0);
      IF N='Yellow'  THEN GetColorID:=RGB(255,255,0);

      IF N='ForestGreen' THEN GetColorID:=RGB(0,128,0);
      IF N='Blue'        THEN GetColorID:=RGB(0,0,255);
      IF N='LightGrey'   THEN GetColorID:=RGB(192,192,192);
      IF N='Plum'        THEN GetColorID:=RGB(128,0,128);
      IF N='Turquoise'   THEN GetColorID:=RGB(128,255,255);
      IF N='Maroon'      THEN GetColorID:=RGB(128,0,0); 

      IF N='Navy'        THEN GetColorID:=RGB(0,0,130);
      IF N='Sienna'      THEN GetColorID:=RGB(128,64,0);
      IF N='Black'       THEN GetColorID:=RGB(0,0,0);
      IF N='FireBrick'   THEN GetColorID:=RGB(128,0,0);
END;

FUNCTION GetMaxX; {(VAR W:WinRec):INTEGER;}

BEGIN GetMaxX:=W.MaxWidth; END;


FUNCTION GetMaxY; {(VAR W:WinRec):INTEGER;}

BEGIN GetMaxY:=W.MaxHeight; END;


FUNCTION TextWidth; { (S:String; VAR W:WinRec):INTEGER; }

VAR WidthStruc:TABC;

BEGIN GetCharABCWidths(W.WinGC,Ord('M'),Ord('M'),WidthStruc);
      TextWidth:= Length(S)*(WidthStruc.abcA+WidthStruc.abcB+WidthStruc.abcC);
END;


FUNCTION TextHeight; { (S:String; VAR W:Winrec ):INTEGER; }

VAR Temp:PChar;
    Return,Len:LongInt;
    Wo:Word;

BEGIN Len:=Succ(Length(S));
      GetMem(Temp,Len);
      Temp:=StrPCopy(Temp,S);
      Return:= GetTextExtent( W.WinGC, Temp, Len-1 );
      FreeMem(Temp,Len);
      TextHeight:=HiWord(Return);
END;

FUNCTION IsCursorKey(K:Word):BOOLEAN;

VAR SK:Word;

BEGIN IsCursorKey:=( ((K>=vk_Prior) AND (K<=vk_Down))
                      OR (k=vk_Insert) OR (k=vk_delete) );
END;



FUNCTION KeyPressed;  {( VAR W:WinRec ):BOOLEAN;}

VAR E:TMsg; Bn:INTEGER;

BEGIN 
      KeyPressed:=Length(W.KeyBuf)>0;
END;   


PROCEDURE ReadKey;  {( VAR W:WinRec;  VAR K:KeyStr );}

VAR E:TMSg;  Bn:INTEGER;  

BEGIN REPEAT IF Damaged(W) THEN IF W.Shadowed THEN CopyFromShadow(W);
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



PROCEDURE ReSizeFocusWindow;  {(NewWidth,NewHeight:INTEGER);}

VAR WinPos:TRect;

BEGIN GetWindowRect(GetFocus,WinPos);
      MoveWindow(GetFocus,WinPos.Left,Winpos.Top,WinPos.Left+NewWidth,Winpos.Top+NewHeight,TRUE);
END;

FUNCTION MonoDisplay:BOOLEAN;

BEGIN MonoDisplay:=BandW;
END;
 

PROCEDURE DefineBox(W:WinRec; X,Y,Len:INTEGER; VAR Lt,Tp,Rt,Bt:INTEGER);

VAR Pad:STRING; Sb:TTextmetric; i:INTEGER; {Dims:LongInt;  T:PChar;}

BEGIN Pad:=''; FOR i:=1 TO Len DO Pad:=Pad+'M';
      GetTextMetrics(W.WinGC,Sb);
      Tp:=Y-Sb.tmAscent;   Bt:=Y+Sb.tmDescent;
      Lt:=X-1;             Rt:=X+Succ(TextWidth(Pad,W));
END;


PROCEDURE PutCursor( VAR W:WinRec; K:KeyStr; Cx,Cy:INTEGER );

VAR Lt,Rt,Tp,Bt:INTEGER;
    Sb:TTextMetric; 

BEGIN GetTextMetrics(W.WinGC,Sb);
      Lt:=Cx;
      Rt:=Cx+TextWidth(K,W);
      Bt:=Cy+Sb.tmDescent;
      Tp:=Cy-Sb.tmAscent;
      SetColor(W,W.MsgTxtColor);
      FillRectangle(W,Lt,Tp,Rt,Bt);
      SetColor(W,W.DataFillColor);
      SetBgColor(W,W.MsgTxtColor);
      OutTextXY(W,Cx,Cy,K);     
END;

FUNCTION StrX( VAR W:WinRec; S:String; BoxX:INTEGER ):INTEGER;

VAR Fa,Fd,i,Len:INTEGER;  
    Sb:TTextMetric;    Pad:STRING;

BEGIN Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'M';
      Len:=Length(S)+Length(Pad)+1;
      IF W.CenterMessages
      THEN StrX:=BoxX-({LoWord(Dims)}TextWidth(S+Pad,W) DIV 2)
      ELSE IF W.BoxMessages
           THEN StrX:=BoxX+TextWidth(' ',W)
           ELSE StrX:=BoxX;
END;




FUNCTION StrY( VAR W:WinRec; S:String; BoxY:INTEGER ):INTEGER;

VAR Sb:TTextMetric;

BEGIN GetTextMetrics(W.WinGC,Sb);
      IF W.CenterMessages
      THEN StrY:=BoxY+( (Sb.tmAscent+Sb.tmDescent) DIV 2 )  
      ELSE IF W.BoxMessages
           THEN StrY:=BoxY+Sb.tmAscent+((Sb.tmAscent+Sb.tmDescent) DIV 4)
           ELSE StrY:=BoxY+Sb.tmAscent;
END; 


PROCEDURE Beep;  
BEGIN MessageBeep(0) END;


FUNCTION FirstChar( S:String ):CHAR;
BEGIN IF Length(S)=0 THEN FirstChar:=' ' ELSE FirstChar:=S[1] END; 


FUNCTION LastChar( S:String ):CHAR;
BEGIN IF Length(S)=0 THEN LastChar:=' ' ELSE LastChar:=S[Length(S)] END;

PROCEDURE DisplayMessage{( VAR W:WinRec; S:String; X,Y:INTEGER )};

VAR Sx,Sy,Left,Right,Top,Bottom,Sl,Cw,Chh:INTEGER;   SaveFgd:ColorID;
    Tem:PChar; i:INTEGER; Pad:STRING; Sb:TTextMetric;
    Dims:LONGINT;

BEGIN SaveFgd:=W.Fgd;     DisableClipping(W);
      Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'M';
      Sx:=StrX(W,S,X);    Sy:=StrY(W,S,Y);
      IF W.BoxMessages
      THEN BEGIN Cw:=TextWidth('M',W);
                 GetTextMetrics(W.WinGC,Sb);
                 Chh:=(Sb.tmAscent+Sb.tmDescent) DIV 4; 
                 Left:=Sx-Cw; Right:=Sx+TextWidth(S+Pad,W)+Cw+1;        
                 Bottom:=Sy+Sb.tmDescent+Chh;
                 Top:=Sy-Sb.tmAscent-Chh;
                 SetColor(W,W.MsgFillColor);
                 FillRectangle(W,Left,Top,Right,Bottom);
                 SetColor(W,W.MsgBdrColor);
                 DrawRectangle(W,Left,Top,Right,Bottom);
           END;  
      SetColor(W,W.MsgTxtColor);
      SetBgColor(W,W.MsgFillColor);
      OutTextXY(W,Sx,Sy,S);
      SetBgColor(W,W.Bgd);
      SetColor(W,SaveFgd);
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

      REPEAT IF Length(S)=0 THEN Fs:='' ELSE Fs:=Copy(S,1,CP-1);
             CursorX:=X+TextWidth(Fs,W);   Cs:=' ';
             IF (Length(S)>0) AND (Cp<=Length(S))
                THEN Cs[1]:=S[Cp];                          
             SetColor(W,W.DataFillColor);
             FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
             SetColor(W, W.MsgTxtColor);
             SetBgColor(W,W.DataFillColor );
             OutTextXY(W,X,Y,S);
             PutCursor(W,Cs,CursorX,CursorY);
             ReadKey(W,K);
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
                  END;
      UNTIL K[1]=CHR(CR);
      WHILE (Length(S)>0) AND (FirstChar(S)=' ') DO Delete(S,1,1); 
      WHILE (Length(S)>0) AND (LastChar(S)=' ')  DO Delete(S,Length(S),1);
      SetColor(W,W.MsgFillColor);
      FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
      SetColor(W, W.MsgTxtColor);      SetBgColor(W,W.MsgFillColor);
      OutTextXY(W,X,Y,S);
      SetColor(W, SaveFgd);SetBgColor(W,W.Bgd);
END;



PROCEDURE EraseMessage{( VAR W:WinRec; S:String; X,Y:INTEGER )};

VAR Sl,Sx,Sy,Cw,Chh,Left,Right,Top,Bottom:INTEGER;   SaveFgd:ColorID;
    Tem:PChar; Dims,i:INTEGER; Pad:STRING; Sb:TTextMetric;


BEGIN Pad:=''; FOR i:=1 TO W.MsgWorkSpace DO Pad:=Pad+'M';
      GetTextMetrics(W.WinGC,Sb);
      SaveFgd:=W.Fgd;
      Sx:=StrX(W,S,X);     Sy:=StrY(W,S,Y);
      IF W.BoxMessages
      THEN BEGIN Cw:=TextWidth('M',W);        Chh:=(Sb.tmAscent+Sb.tmDescent) DIV 4; 
                 Left:=Sx-Cw;                 Right:=Sx+TextWidth(S+Pad,W)+Cw+2;
                 Bottom:=Sy+Sb.tmDescent+Chh+1;   Top:=Sy-Sb.tmAscent-Chh;
           END
      ELSE BEGIN Left:=Sx;                 Right:=Sx+TextWidth(S+Pad,W);
                 Top:=Sy-Sb.tmAscent;      Bottom:=Sy+Sb.tmDescent;
           END;
      SetColor(W,W.Bgd);
      FillRectangle(W,Left,Top,Right,Bottom);
      SetColor(W,SaveFgd);
END;



PROCEDURE GetBoolean{( VAR W:WinRec; VAR B:BOOLEAN; P:STRING; X,Y:INTEGER )};

VAR Cx,Cy,BxBt,BxTp,BxLt,BxRt,SaveWrkSp:INTEGER;  NK,K:KeyStr;  
    SaveFgd:ColorID;  GdInp:BOOLEAN;
    E:Tmsg;

BEGIN SaveFgd:=W.Fgd;  
      SaveWrkSp:=W.MsgWorkSpace;  W.MsgWorkSpace:=1;
      IF W.NullStart THEN K:='?'
                     ELSE IF B THEN K:='Y'
                               ELSE K:='N';
      Cy:=StrY(W,P,Y);      Cx:=StrX(W,P,X)+TextWidth(P,W);
      DefineBox(W,Cx,Cy,1,BxLt,BxTp,BxRt,BxBt);
      DisplayMessage(W,P,X,Y);
      REPEAT SetColor(W,W.DataFillColor);
             FillRectangle(W,BxLt,BxTp,BxRt,BxBt);
             PutCursor(W,K,Cx,Cy);  ReadKey(W,NK);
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
                 SetBgColor(W,W.MsgFillColor);
                 OutTextXY(W,Cx,Cy,K);
           END;
      SetColor(W,SaveFgd);  SetBgColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWrkSp;
END;

PROCEDURE GetChar {( VAR W:WinRec; VAR C:CHAR; P:STRING; X,Y:INTEGER )};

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
                    SetBgColor(W,W.MsgFillColor);
                    OutTextXY(W,Cx,Cy,K);
              END;
      SetColor(W,SaveFgd);  SetBgColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWrkSp;
END;

PROCEDURE GetString {( VAR W:WinRec; VAR S:String; Len:INTEGER;
                                          P:STRING; X,Y:INTEGER )} ;

VAR SaveFgd:ColorID; SaveWkSp,Ex,Ey:INTEGER;

BEGIN SaveFgd:=W.Fgd; SaveWkSp:=W.MsgWorkSpace;
      W.MsgWorkSpace:=Len;
      IF W.NullStart THEN S:=' ';
      Ex:=StrX(W,P,X)+TextWidth(P,W);   Ey:=StrY(W,P,Y);
      DisplayMessage(W,P,X,Y);
      EditString(W,Ex,Ey,S,Len,1);
      IF W.EraseOnExit THEN EraseMessage(W,P,X,Y);
      SetColor(W,SaveFgd);         SetBgColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWkSp;
END;

PROCEDURE GetInteger{ VAR W:WinRec; VAR I:INTEGER; f:INTEGER;
                                           P:STRING; X,Y:INTEGER )} ;

VAR Ns:String; NewI,Ex,Ey,errpos,SaveWkSp,BxLt,BxTp,BxRt,BxBt:INTEGER; 
    SaveFgd:ColorID;    GoodNum:BOOLEAN;

BEGIN SaveFgd:=W.Fgd;  SaveWkSp:=W.MsgWorkSpace; 
      IF W.NullStart THEN Ns:=' '
                     ELSE Str(I,Ns);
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
         ELSE BEGIN Str(I,Ns);
                    SetColor(W,W.MsgFillColor);
                    FillRectangle(W,BxLt,BxTp,BxRt,BxBt); 
                    SetColor(W,W.MsgTxtColor);
                    SetBgColor(W,W.MsgFillColor);
                    OutTextXY(W,Ex,Ey,Ns);
              END;
      SetColor(W,SaveFgd);
      SetBgColor(W,W.Bgd); 
      W.MsgWorkSpace:=SaveWkSp;
END;

PROCEDURE SaveCurFont; {( VAR W:WinRec; VAR Buf:FontID ); }

VAR LF,LF2:TLogFont;

BEGIN Buf:=W.OwnFontInfo;
      GetObject(W.OwnFontInfo,Sizeof(TLogFont),addr(LF)); 
      LF2:=LF;
      Buf:=CreateFontIndirect(LF2);
END;



PROCEDURE SetFont; {( VAR W:WinRec; Buf:FontID );}

VAR OldFont:HFont;

BEGIN W.OwnFontInfo:=Buf;  
      OldFont:=SelectObject(W.WinGC,Buf); 
      IF W.Shadowed THEN BEGIN OldFont:=SelectObject(W.PixGC,Buf);
                               OldFont:=SelectObject(W.SPixGC,Buf);
                         END;
      GetTextMetrics(W.WinGC,W.Met);
END;

PROCEDURE TextExtents; {(W:WinRec;T:CString;Len:INTEGER ;
                         VAR FontA,FontD,StringA,StringD:INTEGER );}

BEGIN FontA:=W.Met.tmAscent;
      FontD:=W.Met.tmDescent;
      StringA:=FontA;   
      StringD:=FontD;   
END;

PROCEDURE LoadFont; {(Name:STRING; VAR FIP:FontID );}

VAR
  Font:TLogFont;
  fontname : string;

BEGIN WITH Font
      DO BEGIN lfHeight :=12; 
               lfWidth := 0;  
               lfEscapement := 0;
               lfOrientation := 0;
               lfWeight := fw_Bold;
               lfItalic := 0;
               lfUnderline := 0;
               lfStrikeOut := 0;
               lfCharSet := ANSI_CharSet;
               lfOutPrecision := Out_Default_Precis;
               lfClipPrecision := Clip_Default_Precis;
               lfQuality := Proof_Quality;
               lfPitchAndFamily := Fixed_Pitch or ff_DontCare;
               IF Name='Bannerfontname'
               THEN BEGIN Font.LFHeight:=30;
                          fontName:='MS Serif';
                    END;
               IF Name='Titlefontname'
               THEN BEGIN Font.LFHeight:=20;     
                          fontName:='MS Serif';
                    END;
               StrPCopy(@lfFaceName,fontName);
         END;
      FIP:= CreateFontIndirect(Font);
END; 


PROCEDURE GetReal{ VAR W:WinRec; VAR R:DOUBLE; f:INTEGER;
                                           P:STRING; X,Y:INTEGER )} ;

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
                    SetBgColor(W,W.MsgFillColor);
                    OutTextXY(W,Ex,Ey,Ns);
              END;
      SetColor(W,SaveFgd);
      SetBgColor(W,W.Bgd);
      W.MsgWorkSpace:=SaveWkSp;
END;

PROCEDURE MakeBuddies; {(VAR Win1,Win2)}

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

{ This exit procedure traps non fatal Run-time errors}

PROCEDURE ExitWinLib; FAR;

VAR PRTE:PChar;
    RTE:STRING;

BEGIN ExitProc := SaveExit;
      IF ErrorAddr<>NIL
      THEN BEGIN ErrorAddr:=NIL;
                 Str(ExitCode,RTE);
                 RTE:= 'Your Problem Definition Has Caused the Run-Time Error '+RTE;
                 GetMem(PRTE,Succ(Length(RTE)));
                 StrPCopy(PRTE,RTE);
                 MessageBox(0,PRTE,'Solver For Windows',MB_IconExclamation);
                 FreeMem(PRTE,Succ(Length(RTE)));                 
           END;                                                                    
END; 


BEGIN DisplayOpen := FALSE;
      SaveExit := ExitProc;
      ExitProc := @ExitWinLib;
END.



