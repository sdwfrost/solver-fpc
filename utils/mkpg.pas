{*****************************************************************************}
{*                                                                           *}
{*                               SOLVER UTILITY                              *}
{*                                    mkpg                                   *}
{*                                                                           *}
{*      Assembles PostScript plot descriptions into a one-page plot          *}
{*   NOTE: expects name of PS initialisation file as first argument          *}
{*                                                                           *}
{*   Original Author: WSC Gurney                                             *}
{*   Ported to Free Pascal: 2026                                             *}
{*****************************************************************************}
program mkpg;

{$mode objfpc}{$H-}

uses TurboP;

const
  MaxFiles = 32;
  MaxSwitches = 15;
  VisibleTextSize = 70.0;
  VisibleScale = 0.55;
  TitleHeight = 276;
  TopGap = 300;
  LeftMargin = 720;
  FrameHeight = 3000;
  FrameWidth = 4000;
  NonPrintable = 240;
  TextHeight = 540;

type
  NArray = array[1..MaxFiles + 1 + MaxSwitches] of string;
  Posn = record X, Y: Integer end;
  PgSpec = record
    Scale: string;
    Portrait: Boolean;
    Origin: array[1..100] of Posn;
  end;
  Page = record
    Scale: Double;
    Portrait: Boolean;
    Rows: Integer;
    Cols: Integer;
  end;

var
  NameArray: NArray;
  FileCount, FileNo: Integer;
  OutF: Text;
  OpOK, Margin, Keep: Boolean;
  PageSpec: PgSpec;
  Width, Height: Double;
  Scale: Double;
  Title: string;

procedure DisplayUsage;
begin
  WriteLn('Usage    : mkpg <PsPlot.eps> [-E] [-A4|-A3|-US|-UL]');
  WriteLn('          [-UD Width Height] [-M] [-T "Title"]');
  WriteLn('          <plot1.ps> [plot2.ps ...]');
  WriteLn;
  WriteLn('Function : Assemble PostScript plot descriptions into');
  WriteLn('           a single page description in page.epsf.');
  WriteLn;
  WriteLn('Switches : ');
  WriteLn('-E         --> Creates an Encapsulated PostScript file, page.epsf');
  WriteLn('-US        --> Plot onto U.S. Letter paper');
  WriteLn('-UL        --> Plot onto U.S. Legal paper');
  WriteLn('-A4        --> Plot onto A4 paper             {default}');
  WriteLn('-A3        --> Plot onto A3 paper');
  WriteLn('-UD W H    --> User defined paper size in millimetres.');
  WriteLn('-M         --> Adds a 1 inch margin at left of plot.');
  WriteLn('-T "Title" --> Adds specified title over whole page.');
end;

procedure FilterMarks(var Args: NArray; var an: Integer);
var
  Index: Integer;
begin
  an := ParamCount;
  for Index := 1 to ParamCount do
    Args[Index] := ParamStr(Index);
end;

procedure ParsePaper(a, b: Char; Dim1, Dim2: Double; var Index: Integer;
  var W: Double; var H: Double; var Args: NArray);
var
  Switch: string;
begin
  if (Args[Index][2] = a) then
    if (Args[Index][3] = b) then
    begin
      Switch := '-' + a + b;
      W := Dim1;
      H := Dim2;
      if Args[Index] <> Switch then
      begin
        System.Delete(Args[Index], 1, 3);
        Index := Index - 1;
      end;
    end;
end;

procedure UDPaper(var Args: NArray; var Index: Integer;
  var W: Double; var H: Double);
var
  Ep: Integer;
  TS: Double;
begin
  if (Args[Index][2] = 'U') then
    if (Args[Index][3] = 'D') then
    begin
      if Args[Index] = '-UD' then
        Index := Index + 1
      else
        System.Delete(Args[Index], 1, 3);
      DblVAL(Args[Index], TS, Ep);
      if (Ep = 0) and (TS > 50) then
      begin
        W := (TS / 25.4) * 720.0;
        DblVAL(Args[Index + 1], TS, Ep);
        if (Ep = 0) and (TS > 50) then
          H := (TS / 25.4) * 720.0
        else
        begin
          W := 5950;
          if Ep = 0 then
            WriteLn('Height too small, defaulted to A4')
          else
            WriteLn('User Defined Height not a number, defaulted to A4');
        end;
      end
      else
      begin
        H := 8419;
        if Ep = 0 then
          WriteLn('Width too small, defaulted to A4')
        else
          WriteLn('User Defined Width not a number, defaulted to A4');
      end;
      Index := Index + 1;
    end;
