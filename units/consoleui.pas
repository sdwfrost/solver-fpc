{******************************************************************************}
{*                                                                            *}
{*                              consoleui.pas                                 *}
{*                                                                            *}
{*       Console-mode replacement for WinLib + PlotLib (X11 graphics)        *}
{*                                                                            *}
{*  Provides text-based I/O stubs matching the WinLib/PlotLib interfaces     *}
{*  so the solver code can run without X11.                                  *}
{*                                                                            *}
{*  Ported to Free Pascal: 2026                                               *}
{*                                                                            *}
{******************************************************************************}

unit ConsoleUI;

{$mode objfpc}{$H-}

interface

uses TurboP;

const
  DefaultFontName = 'DEFAULTFONT';
  DefaultStoreShadow = True;
  DefaultGetInput = True;
  MaxBuddies = 20;
  MaxPoints = 4000;

type
  ColorID = LongInt;
  KeyStr = string[2];
  CharSet = set of Char;

  WinRec = record
    MaxWidth, MaxHeight: Integer;
    ClipLeft, ClipRight: Integer;
    ClipTop, ClipBottom: Integer;
    Fgd, Bgd, Bdr: ColorID;
    CenterMessages, BoxMessages: Boolean;
    EraseOnExit, NullStart: Boolean;
    GoodChar: CharSet;
    MsgBdrColor, MsgTxtColor: ColorID;
    MsgFillColor, DataFillColor: ColorID;
    MsgWorkSpace, NoOfBuddies: Integer;
  end;

  SysRec = record
    StoreShadow, GetInput: Boolean;
    DefFgd, DefBgd, DefBdr: ColorID;
    DefDfill, DefMfill: ColorID;
  end;

  WinSetRec = record
    Mfill, Mtxt, Mbdr, Dfill: ColorID;
    CntMs, BxMs, EoE, NulSt: Boolean;
  end;

  DataPoint = record
    X, Y: Double;
  end;
  DataPointArr = array[1..MaxPoints] of DataPoint;
  DataList = record
    NoOfValues: Integer;
    ListPtr: ^DataPointArr;
  end;

  ScreenPoint = record
    across, down: Integer;
  end;
  ScrnPointArr = array[1..MaxPoints] of ScreenPoint;
  PointList = record
    NoOfPoints: Integer;
    ListPtr: ^ScrnPointArr;
  end;

  ScreenBox = record
    Top, Bottom, Left, Right: Integer;
  end;

  PlotInfo = record
    DataMinX, DataMaxX, DataMinY, DataMaxY: Double;
    PlotMinX, PlotMaxX, PlotMinY, PlotMaxY: Double;
    Frame, ViewPort: ScreenBox;
    TicksX, TicksY: Integer;
    LabMinX, LabMinY, LabIncX, LabIncY: Double;
    PowerX, PowerY, Title, XLegnd, YLegnd: string;
    ScaleX, ScaleY, OffsetX, OffsetY: Double;
    SuppressXScale, SuppressYScale: Boolean;
    DoubleSizeTitle: Boolean;
    PlotWinPtr: ^WinRec;
  end;

  MarkType = (Dot, Cross, Triangle, Square, OpenCircle, Diamond);

var
  CurWinName: string;
  BatchMode: Boolean;

{ Window control }
procedure StartDisplay;
procedure CloseDisplay;
procedure FlushDisplay;
procedure OpenWindow(var W: WinRec; Left, Top, Width, Height: Integer);
procedure CloseWindow(var W: WinRec);
procedure HideWindow(var W: WinRec);
procedure ShowWindow(var W: WinRec);
function Damaged(var W: WinRec): Boolean;
procedure CopyFromShadow(var W: WinRec);
procedure SaveDefaults(var Buffer: SysRec);
procedure RestoreDefaults(var B: SysRec);

{ Drawing - all no-ops }
procedure Point(var W: WinRec; X1, Y1: Integer);
procedure Line(var W: WinRec; X1, Y1, X2, Y2: Integer);
procedure Circle(var W: WinRec; X1, Y1, R: Integer);
procedure Rectangle(var W: WinRec; Left, Top, Right, Bottom: Integer);
procedure FillRectangle(var W: WinRec; Left, Top, Right, Bottom: Integer);
procedure OutTextXY(var W: WinRec; X, Y: Integer; S: string);
procedure SetClipArea(var W: WinRec; Left, Top, Right, Bottom: Integer);
procedure DisableClipping(var W: WinRec);
procedure RestoreClipping(var W: WinRec);
procedure SetColor(var W: WinRec; C: ColorID);
procedure SetBkColor(var W: WinRec; C: ColorID);
procedure Clear(var W: WinRec);

