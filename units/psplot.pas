{******************************************************************************}
{*                                                                            *}
{*                               psplot.pas                                   *}
{*                                                                            *}
{*        PostScript plotting extension - ported from PsPlot.p                *}
{*                                                                            *}
{*  Original Author: WSC Gurney                                               *}
{*  Ported to Free Pascal: 2026                                               *}
{*                                                                            *}
{******************************************************************************}

unit psplot;

{$mode objfpc}{$H-}

interface

uses TurboP, ConsoleUI;

const
  PS_FrmOrigX = 1250;
  PS_FrmOrigY = 1000;
  PS_FrmHt = 3000;
  PS_FrmWd = 4000;
  PS_StdChrHt = 120;
  PS_AvChrAsp = 0.5;

procedure PS_Opt(var max, min, lmin, li: Double;
  var power: string; var tks: Integer);
procedure PS_InitPlot(var PS_PI: PlotInfo; ScreenPI: PlotInfo);
procedure PS_SetForPlotting(var P: PlotInfo; var T: Text);
procedure PS_RestoreAfterPlot(var T: Text);
procedure PS_SetDash(styleIndex: Integer; var T: Text);
procedure PS_ClearDash(var T: Text);
procedure PS_PolyLine(P: PointList; var T: Text);
procedure PS_Line(X1, Y1, X2, Y2: Integer; var T: Text);
procedure PS_PlotMark(X, Y: Integer; M: MarkType; var T: Text);
procedure PS_PolyMark(P: PointList; M: MarkType; var T: Text);
procedure PS_DrawLegend(var P: PlotInfo; var T: Text;
  nCurves: Integer; labels: array of string);
procedure PS_PlotFrame(P: PlotInfo; var T: Text);

implementation

{** PS_Opt - compute nice axis scale parameters (ported from PlotLib.p Opt) **}

procedure PS_Opt(var max, min, lmin, li: Double;
  var power: string; var tks: Integer);
var
  span, rescale, scale, ScaleDeterminer, nmax, nmin, ns, lmax, Ln10: Double;
  err, IPower: Integer;
  ExpStr: string;
begin
  Ln10 := Ln(10.0);
  if max = min then max := max + 1.0;
  span := max - min;
  if (span > Abs(max)) and (span > Abs(min)) then
    ScaleDeterminer := span
  else if Abs(max) > Abs(min) then
    ScaleDeterminer := Abs(max)
  else
    ScaleDeterminer := Abs(min);

  if ScaleDeterminer = 0.0 then
    IPower := 0
  else if Abs(ScaleDeterminer) < 1.0 then
    IPower := Trunc(Ln(Abs(ScaleDeterminer)) / Ln10) - 1
  else
    IPower := Trunc(Ln(Abs(ScaleDeterminer)) / Ln10);

  IntegerToString(IPower, power);
  if IPower < 0 then ExpStr := 'E' else ExpStr := 'E+';
  power := ExpStr + power;
  DblVAL('1.0' + power, scale, err);
  nmax := max / scale;
  nmin := min / scale;
  ns := span / scale;
  rescale := 1.0;
  while (ns < 1.0) and (rescale > 0.01) do
  begin
    ns := ns * 10;
    rescale := rescale / 10;
  end;
  if ns > 5 then li := 2.0 * rescale
  else if ns > 3 then li := 1.0 * rescale
  else if ns > 1.8 then li := 0.5 * rescale
  else if ns > 1.2 then li := 0.3 * rescale
  else li := 0.2 * rescale;
  lmin := li * Round(nmin / li);
  if lmin > nmin + 0.00000001 then lmin := lmin - li;
  tks := Trunc((nmax - lmin) / li);
  if (lmin + tks * li) < nmax - 0.000000001 then tks := tks + 1;
  lmax := lmin + tks * li;
  min := lmin * scale;
  max := lmax * scale;
  if power = 'E+0' then power := '';
end;