end;

procedure ParseBoolean(a: Char; var Args: NArray;
  var Index: Integer; var Flag: Boolean);
var
  Switch: string;
begin
  Switch := '-' + a;
  if (Args[Index][2] = a) then
  begin
    Flag := True;
    if Args[Index] <> Switch then
    begin
      System.Delete(Args[Index], 1, 2);
      Index := Index - 1;
    end;
  end;
end;

procedure ParseCommandLine(var W: Double; var H: Double; var Cnt: Integer;
  var Names: NArray; var ATitle: string; var AMargin: Boolean;
  var AKeep: Boolean);
var
  an, Index: Integer;
  Args: NArray;
begin
  Cnt := 0;
  W := 5950;
  H := 8419;
  ATitle := 'NULL';
  AMargin := False;
  AKeep := False;
  FilterMarks(Args, an);
  Index := 0;
  while an > Index do
  begin
    Index := Index + 1;
    if (Length(Args[Index]) > 0) and (Args[Index][1] = '-') then
    begin
      if (Length(Args[Index]) >= 2) and (Args[Index][2] = 'T') then
      begin
        if Args[Index] = '-T' then
          Index := Index + 1
        else
          System.Delete(Args[Index], 1, 2);
        if Index <= an then
          ATitle := Args[Index];
      end;
      UDPaper(Args, Index, W, H);
      ParsePaper('A', '4', 5950, 8419, Index, W, H, Args);
      ParsePaper('A', '3', 8419, 11900, Index, W, H, Args);
      ParsePaper('U', 'L', 6120, 10080, Index, W, H, Args);
      ParsePaper('U', 'S', 6120, 7920, Index, W, H, Args);
      ParseBoolean('M', Args, Index, AMargin);
      ParseBoolean('E', Args, Index, AKeep);
    end
    else
    begin
      Cnt := Cnt + 1;
      Names[Cnt] := Args[Index];
    end;
  end;
end;

procedure Swap(var A: Double; var B: Double);
var
  Hold: Double;
begin
  Hold := A;
  A := B;
  B := Hold;
end;

procedure FindSpace(S: string; Spaces, Start: Integer; var Index: Integer);
var
  Count: Integer;
begin
  Index := Start - 1;
  for Count := 1 to Spaces do
  begin
    Index := Index + 1;
    while (Index <= Length(S)) and (S[Index] <> ' ') do
      Index := Index + 1;
  end;
end;

function FindEndBracket(S: string): Integer;
var
  Tail: Integer;
begin
  Tail := Length(S);
  while (Tail > 0) and (S[Tail] <> ')') do
    Tail := Tail - 1;
  FindEndBracket := Tail;
end;

procedure GetLegend(var Buffer: string; AScale: Double);
var
  OldXS, NewXS: string;
  NewX, OldX, Front, Back, Dummy: Integer;
begin
  Front := FindEndBracket(Buffer);
  FindSpace(Buffer, 1, Front, Front);
  FindSpace(Buffer, 2, Front, Back);
  OldXS := Buffer;
  System.Delete(OldXS, Back, (Length(OldXS) - Back + 1));
  System.Delete(OldXS, 1, Front);
  IntVAL(OldXS, OldX, Dummy);
  OldX := 1250 - OldX;
  NewX := Round(1250 - (OldX * (VisibleTextSize / (120 * AScale))));
  IntegerToString(NewX, NewXS);
  System.Delete(Buffer, Front, (Length(Buffer) - Front + 1));
  Buffer := Buffer + ' ' + NewXS + ' 2500 pcv';
end;

procedure Squirt(Name: string; var AOutF: Text; Scl: Double);
var
  InF: Text;
  Buffer, NewYS: string;
  NewY, Front: Integer;
