{*****************************************************************************}
{*                               SOLVER UTILITY                              *}
{*                                  plotter                                  *}
{*                                                                           *}
{*  Command-line plot generator for MxFile, CSV, TSV, and text data         *}
{*                                                                           *}
{*  Original: WSC Gurney (X11 interactive version)                           *}
{*  FPC port: 2026 (non-interactive command-line version)                    *}
{*****************************************************************************}
program plotter;

{$mode objfpc}{$H-}

uses SysUtils, TurboP, MxFiler, ConsoleUI, psplot, pdfplot;

const
  MaxCurves = 10;
  PntsPerSeg = 4000;
  MaxDataRows = 50000;
  MaxDataCols = 100;

type
  YColArray = array[1..MaxCurves] of Integer;
  DataRow = array[1..MaxDataCols] of Double;

var
  mxname, outname, plotTitle, xLabel, yLabel: string;
  xcol: Integer;
  ycols: YColArray;
  nycols: Integer;
  startRow, endRow: Integer;
  markSym: MarkType;
  useMarks, noLines, fragment, wantPDF, hasLegend: Boolean;
  pdfname: string;
  legendLabels: array[1..MaxCurves] of string;
  nLegendLabels: Integer;
  mxf: MxFilid;
  mxRows, mxCols: LongInt;
  P: PlotInfo;
  OutF: Text;
  useTextInput: Boolean;
  textDelim: Char;
  textData: array[1..MaxDataRows] of ^DataRow;
  textRows, textCols: Integer;
  inputExt: string;

procedure DisplayUsage;
begin
  WriteLn('Usage: plotter [options] <datafile>');
  WriteLn;
  WriteLn('Supported formats: .mx (MxFile), .csv, .tsv, .tx/.txt (whitespace)');
  WriteLn;
  WriteLn('Options:');
  WriteLn('  -x <col>          X-axis column (default: 1)');
  WriteLn('  -y <col>[,c2,...] Y-axis column(s) (default: 2)');
  WriteLn('  -r <start>:<end>  Row range (default: all rows)');
  WriteLn('  -o <file>         Output file (default: plot.ps; use .pdf extension for PDF)');
  WriteLn('  -t "Title"        Plot title');
  WriteLn('  -xl "X Legend"    X-axis label');
  WriteLn('  -yl "Y Legend"    Y-axis label');
  WriteLn('  -l "S,I,R"        Legend labels (comma-separated, one per y-column)');
  WriteLn('  -m <type>         Mark type: dot,cross,triangle,square,circle,diamond');
  WriteLn('  -n                No lines (marks only; requires -m)');
  WriteLn('  -f                Fragment mode: omit PS prolog and showpage');
  WriteLn('  -pdf              Generate native PDF output (no Ghostscript needed)');
end;

function ParseMarkName(s: string): MarkType;
begin
  if s = 'dot' then ParseMarkName := Dot
  else if s = 'cross' then ParseMarkName := Cross
  else if s = 'triangle' then ParseMarkName := Triangle
  else if s = 'square' then ParseMarkName := Square
  else if s = 'circle' then ParseMarkName := OpenCircle
  else if s = 'diamond' then ParseMarkName := Diamond
  else
  begin
    WriteLn('Unknown mark type: ', s, '. Using dot.');
    ParseMarkName := Dot;
  end;
end;

procedure ParseLegendLabels(s: string);
var
  p: Integer;
begin
  nLegendLabels := 0;
  hasLegend := True;
  while Length(s) > 0 do
  begin
    p := Pos(',', s);
    if p = 0 then p := Length(s) + 1;
    if nLegendLabels < MaxCurves then
    begin
      nLegendLabels := nLegendLabels + 1;
      legendLabels[nLegendLabels] := Copy(s, 1, p - 1);
    end;
    System.Delete(s, 1, p);
  end;
end;

procedure ParseYCols(s: string);
var
  p, Ep, v: Integer;
