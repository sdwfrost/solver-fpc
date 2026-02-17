{******************************************************************************}
{*                                                                            *}
{*                               pdfplot.pas                                  *}
{*                                                                            *}
{*        Native PDF plotting using fcl-pdf (fppdf unit)                      *}
{*        Mirrors psplot.pas interface for PDF output                         *}
{*                                                                            *}
{******************************************************************************}

unit pdfplot;

{$mode objfpc}{$H+}

interface

uses Classes, SysUtils, fpPDF, TurboP, ConsoleUI;

const
  PDF_StdChrHt: TPDFFloat = 12.0;
  PDF_AvChrAsp: TPDFFloat = 0.5;
  PDF_LineWidth: TPDFFloat = 0.5;

procedure PDF_BeginPlot(const AFilename: AnsiString);
procedure PDF_PlotFrame(var P: PlotInfo);
procedure PDF_SetForPlotting(var P: PlotInfo);
procedure PDF_SetDash(styleIndex: Integer);
procedure PDF_ClearDash;
procedure PDF_PolyLine(PL: PointList);
procedure PDF_PolyMark(PL: PointList; M: MarkType);
procedure PDF_DrawLegend(var P: PlotInfo;
  nCurves: Integer; labels: array of ShortString);
procedure PDF_RestoreAfterPlot;
procedure PDF_EndPlot;

implementation

var
  PDFDoc: TPDFDocument;
  PDFPage: TPDFPage;
  PDFSect: TPDFSection;
  PDFFontIdx: Integer;
  PDFFrameLeft: TPDFFloat;
  PDFFrameBottom: TPDFFloat;
  PDFFileName: AnsiString;

{ Convert PS coordinate (1/10th point) to PDF points }
function PStoPDF(coord: Integer): TPDFFloat;
begin
  PStoPDF := coord / 10.0;
end;

{ ---------- Internal frame-drawing helpers ---------- }

procedure PDFPlotBox(var P: PlotInfo);
var
  L, B, W, H: TPDFFloat;
begin
  L := PStoPDF(P.Frame.Left);
  B := PStoPDF(P.Frame.Bottom);
  W := PStoPDF(P.Frame.Right - P.Frame.Left);
  H := PStoPDF(P.Frame.Top - P.Frame.Bottom);
  PDFPage.DrawRect(L, B, W, H, PDF_LineWidth, False, True);
end;

procedure PDFPlotTicks(var P: PlotInfo);
var
  Tn: Integer;
  FrmLenX, FrmLenY, TickLenX, TickLenY, TickDispX, TickDispY: Integer;
  X1, X2, X3, X4, Xt, Y2, Y4, Yt: Integer;
begin
  with P, Frame do
  begin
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
    for Tn := 1 to TicksY - 1 do
    begin
      Yt := Bottom + Tn * TickDispY;
      PDFPage.DrawLine(PStoPDF(X1), PStoPDF(Yt), PStoPDF(X2), PStoPDF(Yt), PDF_LineWidth);
      PDFPage.DrawLine(PStoPDF(X3), PStoPDF(Yt), PStoPDF(X4), PStoPDF(Yt), PDF_LineWidth);
    end;
    Y2 := Top - TickLenY;
    Y4 := Bottom + TickLenY;
    for Tn := 1 to TicksX do
    begin
      Xt := Left + Tn * TickDispX;
      PDFPage.DrawLine(PStoPDF(Xt), PStoPDF(Top), PStoPDF(Xt), PStoPDF(Y2), PDF_LineWidth);
      PDFPage.DrawLine(PStoPDF(Xt), PStoPDF(Bottom), PStoPDF(Xt), PStoPDF(Y4), PDF_LineWidth);
    end;
  end;
end;

procedure PDFPlotXScale(var P: PlotInfo);
var
  LabVal: Double;
  Ls: ShortString;
  XPos, YPos, TickNo, TickDisp: Integer;
  tw, xf, yf: TPDFFloat;