{** PS_InitPlot - set up PS PlotInfo from an existing PlotInfo **}
{ Adapted for ConsoleUI ListMap which does NOT subtract PlotMin before scaling }

procedure PS_InitPlot(var PS_PI: PlotInfo; ScreenPI: PlotInfo);
var
  FrmLenX, FrmLenY: Integer;
begin
  PS_PI := ScreenPI;
  with PS_PI, Frame do
  begin
    Bottom := PS_FrmOrigY;
    Top := Bottom + TicksY * (PS_FrmHt div TicksY);
    Left := PS_FrmOrigX;
    Right := Left + TicksX * (PS_FrmWd div TicksX);
    FrmLenX := Right - Left;
    FrmLenY := Top - Bottom;
    ScaleX := FrmLenX / (PlotMaxX - PlotMinX);
    ScaleY := FrmLenY / (PlotMinY - PlotMaxY);
    OffsetX := -PlotMinX * ScaleX;
    OffsetY := PlotMinY * ScaleY;
  end;
end;

{** Internal helper procedures **}

procedure AddLineToPath(var T: Text; X1, Y1, X2, Y2: Integer);
var
  X1S, Y1S, X2S, Y2S: string;
begin
  IntegerToString(X1, X1S);
  IntegerToString(X2, X2S);
  IntegerToString(Y1, Y1S);
  IntegerToString(Y2, Y2S);
  WriteLn(T, '  ' + X1S + ' ' + Y1S + ' moveto');
  WriteLn(T, '  ' + X2S + ' ' + Y2S + ' lineto');
end;

procedure PlotBox(P: PlotInfo; var T: Text);
var
  OxS, OyS, Hs, Ws: string;
  FrmHt, FrmWd: Integer;
begin
  WriteLn(T);
  WriteLn(T, '% Draw Frame');
  WriteLn(T);
  FrmHt := P.Frame.Top - P.Frame.Bottom;
  FrmWd := P.Frame.Right - P.Frame.Left;
  IntegerToString(FrmHt, Hs);
  IntegerToString(FrmWd, Ws);
  IntegerToString(P.Frame.Left, OxS);
  IntegerToString(P.Frame.Bottom, OyS);
  WriteLn(T, Hs + ' ' + Ws + ' ' + OxS + ' ' + OyS + ' frm');
end;

procedure PlotTicks(var P: PlotInfo; var T: Text);
var
  Tn, Yt, X1, X2, X3, X4, Xt, Y1, Y2, Y3, Y4: Integer;
  FrmLenX, FrmLenY, TickLenX, TickLenY, TickDispX, TickDispY: Integer;
begin
  with P, Frame do
  begin
    WriteLn(T);
    WriteLn(T, '% Plot Tick Marks');
    WriteLn(T);
    FrmLenX := Right - Left;
    FrmLenY := Top - Bottom;
    TickLenX := FrmLenX div 150;
    if TickLenX < 2 then TickLenX := 2;
    TickLenY := FrmLenY div 100;
    if TickLenY < 2 then TickLenY := 2;
    X1 := Left;
    X2 := X1 + TickLenX;
    X3 := Right;
    X4 := X3 - TickLenX;
    TickDispY := FrmLenY div TicksY;
    TickDispX := FrmLenX div TicksX;
    WriteLn(T, 'newpath');
    for Tn := 1 to TicksY - 1 do
    begin
      Yt := Bottom + Tn * TickDispY;
      AddLineToPath(T, X1, Yt, X2, Yt);
      AddLineToPath(T, X3, Yt, X4, Yt);
    end;
    Y1 := Top;
    Y2 := Y1 - TickLenY;
    Y3 := Bottom;
    Y4 := Y3 + TickLenY;
    for Tn := 1 to TicksX do
    begin
      Xt := Left + Tn * TickDispX;
      AddLineToPath(T, Xt, Y1, Xt, Y2);
      AddLineToPath(T, Xt, Y3, Xt, Y4);
    end;
    WriteLn(T, 'stroke');
  end;
end;