begin
  nycols := 0;
  while Length(s) > 0 do
  begin
    p := Pos(',', s);
    if p = 0 then p := Length(s) + 1;
    if nycols < MaxCurves then
    begin
      nycols := nycols + 1;
      IntVAL(Copy(s, 1, p - 1), v, Ep);
      if Ep = 0 then
        ycols[nycols] := v
      else
        ycols[nycols] := 2;
    end;
    System.Delete(s, 1, p);
  end;
end;

procedure ParseCommandLine;
var
  an: Integer;
  temp, arg: string;
  p, Ep: Integer;
begin
  xcol := 1;
  nycols := 1;
  ycols[1] := 2;
  startRow := 0;
  endRow := 0;
  outname := 'plot.ps';
  plotTitle := '';
  xLabel := '';
  yLabel := '';
  useMarks := False;
  noLines := False;
  fragment := False;
  wantPDF := False;
  pdfname := '';
  hasLegend := False;
  nLegendLabels := 0;
  markSym := Dot;
  mxname := '';

  an := 1;
  while an <= ParamCount do
  begin
    temp := ParamStr(an);
    if (Length(temp) > 0) and (temp[1] = '-') then
    begin
      if Length(temp) < 2 then
      begin
        an := an + 1;
        Continue;
      end;
      { Handle multi-char switches first so -xl/-yl don't collide with -x/-y }
      if temp = '-pdf' then
        wantPDF := True
      else if Copy(temp, 1, 3) = '-xl' then
      begin
        if Length(temp) > 3 then
          xLabel := Copy(temp, 4, Length(temp) - 3)
        else if an < ParamCount then
        begin
          an := an + 1;
          xLabel := ParamStr(an);
        end;
      end
      else if Copy(temp, 1, 3) = '-yl' then
      begin
        if Length(temp) > 3 then
          yLabel := Copy(temp, 4, Length(temp) - 3)
        else if an < ParamCount then
        begin
          an := an + 1;
          yLabel := ParamStr(an);
        end;
      end
      else
      case temp[2] of
        'x':
        begin
          if Length(temp) > 2 then
          begin
            arg := Copy(temp, 3, Length(temp) - 2);
            IntVAL(arg, xcol, Ep);
          end
          else if an < ParamCount then
          begin
            an := an + 1;
            arg := ParamStr(an);
            IntVAL(arg, xcol, Ep);
          end;
        end;
        'y':
        begin
          if Length(temp) > 2 then
            arg := Copy(temp, 3, Length(temp) - 2)
          else if an < ParamCount then
          begin
            an := an + 1;
            arg := ParamStr(an);
          end
          else
            arg := '2';
          ParseYCols(arg);
        end;
        'r':
        begin
          if Length(temp) > 2 then
            arg := Copy(temp, 3, Length(temp) - 2)
          else if an < ParamCount then
          begin
            an := an + 1;
            arg := ParamStr(an);
          end
          else
            arg := '';
          p := Pos(':', arg);
          if p > 0 then
          begin
            IntVAL(Copy(arg, 1, p - 1), startRow, Ep);
            IntVAL(Copy(arg, p + 1, Length(arg) - p), endRow, Ep);
          end;
        end;
        'o':
        begin
          if Length(temp) > 2 then
            outname := Copy(temp, 3, Length(temp) - 2)
          else if an < ParamCount then
          begin
            an := an + 1;
            outname := ParamStr(an);
          end;
        end;
        't':
        begin
          if Length(temp) > 2 then
            plotTitle := Copy(temp, 3, Length(temp) - 2)
          else if an < ParamCount then
          begin
            an := an + 1;
            plotTitle := ParamStr(an);
          end;
        end;
        'l':
        begin
          if Length(temp) > 2 then
            arg := Copy(temp, 3, Length(temp) - 2)
          else if an < ParamCount then
          begin
            an := an + 1;
            arg := ParamStr(an);
          end
          else
            arg := '';
          ParseLegendLabels(arg);
        end;
        'n':
          noLines := True;
        'f':
          fragment := True;
        'm':
        begin
          useMarks := True;
          if Length(temp) > 2 then
            arg := Copy(temp, 3, Length(temp) - 2)
          else if an < ParamCount then
          begin
            an := an + 1;
            arg := ParamStr(an);
          end
          else
            arg := 'dot';
          markSym := ParseMarkName(arg);
        end;
      end;
    end
    else
      mxname := temp;
    an := an + 1;
  end;

  { Auto-detect .pdf extension }
  if LowerCase(ExtractFileExt(outname)) = '.pdf' then
    wantPDF := True;
  if wantPDF then
    pdfname := ChangeFileExt(outname, '.pdf');
end;

procedure LoadTextData(filename: string; delim: Char);
var
  InF: Text;
  line, field: string;
  col, p, Ep: Integer;
  val: Double;
  isWhitespace: Boolean;
  firstLine: Boolean;
  firstFieldIsNum: Boolean;
begin
  isWhitespace := (delim = ' ');
  textRows := 0;
  textCols := 0;
  firstLine := True;

  {$I-}
  Assign(InF, filename);
  Reset(InF);
  {$I+}
  if IOResult <> 0 then
  begin
    WriteLn('Error: cannot open ', filename);
    Halt(1);
  end;

  while not Eof(InF) do
  begin
    ReadLn(InF, line);
    TurboP.Trim(line);
    if Length(line) = 0 then
      Continue;

    { Header detection: if first field of first line is non-numeric, skip it }
    if firstLine then
    begin
      firstLine := False;
      if isWhitespace then
      begin
        field := '';
        p := 1;
        while (p <= Length(line)) and (line[p] <> ' ') and (line[p] <> #9) do
        begin
          field := field + line[p];
          p := p + 1;
        end;
      end
      else
      begin
        p := Pos(delim, line);
        if p = 0 then
          field := line
        else
          field := Copy(line, 1, p - 1);
      end;
      TurboP.Trim(field);
      { Strip quotes }
      if (Length(field) >= 2) and (field[1] = '"') and (field[Length(field)] = '"') then
        field := Copy(field, 2, Length(field) - 2);
      DblVAL(field, val, Ep);
      firstFieldIsNum := (Ep = 0) and (Length(field) > 0);
      if not firstFieldIsNum then
        Continue;
    end;

    if textRows >= MaxDataRows then
    begin
      WriteLn('Warning: data truncated at ', MaxDataRows, ' rows');
      Break;
    end;

    textRows := textRows + 1;
    New(textData[textRows]);
    col := 0;

    { Parse fields from line }
    while Length(line) > 0 do
    begin
      if col >= MaxDataCols then
        Break;
      col := col + 1;

      if isWhitespace then
      begin
        { Skip leading whitespace }
        while (Length(line) > 0) and ((line[1] = ' ') or (line[1] = #9)) do
          System.Delete(line, 1, 1);
        field := '';
        while (Length(line) > 0) and (line[1] <> ' ') and (line[1] <> #9) do
        begin
          field := field + line[1];
          System.Delete(line, 1, 1);
        end;
      end
      else
      begin
        p := Pos(delim, line);
        if p = 0 then
        begin
          field := line;
          line := '';
        end
        else
        begin
          field := Copy(line, 1, p - 1);
          System.Delete(line, 1, p);
        end;
      end;

      TurboP.Trim(field);
      { Strip quotes }
      if (Length(field) >= 2) and (field[1] = '"') and (field[Length(field)] = '"') then
        field := Copy(field, 2, Length(field) - 2);

      if Length(field) = 0 then
        textData[textRows]^[col] := NoEntry
      else
      begin
        DblVAL(field, val, Ep);
        if Ep = 0 then
          textData[textRows]^[col] := val
        else
          textData[textRows]^[col] := NoEntry;
      end;
    end;

    { Set column count from first data row }
    if textRows = 1 then
      textCols := col
    else
    begin
      { Fill remaining columns with NoEntry if row is short }
      while col < textCols do
      begin
        col := col + 1;
        textData[textRows]^[col] := NoEntry;
      end;
    end;
  end;

  Close(InF);
end;

procedure ReadDataValue(row, col: Integer; var val: Double);
begin
  if useTextInput then
  begin
    if (row >= 1) and (row <= textRows) and (col >= 1) and (col <= textCols) then
      val := textData[row]^[col]
    else
      val := NoEntry;
  end
  else
    ReadElement(mxf, row, col, val);
end;

procedure ScanData;
var
  rw, cn: Integer;
  xval, yval: Double;
  minx, maxx, miny, maxy: Double;
  gotData: Boolean;
begin
  minx := NoEntry;
  maxx := -NoEntry;
  miny := NoEntry;
  maxy := -NoEntry;
  gotData := False;
  for rw := startRow to endRow do
  begin
    ReadDataValue(rw, xcol, xval);
    if xval <> NoEntry then
    begin
      if xval < minx then minx := xval;
      if xval > maxx then maxx := xval;
    end;
    for cn := 1 to nycols do
    begin
      ReadDataValue(rw, ycols[cn], yval);
      if yval <> NoEntry then
      begin
        gotData := True;
        if yval < miny then miny := yval;
        if yval > maxy then maxy := yval;
      end;
    end;
  end;
  if not gotData then
  begin
    minx := 0; maxx := 1;
    miny := 0; maxy := 1;
  end;
  if minx >= maxx then maxx := minx + 1.0;
  if miny >= maxy then maxy := miny + 1.0;
  P.DataMinX := minx;
  P.DataMaxX := maxx;
  P.DataMinY := miny;
  P.DataMaxY := maxy;
  P.PlotMinX := minx;
  P.PlotMaxX := maxx;
  P.PlotMinY := miny;
  P.PlotMaxY := maxy;
end;

procedure SetupPlotInfo;
var
  FrmLenX, FrmLenY: Integer;
begin
  PS_Opt(P.PlotMaxX, P.PlotMinX, P.LabMinX, P.LabIncX, P.PowerX, P.TicksX);
  PS_Opt(P.PlotMaxY, P.PlotMinY, P.LabMinY, P.LabIncY, P.PowerY, P.TicksY);

  P.Frame.Left := PS_FrmOrigX;
  P.Frame.Right := PS_FrmOrigX + P.TicksX * (PS_FrmWd div P.TicksX);
  P.Frame.Bottom := PS_FrmOrigY;
  P.Frame.Top := PS_FrmOrigY + P.TicksY * (PS_FrmHt div P.TicksY);

  FrmLenX := P.Frame.Right - P.Frame.Left;
  FrmLenY := P.Frame.Top - P.Frame.Bottom;
  P.ScaleX := FrmLenX / (P.PlotMaxX - P.PlotMinX);
  P.ScaleY := FrmLenY / (P.PlotMinY - P.PlotMaxY);
  P.OffsetX := -P.PlotMinX * P.ScaleX;
  P.OffsetY := P.PlotMinY * P.ScaleY;

  P.Title := plotTitle;
  P.XLegnd := xLabel;
  P.YLegnd := yLabel;
  P.SuppressXScale := False;
  P.SuppressYScale := False;
  P.DoubleSizeTitle := False;
end;

procedure WritePsProlog(var T: Text);
begin
  WriteLn(T, '%!PS-Adobe-2.0 EPSF-2.0');
  WriteLn(T, '%%BoundingBox: 0 0 595 842');
  WriteLn(T);
  WriteLn(T, '%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%');
  WriteLn(T, '%                                PsPlot.eps                                  %');
  WriteLn(T, '%             initialisation file for encapsulated postscript                %');
  WriteLn(T, '%  Author: WSC Gurney                                 Last Update: 24/11/93  %');
  WriteLn(T, '%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%');
  WriteLn(T);
  WriteLn(T, '/chrht {120} def');
  WriteLn(T);
  WriteLn(T, '/chrwd { (a) stringwidth pop } def');
  WriteLn(T);
  WriteLn(T, '/SetChrSize');
  WriteLn(T, '{/Times-Roman findfont');
  WriteLn(T, '  chrht scalefont');
  WriteLn(T, '  setfont} def');
  WriteLn(T);
  WriteLn(T, '/pch                 %stk: (string) x y');
  WriteLn(T, '{ moveto             %stk: (string)');
  WriteLn(T, '  dup                %stk: (string) (string)');
  WriteLn(T, '  stringwidth        %stk: (string) Wx Wy');
  WriteLn(T, '  pop                %stk: (string) Wx');
  WriteLn(T, '  2 div neg          %stk: (string) -Wx/2');
  WriteLn(T, '  0 rmoveto          %stk: (string)');
  WriteLn(T, '  show } def');
  WriteLn(T);
  WriteLn(T, '/pcby                %stk: (string) x y');
  WriteLn(T, '{ moveto');
  WriteLn(T, '  dup');
  WriteLn(T, '  stringwidth');
  WriteLn(T, '  pop');
  WriteLn(T, '  2 div neg');
  WriteLn(T, '  1.2 chrht mul neg');
  WriteLn(T, '  rmoveto');
  WriteLn(T, '  show } def');
  WriteLn(T);
  WriteLn(T, '/pcv                 %stk: (string) x y');
  WriteLn(T, '{ moveto');
  WriteLn(T, '  dup');
  WriteLn(T, '  stringwidth');
  WriteLn(T, '  pop');
  WriteLn(T, '  2 div neg');
  WriteLn(T, '  0 exch');
  WriteLn(T, '  rmoveto');
  WriteLn(T, '  gsave');
  WriteLn(T, '  90 rotate');
  WriteLn(T, '  show');
  WriteLn(T, '  grestore} def');
  WriteLn(T);
  WriteLn(T, '/prj                 %stk: (string) x y');
  WriteLn(T, '{ moveto');
  WriteLn(T, '  dup');
  WriteLn(T, '  stringwidth');
  WriteLn(T, '  pop');
  WriteLn(T, '  chrwd');
  WriteLn(T, '  add neg');
  WriteLn(T, '  chrht 0.32');
  WriteLn(T, '  mul neg');
  WriteLn(T, '  rmoveto');
  WriteLn(T, '  show } def');
  WriteLn(T);
  WriteLn(T, '/boxpath             %stk: Height,Width,Left,Bottom');
  WriteLn(T, '{ newpath');
  WriteLn(T, '    moveto');
  WriteLn(T, '    dup');
  WriteLn(T, '    0 rlineto');
  WriteLn(T, '    exch');
  WriteLn(T, '    0 exch');
  WriteLn(T, '    rlineto');
  WriteLn(T, '    neg');
  WriteLn(T, '    0 rlineto');
  WriteLn(T, '  closepath } def');
  WriteLn(T);
  WriteLn(T, '/frm    {boxpath stroke}def');
  WriteLn(T, '/clpfrm {boxpath clip}def');
  WriteLn(T);
  WriteLn(T, '/smk                 %stk:  x y');
  WriteLn(T, '{ newpath');
  WriteLn(T, '    moveto');
  WriteLn(T, '    -25 -25 rmoveto');
  WriteLn(T, '     50  0  rlineto');
  WriteLn(T, '     0   50 rlineto');
  WriteLn(T, '    -50  0  rlineto');
  WriteLn(T, '  closepath');
  WriteLn(T, '  stroke} def');
  WriteLn(T);
  WriteLn(T, '/tmk                %stk: x y');
  WriteLn(T, '{ newpath');
  WriteLn(T, '    moveto');
  WriteLn(T, '    0   26 rmoveto');
  WriteLn(T, '    24 -41 rlineto');
  WriteLn(T, '   -48  0  rlineto');
  WriteLn(T, '  closepath');
  WriteLn(T, '  stroke }def');
  WriteLn(T);
  WriteLn(T, '/xmk                %stk x y');
  WriteLn(T, '{ newpath');
  WriteLn(T, '     moveto');
  WriteLn(T, '     0   30 rmoveto');
  WriteLn(T, '     0  -60 rlineto');
  WriteLn(T, '     30  30 rmoveto');
  WriteLn(T, '    -60  0  rlineto');
  WriteLn(T, '  stroke } def');
  WriteLn(T);
  WriteLn(T, '/cmk');
  WriteLn(T, '{ newpath           %stk x y');
  WriteLn(T, '    25 0 360 arc');
  WriteLn(T, '  stroke}def');
  WriteLn(T);
  WriteLn(T, '/dmk                %stk: x y');
  WriteLn(T, '{  newpath');
  WriteLn(T, '      moveto');
  WriteLn(T, '      0   30 rmoveto');
  WriteLn(T, '      30 -30 rlineto');
  WriteLn(T, '     -30 -30 rlineto');
  WriteLn(T, '     -30  30 rlineto');
  WriteLn(T, '      closepath');
  WriteLn(T, '    stroke} def');
  WriteLn(T);
  WriteLn(T, '/fmk');
  WriteLn(T, '{ newpath           %stk x y');
  WriteLn(T, '    25 0 360 arc');
  WriteLn(T, '  fill}def');
  WriteLn(T);
  WriteLn(T, '/pmk');
  WriteLn(T, '{ newpath           %stk x y');
  WriteLn(T, '    4 0 360 arc');
  WriteLn(T, '  fill}def');
  WriteLn(T);
  WriteLn(T, '0.1 0.1 scale');
  WriteLn(T, 'SetChrSize');
  WriteLn(T, '5 setlinewidth');
  WriteLn(T, 'gsave');
  WriteLn(T);
end;

procedure PlotCurves;
var
  cdata: DataList;
  pnts: PointList;
  DataVals: array[1..PntsPerSeg] of DataPoint;
  PntVals: array[1..PntsPerSeg] of ScreenPoint;
  cn, frow: Integer;
  tx, ty: Double;
  Started, TrailingGap: Boolean;
begin
  cdata.ListPtr := @DataVals;
  pnts.ListPtr := @PntVals;
  for cn := 1 to nycols do
  begin
    if nycols > 1 then
      PS_SetDash(cn, OutF);
    frow := startRow;
    cdata.NoOfValues := 0;
    while frow <= endRow do
    begin
      Started := False;
      TrailingGap := False;
      while (cdata.NoOfValues < PntsPerSeg) and (frow <= endRow)
            and (not TrailingGap) do
      begin
        ReadDataValue(frow, xcol, tx);
        ReadDataValue(frow, ycols[cn], ty);
        frow := frow + 1;
        if (tx <> NoEntry) and (ty <> NoEntry) then
        begin
          Started := True;
          cdata.NoOfValues := cdata.NoOfValues + 1;
          DataVals[cdata.NoOfValues].X := tx;
          DataVals[cdata.NoOfValues].Y := ty;
        end
        else
          TrailingGap := Started;
      end;
      if (frow < (endRow + 1)) and (not TrailingGap) then
        frow := frow - 1;
      ListMap(cdata, pnts, P);
      if (not noLines) and (pnts.NoOfPoints > 1) then
        PS_PolyLine(pnts, OutF);
      if useMarks and (pnts.NoOfPoints > 0) then
        PS_PolyMark(pnts, markSym, OutF);
      cdata.NoOfValues := 0;
    end;
  end;
  if nycols > 1 then
    PS_ClearDash(OutF);
end;

procedure PlotCurvesPDF;
var
  cdata: DataList;
  pnts: PointList;
  DataVals: array[1..PntsPerSeg] of DataPoint;
  PntVals: array[1..PntsPerSeg] of ScreenPoint;
  cn, frow: Integer;
  tx, ty: Double;
  Started, TrailingGap: Boolean;
begin
  cdata.ListPtr := @DataVals;
  pnts.ListPtr := @PntVals;
  for cn := 1 to nycols do
  begin
    if nycols > 1 then
      PDF_SetDash(cn);
    frow := startRow;
    cdata.NoOfValues := 0;
    while frow <= endRow do
    begin
      Started := False;
      TrailingGap := False;
      while (cdata.NoOfValues < PntsPerSeg) and (frow <= endRow)
            and (not TrailingGap) do
      begin
        ReadDataValue(frow, xcol, tx);
        ReadDataValue(frow, ycols[cn], ty);
        frow := frow + 1;
        if (tx <> NoEntry) and (ty <> NoEntry) then
        begin
          Started := True;
          cdata.NoOfValues := cdata.NoOfValues + 1;
          DataVals[cdata.NoOfValues].X := tx;
          DataVals[cdata.NoOfValues].Y := ty;
        end
        else
          TrailingGap := Started;
      end;
      if (frow < (endRow + 1)) and (not TrailingGap) then
        frow := frow - 1;
      ListMap(cdata, pnts, P);
      if (not noLines) and (pnts.NoOfPoints > 1) then
        PDF_PolyLine(pnts);
      if useMarks and (pnts.NoOfPoints > 0) then
        PDF_PolyMark(pnts, markSym);
      cdata.NoOfValues := 0;
    end;
  end;
  if nycols > 1 then
    PDF_ClearDash;
end;

{****************************************************************************}
{*                               Main Program                               *}
{****************************************************************************}

begin
  ParseCommandLine;

  if (mxname = '') or (ParamCount < 1) then
  begin
    DisplayUsage;
    Halt(1);
  end;

  { Detect input format by file extension }
  useTextInput := False;
  textDelim := ',';
  inputExt := LowerCase(ExtractFileExt(mxname));
  if inputExt = '.csv' then
  begin
    useTextInput := True;
    textDelim := ',';
  end
  else if inputExt = '.tsv' then
  begin
    useTextInput := True;
    textDelim := #9;
  end
  else if (inputExt = '.tx') or (inputExt = '.txt') then
  begin
    useTextInput := True;
    textDelim := ' ';
  end;

  if useTextInput then
  begin
    LoadTextData(mxname, textDelim);
    mxRows := textRows;
    mxCols := textCols;
    if (mxRows = 0) or (mxCols = 0) then
    begin
      WriteLn('Error: ', mxname, ' is empty or has no numeric data');
      Halt(1);
    end;
  end
  else
  begin
    OpenMX(mxf, mxname, mxRows, mxCols);
    if MxResult <> 0 then
    begin
      WriteLn('Error: cannot open ', mxname);
      Halt(1);
    end;
    if (mxRows = 0) or (mxCols = 0) then
    begin
      WriteLn('Error: ', mxname, ' is empty');
      CloseMX(mxf);
      Halt(1);
    end;
  end;

  if startRow < 1 then startRow := 1;
  if (endRow < 1) or (endRow > mxRows) then endRow := mxRows;
  if xcol < 1 then xcol := 1;
  if xcol > mxCols then xcol := mxCols;

  WriteLn('plotter: ', mxname, ' (', mxRows, ' rows, ', mxCols, ' cols)');

  ScanData;
  SetupPlotInfo;

  if wantPDF and fragment then
  begin
    WriteLn('plotter: warning: -pdf ignored in fragment mode (fragments are not valid standalone PS)');
    wantPDF := False;
  end;

  if wantPDF and not fragment then
  begin
    { Native PDF output path }
    PDF_BeginPlot(pdfname);
    PDF_PlotFrame(P);
    PDF_SetForPlotting(P);
    PlotCurvesPDF;
    PDF_RestoreAfterPlot;
    if hasLegend then
    begin
      PDF_DrawLegend(P, nycols, legendLabels);
    end;
    PDF_EndPlot;
    if not useTextInput then
      CloseMX(mxf);
    WriteLn('plotter: output written to ', pdfname);
  end
  else
  begin
    { PostScript output path }
    {$I-}
    Assign(OutF, outname);
    Rewrite(OutF);
    {$I+}
    if IOResult <> 0 then
    begin
      WriteLn('Error: cannot create ', outname);
      if not useTextInput then
        CloseMX(mxf);
      Halt(1);
    end;

    if not fragment then
      WritePsProlog(OutF);

    PS_PlotFrame(P, OutF);
    PS_SetForPlotting(P, OutF);
    PlotCurves;
    PS_RestoreAfterPlot(OutF);
    if hasLegend then
    begin
      PS_DrawLegend(P, OutF, nycols, legendLabels);
    end;

    if not fragment then
      WriteLn(OutF, 'showpage');

    Close(OutF);
    if not useTextInput then
      CloseMX(mxf);
    WriteLn('plotter: output written to ', outname);
  end;
end.