begin
  with P, Frame do
  begin
    TickDisp := (Right - Left) div TicksX;
    for TickNo := 0 to TicksX do
    begin
      LabVal := LabMinX + TickNo * LabIncX;
      RealToString(LabVal, 6, Ls);
      tw := Length(Ls) * PDF_AvChrAsp * PDF_StdChrHt;
      XPos := Left + TickDisp * TickNo;
      YPos := Bottom;
      xf := PStoPDF(XPos) - tw / 2.0;
      yf := PStoPDF(YPos) - 1.2 * PDF_StdChrHt;
      PDFPage.WriteText(xf, yf, Ls);
      if (TickNo = TicksX) and (Length(PowerX) > 0) then
      begin
        tw := Length(PowerX) * PDF_AvChrAsp * PDF_StdChrHt;
        yf := yf - 1.0 * PDF_StdChrHt;
        xf := PStoPDF(XPos) - tw / 2.0;
        PDFPage.WriteText(xf, yf, PowerX);
      end;
    end;
  end;
end;

procedure PDFPlotYScale(var P: PlotInfo; var yld: Integer);
var
  LabVal: Double;
  Ls: ShortString;
  YPos, TickNo, TickDisp: Integer;
  tw, chrwd, xf, yf: TPDFFloat;
begin
  with P, Frame do
  begin
    yld := 0;
    chrwd := PDF_AvChrAsp * PDF_StdChrHt;
    TickDisp := (Top - Bottom) div TicksY;
    for TickNo := 0 to TicksY do
    begin
      LabVal := LabMinY + TickNo * LabIncY;
      RealToString(LabVal, 6, Ls);
      if Length(Ls) > yld then yld := Length(Ls);
      tw := Length(Ls) * PDF_AvChrAsp * PDF_StdChrHt;
      YPos := Bottom + TickDisp * TickNo;
      xf := PStoPDF(Left) - tw - chrwd;
      yf := PStoPDF(YPos) - 0.32 * PDF_StdChrHt;
      PDFPage.WriteText(xf, yf, Ls);
      if TickNo = TicksY then
      begin
        if Length(PowerY) > yld then yld := Length(PowerY);
        tw := Length(PowerY) * PDF_AvChrAsp * PDF_StdChrHt;
        yf := yf - 1.0 * PDF_StdChrHt;
        xf := PStoPDF(Left) - tw - chrwd;
        PDFPage.WriteText(xf, yf, PowerY);
      end;
    end;
  end;
end;

procedure PDFPlotXLegend(var P: PlotInfo);
var
  xf, yf, tw: TPDFFloat;
begin
  tw := Length(P.XLegnd) * PDF_AvChrAsp * PDF_StdChrHt;
  xf := PStoPDF((P.Frame.Right + P.Frame.Left) div 2) - tw / 2.0;
  yf := PStoPDF(P.Frame.Bottom) - 3.0 * PDF_StdChrHt;
  PDFPage.WriteText(xf, yf, P.XLegnd);
end;

procedure PDFPlotYLegend(var P: PlotInfo; yld: Integer);
var
  xf, yf, tw: TPDFFloat;
begin
  tw := Length(P.YLegnd) * PDF_AvChrAsp * PDF_StdChrHt;
  xf := PStoPDF(P.Frame.Left) - (yld + 2) * PDF_AvChrAsp * PDF_StdChrHt;
  yf := PStoPDF((P.Frame.Top + P.Frame.Bottom) div 2) - tw / 2.0;
  PDFPage.WriteText(xf, yf, P.YLegnd, 90.0);
end;

procedure PDFPlotTitle(var P: PlotInfo);
var
  xf, yf, tw, fontSize: TPDFFloat;
begin
  if P.DoubleSizeTitle then
    fontSize := PDF_StdChrHt * 2.0
  else
    fontSize := PDF_StdChrHt;
  PDFPage.SetFont(PDFFontIdx, Round(fontSize));
  tw := Length(P.Title) * PDF_AvChrAsp * fontSize;
  xf := PStoPDF((P.Frame.Right + P.Frame.Left) div 2) - tw / 2.0;
  yf := PStoPDF(P.Frame.Top) + 0.8 * PDF_StdChrHt;
  PDFPage.WriteText(xf, yf, P.Title);
  { Restore normal font size }
  if P.DoubleSizeTitle then
    PDFPage.SetFont(PDFFontIdx, Round(PDF_StdChrHt));
end;

{ ---------- Marker helpers ---------- }