{ Font }
procedure LoadFont(Name: string; var FIP: Pointer);
procedure SaveCurFont(var W: WinRec; var Buf: Pointer);
procedure SetFont(var W: WinRec; Buf: Pointer);

{ Information }
function GetColorID(N: string): ColorID;
function GetMaxX(var W: WinRec): Integer;
function GetMaxY(var W: WinRec): Integer;
function TextWidth(S: string; var W: WinRec): Integer;
function TextHeight(S: string; var W: WinRec): Integer;
function MonoDisplay: Boolean;

{ Keyboard }
function KeyPressed(var W: WinRec): Boolean;
procedure ReadKey(var W: WinRec; var K: KeyStr);
procedure Beep;

{ Screen I/O - console implementations }
procedure GetBoolean(var W: WinRec; var B: Boolean; P: string; X, Y: Integer);
procedure GetChar(var W: WinRec; var C: Char; P: string; X, Y: Integer);
procedure GetString(var W: WinRec; var S: string; Len: Integer;
  P: string; X, Y: Integer);
procedure GetInteger(var W: WinRec; var I: Integer; f: Integer;
  P: string; X, Y: Integer);
procedure GetReal(var W: WinRec; var R: Double; f: Integer;
  P: string; X, Y: Integer);
procedure DisplayMessage(var W: WinRec; S: string; X, Y: Integer);
procedure EraseMessage(var W: WinRec; S: string; X, Y: Integer);

{ Misc }
procedure ReSizeFocusWindow(NewWidth, NewHeight: Integer);

{ PlotLib procedures }
procedure DefineFrame(Height, Width, LowerMarg, LeftMarg: Double;
  var Win: WinRec; var P: PlotInfo);
procedure SetScales(MinX, MaxX, MinY, MaxY: Double; var P: PlotInfo);
procedure SetMainTitle(T: string; var P: PlotInfo);
procedure SetXLegend(Xl: string; var P: PlotInfo);
procedure SetYLegend(Yl: string; var P: PlotInfo);
procedure SetForDrawing(var P: PlotInfo);
procedure DrawFrame(var P: PlotInfo);
procedure ListMap(var I: DataList; var O: PointList; var P: PlotInfo);
procedure MarkAt(var W: WinRec; X, Y: Integer; M: MarkType);
procedure MarkPnts(var W: WinRec; P: PointList; M: MarkType);

implementation

{ Window control }

procedure StartDisplay;
begin
  WriteLn('SOLVER ', Version, ' (Console Mode)');
  WriteLn;
end;

procedure CloseDisplay;
begin
end;

procedure FlushDisplay;
begin
end;

procedure OpenWindow(var W: WinRec; Left, Top, Width, Height: Integer);
begin
  W.MaxWidth := Width;
  W.MaxHeight := Height;
  W.ClipLeft := 0;
  W.ClipTop := 0;
  W.ClipRight := Width;
  W.ClipBottom := Height;
  W.Fgd := 1;
  W.Bgd := 0;
  W.Bdr := 1;
  W.CenterMessages := True;
  W.BoxMessages := False;
  W.EraseOnExit := False;
  W.NullStart := True;
  W.GoodChar := [];
  W.MsgBdrColor := 1;
  W.MsgTxtColor := 1;
  W.MsgFillColor := 0;
  W.DataFillColor := 0;
  W.MsgWorkSpace := 10;
  W.NoOfBuddies := 0;
end;

procedure CloseWindow(var W: WinRec);
begin
end;

procedure HideWindow(var W: WinRec);
begin
end;

procedure ShowWindow(var W: WinRec);
begin
end;

function Damaged(var W: WinRec): Boolean;
begin
  Damaged := False;
end;

procedure CopyFromShadow(var W: WinRec);
begin
end;

procedure SaveDefaults(var Buffer: SysRec);
begin
  Buffer.StoreShadow := DefaultStoreShadow;
  Buffer.GetInput := DefaultGetInput;
  Buffer.DefFgd := 1;
  Buffer.DefBgd := 0;
  Buffer.DefBdr := 1;
  Buffer.DefDfill := 0;
  Buffer.DefMfill := 0;