procedure PlotXScale(var P: PlotInfo; var T: Text);
var
  LabVal: Double;
  Os, Xs, Ls, Ys: string;
  XPos, YPos, TickNo, TickDisp: Integer;
begin
  with P, Frame do
  begin
    WriteLn(T);
    WriteLn(T, '% Plot X Scale Markings');
    WriteLn(T);
    TickDisp := (Right - Left) div TicksX;
    for TickNo := 0 to TicksX do
    begin
      LabVal := LabMinX + TickNo * LabIncX;
      RealToString(LabVal, 6, Ls);
      Ls := '(' + Ls + ')';
      YPos := Bottom;
      IntegerToString(YPos, Ys);
      XPos := Left + TickDisp * TickNo;
      IntegerToString(XPos, Xs);
      Os := Ls + ' ' + Xs + ' ' + Ys + ' pcby';
      WriteLn(T, Os);
      if (TickNo = TicksX) and (Length(PowerX) > 0) then
      begin
        YPos := YPos - Round(1.0 * PS_StdChrHt);
        IntegerToString(YPos, Ys);
        Os := '(' + PowerX + ') ' + Xs + ' ' + Ys + ' pcby';
        WriteLn(T, Os);
      end;
    end;
  end;
end;

procedure PlotYScale(var P: PlotInfo; var T: Text; var yld: Integer);
var
  LabVal: Double;
  Os, Xs, Ys, Ls: string;
  YPos, TickNo, TickDisp: Integer;
begin
  with P, Frame do
  begin
    WriteLn(T);
    WriteLn(T, '% Plot Y Scale Markings');
    WriteLn(T);
    yld := 0;
    TickDisp := (Top - Bottom) div TicksY;
    for TickNo := 0 to TicksY do
    begin
      LabVal := LabMinY + TickNo * LabIncY;
      RealToString(LabVal, 6, Ls);
      if Length(Ls) > yld then yld := Length(Ls);
      Ls := '(' + Ls + ')';
      YPos := Bottom + TickDisp * TickNo;
      IntegerToString(YPos, Ys);
      IntegerToString(Left, Xs);
      Os := Ls + ' ' + Xs + ' ' + Ys + ' prj';
      WriteLn(T, Os);
      if TickNo = TicksY then
      begin
        YPos := YPos - Round(1.0 * PS_StdChrHt);
        IntegerToString(YPos, Ys);
        if Length(PowerY) > yld then yld := Length(PowerY);
        Os := '(' + PowerY + ') ' + Xs + ' ' + Ys + ' prj';
        WriteLn(T, Os);
      end;
    end;
  end;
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

procedure PlotXLegend(var P: PlotInfo; var T: Text);
var
  Xs, Ys, Os: string;
  XPos, YPos: Integer;
begin
  XPos := (P.Frame.Right + P.Frame.Left) div 2;
  IntegerToString(XPos, Xs);
  YPos := P.Frame.Bottom - Round(3.0 * PS_StdChrHt);
  IntegerToString(YPos, Ys);
  Os := '(' + Expand(P.XLegnd) + ') ' + Xs + ' ' + Ys + ' pch';
  WriteLn(T);
  WriteLn(T, '% Write X Legend');
  WriteLn(T, Os);
end;

procedure PlotYLegend(var P: PlotInfo; var T: Text; YLd: Integer);
var
  Xs, Ys, Os: string;
  XPos, YPos: Integer;
begin
  YPos := (P.Frame.Top + P.Frame.Bottom) div 2;
  IntegerToString(YPos, Ys);
  XPos := P.Frame.Left - Round((YLd + 2) * PS_AvChrAsp * PS_StdChrHt);
  IntegerToString(XPos, Xs);
  Os := '(' + Expand(P.YLegnd) + ') ' + Xs + ' ' + Ys + ' pcv';
  WriteLn(T);
  WriteLn(T, '% Write Y Legend');
  WriteLn(T, Os);
end;