procedure DrawMarkerDot(xf, yf: TPDFFloat);
begin
  { Small filled circle, radius ~0.4pt }
  PDFPage.DrawEllipse(xf - 0.4, yf - 0.4, 0.8, 0.8, PDF_LineWidth, True, False);
end;

procedure DrawMarkerCross(xf, yf: TPDFFloat);
begin
  { Vertical and horizontal lines, ±3pt }
  PDFPage.DrawLine(xf, yf + 3.0, xf, yf - 3.0, PDF_LineWidth);
  PDFPage.DrawLine(xf + 3.0, yf, xf - 3.0, yf, PDF_LineWidth);
end;

procedure DrawMarkerTriangle(xf, yf: TPDFFloat);
begin
  { Triangle: top vertex at (0, +2.6), bottom-right (+2.4, -4.1+2.6=relative) }
  PDFPage.DrawLine(xf, yf + 2.6, xf + 2.4, yf - 1.5, PDF_LineWidth);
  PDFPage.DrawLine(xf + 2.4, yf - 1.5, xf - 2.4, yf - 1.5, PDF_LineWidth);
  PDFPage.DrawLine(xf - 2.4, yf - 1.5, xf, yf + 2.6, PDF_LineWidth);
end;

procedure DrawMarkerSquare(xf, yf: TPDFFloat);
begin
  { 5x5pt square centered on point }
  PDFPage.DrawRect(xf - 2.5, yf - 2.5, 5.0, 5.0, PDF_LineWidth, False, True);
end;

procedure DrawMarkerOpenCircle(xf, yf: TPDFFloat);
begin
  { Open circle, radius ~2.5pt }
  PDFPage.DrawEllipse(xf - 2.5, yf - 2.5, 5.0, 5.0, PDF_LineWidth, False, True);
end;

procedure DrawMarkerDiamond(xf, yf: TPDFFloat);
begin
  { Diamond: 4 lines, ±3pt }
  PDFPage.DrawLine(xf, yf + 3.0, xf + 3.0, yf, PDF_LineWidth);
  PDFPage.DrawLine(xf + 3.0, yf, xf, yf - 3.0, PDF_LineWidth);
  PDFPage.DrawLine(xf, yf - 3.0, xf - 3.0, yf, PDF_LineWidth);
  PDFPage.DrawLine(xf - 3.0, yf, xf, yf + 3.0, PDF_LineWidth);
end;

{ ---------- Exported procedures ---------- }

procedure PDF_BeginPlot(const AFilename: AnsiString);
begin
  PDFFileName := AFilename;
  PDFDoc := TPDFDocument.Create(nil);
  PDFDoc.Options := [poNoEmbeddedFonts];
  PDFDoc.StartDocument;
  PDFSect := PDFDoc.Sections.AddSection;
  PDFPage := PDFDoc.Pages.AddPage;
  PDFPage.PaperType := ptA4;
  PDFPage.UnitOfMeasure := uomPixels;
  PDFSect.AddPage(PDFPage);
  PDFFontIdx := PDFDoc.AddFont('Helvetica');
  PDFPage.SetFont(PDFFontIdx, Round(PDF_StdChrHt));
  PDFPage.SetColor(clBlack, True);
  PDFPage.SetColor(clBlack, False);
end;

procedure PDF_PlotFrame(var P: PlotInfo);
var
  YLegDisp: Integer;
begin
  YLegDisp := 2;
  PDFPlotBox(P);
  PDFPlotTicks(P);
  if not P.SuppressXScale then PDFPlotXScale(P);
  if not P.SuppressYScale then PDFPlotYScale(P, YLegDisp);
  if Length(P.XLegnd) > 0 then PDFPlotXLegend(P);
  if Length(P.YLegnd) > 0 then PDFPlotYLegend(P, YLegDisp);
  if Length(P.Title) > 0 then PDFPlotTitle(P);
end;

procedure PDF_SetForPlotting(var P: PlotInfo);
begin
  PDFFrameLeft := PStoPDF(P.Frame.Left);
  PDFFrameBottom := PStoPDF(P.Frame.Bottom);
end;

{ Dash pattern simulation - fpPDF 3.2.2 DrawPolyLine lacks stroke command }
const
  MaxDashSegs = 6;