end;

procedure RestoreDefaults(var B: SysRec);
begin
end;

{ Drawing - all no-ops in console mode }

procedure Point(var W: WinRec; X1, Y1: Integer);
begin
end;

procedure Line(var W: WinRec; X1, Y1, X2, Y2: Integer);
begin
end;

procedure Circle(var W: WinRec; X1, Y1, R: Integer);
begin
end;

procedure Rectangle(var W: WinRec; Left, Top, Right, Bottom: Integer);
begin
end;

procedure FillRectangle(var W: WinRec; Left, Top, Right, Bottom: Integer);
begin
end;

procedure OutTextXY(var W: WinRec; X, Y: Integer; S: string);
begin
end;

procedure SetClipArea(var W: WinRec; Left, Top, Right, Bottom: Integer);
begin
end;

procedure DisableClipping(var W: WinRec);
begin
end;

procedure RestoreClipping(var W: WinRec);
begin
end;

procedure SetColor(var W: WinRec; C: ColorID);
begin
end;

procedure SetBkColor(var W: WinRec; C: ColorID);
begin
end;

procedure Clear(var W: WinRec);
begin
end;

{ Font }

procedure LoadFont(Name: string; var FIP: Pointer);
begin
  FIP := nil;
end;

procedure SaveCurFont(var W: WinRec; var Buf: Pointer);
begin
  Buf := nil;
end;

procedure SetFont(var W: WinRec; Buf: Pointer);
begin
end;

{ Information functions }

function GetColorID(N: string): ColorID;
begin
  GetColorID := 0;
end;

function GetMaxX(var W: WinRec): Integer;
begin
  GetMaxX := W.MaxWidth;
end;

function GetMaxY(var W: WinRec): Integer;
begin
  GetMaxY := W.MaxHeight;
end;

function TextWidth(S: string; var W: WinRec): Integer;
begin
  TextWidth := Length(S) * 8;
end;

function TextHeight(S: string; var W: WinRec): Integer;
begin
  TextHeight := 16;
end;

function MonoDisplay: Boolean;
begin
  MonoDisplay := True;
end;

{ Keyboard }

function KeyPressed(var W: WinRec): Boolean;
begin
  KeyPressed := False;
end;

procedure ReadKey(var W: WinRec; var K: KeyStr);
var
  ch: Char;
begin
  System.Read(ch);
  K := ch;
end;

procedure Beep;
begin
  Write(Chr(7));
end;

{ Screen I/O - console implementations }

procedure GetBoolean(var W: WinRec; var B: Boolean; P: string; X, Y: Integer);
var
  ans: string;
  ValS: string;
begin
  if BatchMode then Exit;
  if B then ValS := 'y' else ValS := 'n';
  if W.NullStart then
    Write(P, '(y/n)? ')
  else
    Write(P, '[', ValS, '] (y/n)? ');
  ReadLn(ans);
  TurboP.Trim(ans);
  if Length(ans) > 0 then
  begin
    if (ans[1] = 'y') or (ans[1] = 'Y') then
      B := True
    else if (ans[1] = 'n') or (ans[1] = 'N') then
      B := False;
  end;
end;

procedure GetChar(var W: WinRec; var C: Char; P: string; X, Y: Integer);
var
  ans: string;
begin
  if BatchMode then Exit;
  if W.NullStart then
    Write(P)
  else
    Write(P, '[', C, '] ');
  ReadLn(ans);
  TurboP.Trim(ans);
  if Length(ans) > 0 then
  begin
    if (W.GoodChar = []) or (ans[1] in W.GoodChar) then
      C := ans[1];
  end;
end;

procedure GetString(var W: WinRec; var S: string; Len: Integer;
  P: string; X, Y: Integer);
var
  ans: string;
begin
  if BatchMode then Exit;
  if W.NullStart then
    Write(P)
  else
    Write(P, '[', S, '] ');
  ReadLn(ans);
  TurboP.Trim(ans);
  if Length(ans) > 0 then
    S := ans;
end;

procedure GetInteger(var W: WinRec; var I: Integer; f: Integer;
  P: string; X, Y: Integer);
var
  ans: string;
  NewI, Ep: Integer;