procedure PlotTitle(var P: PlotInfo; var T: Text);
var
  XPos, YPos: Integer;
  Os, Ys, Xs: string;
begin
  with P do
  begin
    WriteLn(T);
    WriteLn(T, '% Write Main Title');
    WriteLn(T, 'gsave');
    if DoubleSizeTitle then
    begin
      WriteLn(T, 'currentfont 2 scalefont setfont');
      YPos := Frame.Top + Round(0.8 * PS_StdChrHt);
    end
    else
      YPos := Frame.Top + Round(0.8 * PS_StdChrHt);
    XPos := (Frame.Right + Frame.Left) div 2;
    IntegerToString(XPos, Xs);
    IntegerToString(YPos, Ys);
    Os := '(' + Expand(Title) + ') ' + Xs + ' ' + Ys + ' pch';
    WriteLn(T, Os);
    WriteLn(T, 'grestore');
  end;
end;

{** Exported procedures **}

procedure PS_SetDash(styleIndex: Integer; var T: Text);
var
  idx: Integer;
begin
  idx := ((styleIndex - 1) mod 5) + 1;
  WriteLn(T);
  WriteLn(T, '% Set line style ', idx);
  case idx of
    1: WriteLn(T, '[] 0 setdash');                  { solid }
    2: WriteLn(T, '[100 60] 0 setdash');             { dashed }
    3: WriteLn(T, '[20 60] 0 setdash');              { dotted }
    4: WriteLn(T, '[100 50 20 50] 0 setdash');       { dash-dot }
    5: WriteLn(T, '[100 40 20 40 20 40] 0 setdash'); { dash-dot-dot }
  end;
end;

procedure PS_ClearDash(var T: Text);
begin
  WriteLn(T, '[] 0 setdash');
end;

procedure PS_SetForPlotting(var P: PlotInfo; var T: Text);
var
  FoX, FoY, FrmWd, FrmHt: Integer;
  Hs, Ws, Xs, Ys: string;
begin
  with P.Frame do
  begin
    FoX := Left;
    FoY := Bottom;
    FrmHt := Top - Bottom;
    FrmWd := Right - Left;
  end;
  WriteLn(T);
  WriteLn(T, '% Prepare for curve plotting');
  WriteLn(T, '% Save graphics state, Origin->Frame.Origin, Clip->Frame');
  WriteLn(T, 'gsave');
  IntegerToString(FoX, Xs);
  IntegerToString(FoY, Ys);
  WriteLn(T, Xs + ' ' + Ys + ' translate');
  IntegerToString(FrmHt, Hs);
  IntegerToString(FrmWd, Ws);
  WriteLn(T, Hs + ' ' + Ws + ' 0 0 clpfrm');
end;

procedure PS_RestoreAfterPlot(var T: Text);
begin
  WriteLn(T);
  WriteLn(T, '%Restore graphics state after curve plot');
  WriteLn(T, 'grestore');
  WriteLn(T);
end;

procedure PS_PolyLine(P: PointList; var T: Text);
var
  PntNo: Integer;
  Xs, Ys: string;
begin
  WriteLn(T);
  WriteLn(T, '% Plot a curve');
  WriteLn(T);
  WriteLn(T, 'newpath');
  with P.ListPtr^[1] do
  begin
    IntegerToString(across, Xs);
    IntegerToString(down, Ys);
    WriteLn(T, '  ' + Xs + ' ' + Ys + ' moveto');
  end;
  for PntNo := 2 to P.NoOfPoints do
    with P.ListPtr^[PntNo] do
    begin
      IntegerToString(across, Xs);
      IntegerToString(down, Ys);
      WriteLn(T, '  ' + Xs + ' ' + Ys + ' lineto');
    end;
  WriteLn(T, 'stroke');
end;

procedure PS_Line(X1, Y1, X2, Y2: Integer; var T: Text);
begin
  WriteLn(T);
  WriteLn(T, '% Plot a line');
  WriteLn(T, 'newpath');
  AddLineToPath(T, X1, Y1, X2, Y2);
  WriteLn(T, 'stroke');