type
  TDashPattern = record
    nsegs: Integer;
    lengths: array[1..MaxDashSegs] of TPDFFloat;
    total: TPDFFloat;
  end;

var
  PDFDashOn: Boolean;
  PDFDash: TDashPattern;

procedure PDF_SetDash(styleIndex: Integer);
var
  idx: Integer;
begin
  idx := ((styleIndex - 1) mod 5) + 1;
  if idx = 1 then
  begin
    PDFDashOn := False;
    Exit;
  end;
  PDFDashOn := True;
  case idx of
    2: begin { dashed: 8 on, 5 off }
         PDFDash.nsegs := 2;
         PDFDash.lengths[1] := 8.0;
         PDFDash.lengths[2] := 5.0;
         PDFDash.total := 13.0;
       end;
    3: begin { dotted: 2 on, 4 off }
         PDFDash.nsegs := 2;
         PDFDash.lengths[1] := 2.0;
         PDFDash.lengths[2] := 4.0;
         PDFDash.total := 6.0;
       end;
    4: begin { dash-dot: 8 on, 4 off, 2 on, 4 off }
         PDFDash.nsegs := 4;
         PDFDash.lengths[1] := 8.0;
         PDFDash.lengths[2] := 4.0;
         PDFDash.lengths[3] := 2.0;
         PDFDash.lengths[4] := 4.0;
         PDFDash.total := 18.0;
       end;
    5: begin { dash-dot-dot: 8 on, 3 off, 2 on, 3 off, 2 on, 3 off }
         PDFDash.nsegs := 6;
         PDFDash.lengths[1] := 8.0;
         PDFDash.lengths[2] := 3.0;
         PDFDash.lengths[3] := 2.0;
         PDFDash.lengths[4] := 3.0;
         PDFDash.lengths[5] := 2.0;
         PDFDash.lengths[6] := 3.0;
         PDFDash.total := 21.0;
       end;
  end;
end;

procedure PDF_ClearDash;
begin
  PDFDashOn := False;
end;

function DashIsOn(dist: TPDFFloat): Boolean;
var
  phase: TPDFFloat;
  seg: Integer;
  accum: TPDFFloat;
begin
  phase := dist - PDFDash.total * Int(dist / PDFDash.total);
  accum := 0;
  for seg := 1 to PDFDash.nsegs do
  begin
    accum := accum + PDFDash.lengths[seg];
    if phase < accum then
    begin
      DashIsOn := Odd(seg); { odd segments are "on", even are "off" }
      Exit;
    end;
  end;
  DashIsOn := False;
end;

procedure PDF_PolyLine(PL: PointList);
var
  PntNo: Integer;
  x1, y1, x2, y2, dx, dy, segLen, cumDist: TPDFFloat;
begin
  if PL.NoOfPoints < 2 then Exit;
  if not PDFDashOn then
  begin
    { Solid: use DrawLine for each segment }
    x1 := PDFFrameLeft + PL.ListPtr^[1].across / 10.0;
    y1 := PDFFrameBottom + PL.ListPtr^[1].down / 10.0;
    for PntNo := 2 to PL.NoOfPoints do
    begin
      x2 := PDFFrameLeft + PL.ListPtr^[PntNo].across / 10.0;
      y2 := PDFFrameBottom + PL.ListPtr^[PntNo].down / 10.0;
      PDFPage.DrawLine(x1, y1, x2, y2, PDF_LineWidth);
      x1 := x2;
      y1 := y2;
    end;
  end
  else
  begin
    { Dashed: draw only segments in "on" portions }
    cumDist := 0;
    x1 := PDFFrameLeft + PL.ListPtr^[1].across / 10.0;
    y1 := PDFFrameBottom + PL.ListPtr^[1].down / 10.0;
    for PntNo := 2 to PL.NoOfPoints do
    begin
      x2 := PDFFrameLeft + PL.ListPtr^[PntNo].across / 10.0;
      y2 := PDFFrameBottom + PL.ListPtr^[PntNo].down / 10.0;
      dx := x2 - x1;
      dy := y2 - y1;
      segLen := Sqrt(dx * dx + dy * dy);
      if DashIsOn(cumDist + segLen * 0.5) then
        PDFPage.DrawLine(x1, y1, x2, y2, PDF_LineWidth);
      cumDist := cumDist + segLen;
      x1 := x2;
      y1 := y2;
    end;
  end;