begin
  if BatchMode then Exit;
  if W.NullStart then
    Write(P)
  else
  begin
    TurboP.IntegerToString(I, ans);
    Write(P, '[', ans, '] ');
  end;
  ReadLn(ans);
  TurboP.Trim(ans);
  if Length(ans) > 0 then
  begin
    TurboP.IntVAL(ans, NewI, Ep);
    if Ep = 0 then
      I := NewI;
  end;
end;

procedure GetReal(var W: WinRec; var R: Double; f: Integer;
  P: string; X, Y: Integer);
var
  ans: string;
  NewR: Double;
  Ep: Integer;
begin
  if BatchMode then Exit;
  if W.NullStart then
    Write(P)
  else
  begin
    TurboP.RealToString(R, f, ans);
    Write(P, '[', ans, '] ');
  end;
  ReadLn(ans);
  TurboP.Trim(ans);
  if Length(ans) > 0 then
  begin
    TurboP.DblVAL(ans, NewR, Ep);
    if Ep = 0 then
      R := NewR;
  end;
end;

procedure DisplayMessage(var W: WinRec; S: string; X, Y: Integer);
begin
  WriteLn(S);
end;

procedure EraseMessage(var W: WinRec; S: string; X, Y: Integer);
begin
  { no-op in console mode }
end;

{ Misc }
procedure ReSizeFocusWindow(NewWidth, NewHeight: Integer);
begin
end;

{ PlotLib procedures }

procedure DefineFrame(Height, Width, LowerMarg, LeftMarg: Double;
  var Win: WinRec; var P: PlotInfo);
begin
  P.Frame.Left := Round(LeftMarg * Win.MaxWidth);
  P.Frame.Right := Round((LeftMarg + Width) * Win.MaxWidth);
  P.Frame.Top := Round((1.0 - LowerMarg - Height) * Win.MaxHeight);
  P.Frame.Bottom := Round((1.0 - LowerMarg) * Win.MaxHeight);
  P.ViewPort := P.Frame;
  P.SuppressXScale := False;
  P.SuppressYScale := False;
  P.DoubleSizeTitle := True;
  P.PlotWinPtr := @Win;
end;

procedure SetScales(MinX, MaxX, MinY, MaxY: Double; var P: PlotInfo);
var
  FrameW, FrameH: Integer;
begin
  P.DataMinX := MinX;
  P.DataMaxX := MaxX;
  P.DataMinY := MinY;
  P.DataMaxY := MaxY;
  P.PlotMinX := MinX;
  P.PlotMaxX := MaxX;
  P.PlotMinY := MinY;
  P.PlotMaxY := MaxY;
  FrameW := P.Frame.Right - P.Frame.Left;
  FrameH := P.Frame.Bottom - P.Frame.Top;
  if (MaxX - MinX) <> 0.0 then
    P.ScaleX := FrameW / (MaxX - MinX)
  else
    P.ScaleX := 1.0;
  if (MaxY - MinY) <> 0.0 then
    P.ScaleY := FrameH / (MaxY - MinY)
  else
    P.ScaleY := 1.0;
  P.OffsetX := P.Frame.Left - MinX * P.ScaleX;
  P.OffsetY := P.Frame.Bottom + MinY * P.ScaleY;
end;

procedure SetMainTitle(T: string; var P: PlotInfo);
begin
  P.Title := T;
end;

procedure SetXLegend(Xl: string; var P: PlotInfo);
begin
  P.XLegnd := Xl;
end;

procedure SetYLegend(Yl: string; var P: PlotInfo);
begin
  P.YLegnd := Yl;
end;

procedure SetForDrawing(var P: PlotInfo);
begin
  { no-op - clipping setup not needed in console mode }
end;

procedure DrawFrame(var P: PlotInfo);
begin
  { no-op - no graphical frame in console mode }
end;

procedure ListMap(var I: DataList; var O: PointList; var P: PlotInfo);
var
  idx: Integer;
begin
  O.NoOfPoints := I.NoOfValues;
  for idx := 1 to I.NoOfValues do
  begin
    O.ListPtr^[idx].across := Round(P.OffsetX + I.ListPtr^[idx].X * P.ScaleX);
    O.ListPtr^[idx].down := Round(P.OffsetY - I.ListPtr^[idx].Y * P.ScaleY);
  end;
end;

procedure MarkAt(var W: WinRec; X, Y: Integer; M: MarkType);
begin
end;

procedure MarkPnts(var W: WinRec; P: PointList; M: MarkType);
begin
end;

initialization
  BatchMode := False;

end.