end;

procedure PS_PlotMark(X, Y: Integer; M: MarkType; var T: Text);
var
  Xs, Ys, Ms: string;
begin
  case M of
    Dot: Ms := 'pmk';
    Cross: Ms := 'xmk';
    Triangle: Ms := 'tmk';
    Square: Ms := 'smk';
    OpenCircle: Ms := 'cmk';
    Diamond: Ms := 'dmk';
  end;
  IntegerToString(X, Xs);
  IntegerToString(Y, Ys);
  WriteLn(T);
  WriteLn(T, '% Plot a single marker');
  WriteLn(T, Xs + ' ' + Ys + ' ' + Ms);
end;

procedure PS_PolyMark(P: PointList; M: MarkType; var T: Text);
var
  Xs, Ys, Ms: string;
  Pn: Integer;
begin
  case M of
    Dot: Ms := 'pmk';
    Cross: Ms := 'xmk';
    Triangle: Ms := 'tmk';
    Square: Ms := 'smk';
    OpenCircle: Ms := 'cmk';
    Diamond: Ms := 'dmk';
  end;
  WriteLn(T);
  WriteLn(T, '% Mark a series of points');
  for Pn := 1 to P.NoOfPoints do
    with P.ListPtr^[Pn] do
    begin
      IntegerToString(across, Xs);
      IntegerToString(down, Ys);
      WriteLn(T, Xs + ' ' + Ys + ' ' + Ms);
    end;
end;

procedure PS_DrawLegend(var P: PlotInfo; var T: Text;
  nCurves: Integer; labels: array of string);
var
  i: Integer;
  lineY, lineX1, lineX2, textX, textY: Integer;
  sampleWidth, lineSpacing, padding: Integer;
  Xs, Ys: string;
begin
  if nCurves < 1 then Exit;
  WriteLn(T);
  WriteLn(T, '% Draw Legend');
  sampleWidth := 400;  { 40pt }
  lineSpacing := 200;  { 20pt }
  padding := 150;      { 15pt }
  lineX2 := P.Frame.Right - padding;
  lineX1 := lineX2 - sampleWidth;
  textX := lineX1 - Round(0.8 * PS_StdChrHt);
  for i := 0 to nCurves - 1 do
  begin
    lineY := P.Frame.Top - padding - i * lineSpacing;
    { Draw line sample with dash style }
    if nCurves > 1 then
      PS_SetDash(i + 1, T);
    WriteLn(T, 'newpath');
    IntegerToString(lineX1, Xs);
    IntegerToString(lineY, Ys);
    WriteLn(T, '  ' + Xs + ' ' + Ys + ' moveto');
    IntegerToString(lineX2, Xs);
    WriteLn(T, '  ' + Xs + ' ' + Ys + ' lineto');
    WriteLn(T, 'stroke');
    if nCurves > 1 then
      PS_ClearDash(T);
    { Draw label text, right-justified before the sample line }
    if (i <= High(labels)) and (Length(labels[i]) > 0) then
    begin
      textY := lineY - Round(0.32 * PS_StdChrHt);
      IntegerToString(textX, Xs);
      IntegerToString(textY, Ys);
      WriteLn(T, '(' + Expand(labels[i]) + ') ' + Xs + ' ' + Ys + ' prj');
    end;
  end;
end;

procedure PS_PlotFrame(P: PlotInfo; var T: Text);
var
  YLegDisp: Integer;
begin
  YLegDisp := 2;
  PlotBox(P, T);
  PlotTicks(P, T);
  if not P.SuppressXScale then PlotXScale(P, T);
  if not P.SuppressYScale then PlotYScale(P, T, YLegDisp);
  if Length(P.XLegnd) > 0 then PlotXLegend(P, T);
  if Length(P.YLegnd) > 0 then PlotYLegend(P, T, YLegDisp);
  if Length(P.Title) > 0 then PlotTitle(P, T);
end;

end.