end;

procedure PDF_PolyMark(PL: PointList; M: MarkType);
var
  Pn: Integer;
  xf, yf: TPDFFloat;
begin
  for Pn := 1 to PL.NoOfPoints do
  begin
    xf := PDFFrameLeft + PL.ListPtr^[Pn].across / 10.0;
    yf := PDFFrameBottom + PL.ListPtr^[Pn].down / 10.0;
    case M of
      Dot: DrawMarkerDot(xf, yf);
      Cross: DrawMarkerCross(xf, yf);
      Triangle: DrawMarkerTriangle(xf, yf);
      Square: DrawMarkerSquare(xf, yf);
      OpenCircle: DrawMarkerOpenCircle(xf, yf);
      Diamond: DrawMarkerDiamond(xf, yf);
    end;
  end;
end;

procedure PDF_DrawLegendSample(x1, y, x2: TPDFFloat; styleIndex: Integer);
var
  idx: Integer;
  cx, segOn, segOff, segW: TPDFFloat;
begin
  idx := ((styleIndex - 1) mod 5) + 1;
  case idx of
    1: { solid }
      PDFPage.DrawLine(x1, y, x2, y, PDF_LineWidth);
    2: begin { dashed: 8 on, 5 off }
         cx := x1;
         segOn := 8.0; segOff := 5.0;
         while cx < x2 do
         begin
           segW := segOn;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + segOn + segOff;
         end;
       end;
    3: begin { dotted: 2 on, 4 off }
         cx := x1;
         segOn := 2.0; segOff := 4.0;
         while cx < x2 do
         begin
           segW := segOn;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + segOn + segOff;
         end;
       end;
    4: begin { dash-dot: 8 on, 4 off, 2 on, 4 off }
         cx := x1;
         while cx < x2 do
         begin
           segW := 8.0;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + 8.0 + 4.0;
           if cx >= x2 then Break;
           segW := 2.0;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + 2.0 + 4.0;
         end;
       end;
    5: begin { dash-dot-dot: 8 on, 3 off, 2 on, 3 off, 2 on, 3 off }
         cx := x1;
         while cx < x2 do
         begin
           segW := 8.0;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + 8.0 + 3.0;
           if cx >= x2 then Break;
           segW := 2.0;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + 2.0 + 3.0;
           if cx >= x2 then Break;
           segW := 2.0;
           if cx + segW > x2 then segW := x2 - cx;
           PDFPage.DrawLine(cx, y, cx + segW, y, PDF_LineWidth);
           cx := cx + 2.0 + 3.0;
         end;
       end;
  end;
end;

procedure PDF_DrawLegend(var P: PlotInfo;
  nCurves: Integer; labels: array of ShortString);
var
  i: Integer;
  lineY, lineX1, lineX2, textX, textY: TPDFFloat;
  sampleWidth, lineSpacing, padding: TPDFFloat;
  tw: TPDFFloat;
begin
  if nCurves < 1 then Exit;
  sampleWidth := 40.0;
  lineSpacing := 20.0;
  padding := 15.0;
  lineX2 := PStoPDF(P.Frame.Right) - padding;
  lineX1 := lineX2 - sampleWidth;
  for i := 0 to nCurves - 1 do
  begin
    lineY := PStoPDF(P.Frame.Top) - padding - i * lineSpacing;
    { Draw line sample }
    PDF_DrawLegendSample(lineX1, lineY, lineX2, i + 1);
    { Draw label text, right-justified before sample }
    if (i <= High(labels)) and (Length(labels[i]) > 0) then
    begin
      tw := Length(labels[i]) * PDF_AvChrAsp * PDF_StdChrHt;
      textX := lineX1 - 5.0 - tw;
      textY := lineY - 0.32 * PDF_StdChrHt;
      PDFPage.WriteText(textX, textY, labels[i]);
    end;
  end;
end;

procedure PDF_RestoreAfterPlot;
begin
  { No-op: no graphics state to restore in PDF mode }
end;

procedure PDF_EndPlot;
begin
  PDFDoc.SaveToFile(PDFFileName);
  PDFDoc.Free;
  PDFDoc := nil;
end;

end.