begin
  NewY := Round(1000.0 - (2.4 * VisibleTextSize / Scl));
  IntegerToString(NewY, NewYS);
  {$I-}
  Assign(InF, Name);
  Reset(InF);
  {$I+}
  if IOResult <> 0 then
    WriteLn(Name, ' NOT found')
  else
  begin
    WriteLn(Name, ' -----> page.epsf');
    while not Eof(InF) do
    begin
      ReadLn(InF, Buffer);
      if (Buffer = '% Write Y Legend') and (Scl < VisibleScale) then
      begin
        WriteLn(AOutF, Buffer);
        ReadLn(InF, Buffer);
        GetLegend(Buffer, Scl);
        WriteLn(AOutF, Buffer);
      end
      else
      begin
        if (Buffer = '% Write X Legend') and (Scl < VisibleScale) then
        begin
          WriteLn(AOutF, Buffer);
          ReadLn(InF, Buffer);
          Front := FindEndBracket(Buffer);
          FindSpace(Buffer, 2, Front, Front);
          System.Delete(Buffer, Front, (Length(Buffer) - Front + 1));
          Buffer := Buffer + ' ' + NewYS + ' pch';
          WriteLn(AOutF, Buffer);
        end
        else
          WriteLn(AOutF, Buffer);
      end;
    end;
    Close(InF);
  end;
end;

procedure SquirtHeader(Name: string; var AOutF: Text; Scl: Double;
  W, H: Double; APortrait: Boolean);
var
  InF: Text;
  Buffer, NewSize, WS, HS: string;
  Size: Double;
begin
  WriteLn(AOutF, '%!PS-Adobe-2.0 EPSF-2.0');
  if APortrait = False then Swap(W, H);
  IntegerToString(Round(W / 10), WS);
  IntegerToString(Round(H / 10), HS);
  WriteLn(AOutF, '%%BoundingBox: 0 0 ' + WS + ' ' + HS);
  if Scl < VisibleScale then
  begin
    Size := VisibleTextSize / Scl;
    IntegerToString(Round(Size), NewSize);
    NewSize := '/chrht {' + NewSize + '} def';
  end
  else
    NewSize := '/chrht {120} def';
  {$I-}
  Assign(InF, Name);
  Reset(InF);
  {$I+}
  if IOResult <> 0 then
    WriteLn(Name, ' NOT found')
  else
  begin
    while not Eof(InF) do
    begin
      ReadLn(InF, Buffer);
      if Buffer = '/chrht {120} def' then
        WriteLn(AOutF, NewSize)
      else
        WriteLn(AOutF, Buffer);
    end;
    Close(InF);
  end;
end;

procedure OpenOutputFile(var AOutF: Text; Name: string; var OK: Boolean);
begin
  {$I-}
  Assign(AOutF, Name);
  Rewrite(AOutF);
  {$I+}
  OK := (IOResult = 0);
  if not OK then
    WriteLn('Terminated: cant create ', Name);
end;

procedure ExtendFileNames(Cnt: Integer; var NA: NArray);
var
  n: Integer;
begin
  for n := 2 to Cnt do
    if Length(NA[n]) > 0 then
      if Pos('.', NA[n]) = 0 then
        NA[n] := NA[n] + '.ps';
end;

procedure InitPage(Ps: PgSpec; N: string; var AOutF: Text;
  W, H: Double; AKeep: Boolean);
var
  WidthS: string;
  Dummy: Integer;
  S: Double;
begin
  DblVAL(Ps.Scale, S, Dummy);
  SquirtHeader(N, AOutF, S, W, H, Ps.Portrait);
  if (not Ps.Portrait) and (not AKeep) then
  begin
    IntegerToString(Round(W), WidthS);
    WriteLn(AOutF, '  ');
    WriteLn(AOutF, '% Landscape Set-up');
    WriteLn(AOutF, '  90 rotate');
    WriteLn(AOutF, '  0 -' + WidthS + ' translate');
  end;
end;

procedure ClosePage(var AOutF: Text);
begin
  WriteLn(AOutF, '  ');
  WriteLn(AOutF, '% Page finished - print it');
  WriteLn(AOutF, 'showpage');
end;

procedure ClosePic(var AOutF: Text);
begin
  WriteLn(AOutF, ' grestore');
  WriteLn(AOutF, '% Frame finished');
end;

procedure InitPic(N: Integer; APs: PgSpec; var O: Text);
var
  Xs, Ys: string;
begin
  IntegerToString(APs.Origin[N].X, Xs);
  IntegerToString(APs.Origin[N].Y, Ys);
  WriteLn(O, '  ');
  WriteLn(O, '% Frame setup');
  WriteLn(O, '  gsave');
  WriteLn(O, '  ', Xs, ' ', Ys, '  translate');
  WriteLn(O, '  ', APs.Scale, ' ', APs.Scale, ' scale');
  WriteLn(O, '  ');
end;

function Expand(InStr: string): string;
var
  Count: Integer;
begin
  Count := 1;
  while Count <= Length(InStr) do
  begin
    if (InStr[Count] = '(') or (InStr[Count] = ')') or (InStr[Count] = '\') then
    begin
      System.Insert('\', InStr, Count);
      Count := Count + 1;
    end;
    Count := Count + 1;
  end;
  Expand := InStr;
end;

procedure TitlePage(APs: PgSpec; ATitle: string; var O: Text;
  W, H: Double; AMargin: Boolean);
var
  Line, XPos, YPos, THS: string;
begin
  if (APs.Portrait = False) and (AMargin = True) then
    W := W - LeftMargin;
  if APs.Portrait = False then Swap(W, H);
  IntegerToString(TitleHeight, THS);
  IntegerToString(Round(W / 2), XPos);
  IntegerToString(Round(H - TitleHeight - TopGap), YPos);
  Line := '  (' + Expand(ATitle) + ') ' + XPos + ' ' + YPos + ' pch';
  WriteLn(O, '  ');
  WriteLn(O, '% Write Page Title');
  WriteLn(O, '  gsave');
  WriteLn(O, '  /Times-Roman findfont');
  WriteLn(O, '  ' + THS + ' scalefont');
  WriteLn(O, '  setfont');
  WriteLn(O, Line);
  WriteLn(O, '  grestore');
end;

function DivUp(a, b: Integer): Integer;
var
  R: Integer;
begin
  R := a div b;
  if (a mod b) <> 0 then R := R + 1;
  DivUp := R;
end;

procedure GetScale(R, C: Integer; var SetUp: Page; W, H: Double;
  GraphLength, GraphHeight: Double);
var
  XScale, YScale, PScale, LScale: Double;
begin
  XScale := W / (C * GraphLength);
  YScale := H / (R * GraphHeight);
  if XScale < YScale then PScale := XScale else PScale := YScale;
  XScale := H / (C * GraphLength);
  YScale := W / (R * GraphHeight);
  if XScale < YScale then LScale := XScale else LScale := YScale;
  if PScale > LScale then
  begin
    SetUp.Scale := PScale;
    SetUp.Portrait := True;
    SetUp.Rows := R;
    SetUp.Cols := C;
  end
  else
  begin
    SetUp.Scale := LScale;
    SetUp.Portrait := False;
    SetUp.Rows := R;
    SetUp.Cols := C;
  end;
end;

procedure SetPage(var Setup: Page; Cnt: Integer;
  AWidth, AHeight, GraphLength, GraphHeight: Double);
var
  Cols, Temp, Times: Integer;
  Setup1, Setup2: Page;
begin
  Cols := 1;
  Setup.Scale := 0;
  Setup2.Scale := 0;
  for Times := 1 to DivUp(Cnt, 2) do
  begin
    Temp := DivUp(Cnt, Cols);
    GetScale(Temp, Cols, Setup1, AWidth, AHeight, GraphLength, GraphHeight);
    if Cols + 1 <= Cnt then
    begin
      Temp := DivUp(Cnt, Cols + 1);
      GetScale(Temp, Cols + 1, Setup2, AWidth, AHeight,
        GraphLength, GraphHeight);
    end;
    if Setup1.Scale > Setup2.Scale then
    begin
      if Setup1.Scale > Setup.Scale then Setup := Setup1;
    end
    else
    begin
      if Setup2.Scale > Setup.Scale then Setup := Setup2;
    end;
    Cols := Cols + 2;
  end;
end;

procedure FormatPage(var Ps: PgSpec; Cnt: Integer; AWidth, AHeight: Double;
  var AScale: Double; ATitle: string; AMargin: Boolean);
var
  GraphLength, GraphHeight, MScale: Double;
  StartX, OriginX, OriginY, ACols, Rows, Offset, i, j: Integer;
  SpacingX, SpacingY, Spares, Graph, Border: Integer;
  Setup: Page;
begin
  Border := TextHeight;
  if Cnt > 18 then Border := Border + 200;
  if Cnt < 7 then Border := Border - 100;
  AHeight := AHeight - (2.0 * NonPrintable);
  AWidth := AWidth - (2.0 * NonPrintable);
  if AMargin = True then
  begin
    AWidth := AWidth - LeftMargin;
    Border := Border + 150;
  end;
  GraphHeight := FrameHeight + (Border * 2);
  GraphLength := FrameWidth + (Border * 2);
  SetPage(Setup, Cnt, AWidth, AHeight, GraphLength, GraphHeight);
  Ps.Portrait := Setup.Portrait;
  if Setup.Portrait = False then Swap(AWidth, AHeight);
  AScale := Setup.Scale;
  if ATitle <> 'NULL' then
  begin
    MScale := (AHeight - (TopGap + TitleHeight)) / AHeight;
    AHeight := AHeight * MScale;
    AScale := AScale * MScale;
  end;
  GraphLength := Trunc(GraphLength * AScale);
  GraphHeight := Trunc(GraphHeight * AScale);
  Rows := Setup.Rows;
  ACols := Setup.Cols;
  Ps.Portrait := Setup.Portrait;
  RealToString(AScale, 3, Ps.Scale);
  OriginX := (NonPrintable + Round(Border * AScale)) - Round(1250 * AScale);
  OriginY := (NonPrintable + Round(Border * AScale)) - Round(1000 * AScale);
  SpacingX := Round(AWidth - (GraphLength * ACols)) div (ACols + 1);
  SpacingY := Round(AHeight - (GraphHeight * Rows)) div (Rows + 1);
  OriginY := OriginY + Round(((Rows - 1) * GraphHeight) + (Rows * SpacingY));
  Spares := Cnt mod ACols;
  Offset := Round(AWidth - ((GraphLength * Spares) + (SpacingX * (Spares - 1))));
  Offset := ((Offset div 2) - SpacingX);
  StartX := OriginX + SpacingX;
  if (AMargin = True) and (Ps.Portrait = True) then
    StartX := StartX + LeftMargin;
  Graph := 1;
  for j := 1 to Rows do
  begin
    if (Spares <> 0) and (j = Rows) then
      OriginX := StartX + Offset
    else
      OriginX := StartX;
    for i := 1 to ACols do
    begin
      Ps.Origin[Graph].X := OriginX;
      Ps.Origin[Graph].Y := OriginY;
      OriginX := Round(OriginX + GraphLength + SpacingX);
      Graph := Graph + 1;
    end;
    OriginY := Round(OriginY - GraphHeight - SpacingY);
  end;
end;

{****************************************************************************}
{*                               Main Program                               *}
{****************************************************************************}

begin
  ParseCommandLine(Width, Height, FileCount, NameArray, Title, Margin, Keep);
  if FileCount = 1 then
  begin
    OpOK := False;
    DisplayUsage;
  end
  else
    OpenOutputFile(OutF, 'page.epsf', OpOK);

  if OpOK and (FileCount > 1) then
  begin
    if FileCount > (MaxFiles + 1) then FileCount := (MaxFiles + 1);
    ExtendFileNames(FileCount, NameArray);
    FormatPage(PageSpec, FileCount - 1, Width, Height, Scale, Title, Margin);
    InitPage(PageSpec, NameArray[1], OutF, Width, Height, Keep);
    if Title <> 'NULL' then
      TitlePage(PageSpec, Title, OutF, Width, Height, Margin);
    for FileNo := 2 to FileCount do
    begin
      InitPic(FileNo - 1, PageSpec, OutF);
      Squirt(NameArray[FileNo], OutF, Scale);
      ClosePic(OutF);
    end;
    if Keep = False then
      ClosePage(OutF);
    Close(OutF);
  end;
end.
