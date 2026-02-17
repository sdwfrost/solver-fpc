{****************************************************************************}
{*                                                                          *}
{*                               SOLVCOM.INC                                *}
{*                                                                          *}
{*      Procedures and Functions common to all SOLVER variants              *}
{*      Console-mode port for Free Pascal                                   *}
{*                                                                          *}
{*  Original Author: WSC Gurney                                              *}
{*  Ported to Free Pascal: 2026                                             *}
{*                                                                          *}
{****************************************************************************}

const
  BannerFontName = 'BANNERFONT';
  MaxColor = 7;
  Color1 = 'White';
  Color2 = 'Cyan';
  Color3 = 'Magenta';
  Color4 = 'Green';
  Color5 = 'Red';
  Color6 = 'Yellow';

  OpWinTop = 100;
  OpWinLeft = 100;
  OpWinWidth = 800;
  OpWinHeight = 600;

  FrmHeight = 0.7;
  FrmWidth = 0.8;
  FrmBotMarg = 0.1;
  FrmLeftMarg = 0.15;

  Lm_Ch = 2.0;
  Col_Dsp_Ch = 27.0;
  Lo_Q_Ht_Ch = 5.0;
  Rpt_Dsp_Ch = 0.8;
  Cnt_Dsp_Ch = 3.7;
  Line_Ht_Ch = 1.5;

  Coeff_St_Ln = 12;

  IntrMsg = 'Hit any key to interrupt at next output';
  QuitMsg = 'Press "q" to quit SOLVER';

type
  PalArray = array[0..MaxColor] of ColorID;

var
  RptStr, AlarmStr, CntMsg: string;
  NrmChrHt, BnrChrHt, NrmChrWd, ColDspX, WinCenX: Integer;
  LmX, CntX, RptX, CntY, LqY, RptY, IntrY, LineHt: Integer;
  BannerFont: Pointer;
  Palette: PalArray;
  RingBufferAllocated: Boolean;

procedure SET_NULL_STATE(var S: SVEC);
var
  i: Integer;
begin
  for i := 1 to NoofStaVar do
    S[i] := NoEntry;
end;

procedure InitSolver;
var
  Cdm: DispType;
  Cn: Integer;
begin
  CntMsg := 'Continue integrating ';
  StartDisplay;
  CurWinName := 'SOLVER Rev ' + Version;
  LoadFont(BannerFontName, BannerFont);
  OpenWindow(OpWin, OpWinLeft, OpWinTop, OpWinWidth, OpWinHeight);

  Palette[0] := OpWin.Bgd;
  for Cn := 1 to MaxColor do
    Palette[Cn] := OpWin.Fgd;

  OpWin.NullStart := True;
  AlarmStr := '';
  RptStr := '';
  MfileName := '';
  TfileName := '';
  FileRow := 0;
  RingBufferAllocated := False;
  Time := 0.0;

  NrmChrHt := TextHeight('ABCDEFGHIJKLMNOPQRSTUVWXYZ', OpWin);
  NrmChrWd := TextWidth(' ', OpWin);
  BnrChrHt := 0;
  LmX := Round(Lm_Ch * NrmChrWd);
  RptX := LmX;
  CntX := LmX;
  ColDspX := Round(Col_Dsp_Ch * NrmChrWd);
  WinCenX := OpWin.MaxWidth div 2;
  LqY := OpWin.MaxHeight - Round(Lo_Q_Ht_Ch * NrmChrHt);
  RptY := Round(Rpt_Dsp_Ch * NrmChrHt);
  CntY := Round(Cnt_Dsp_Ch * NrmChrHt);
  LineHt := Round(NrmChrHt * Line_Ht_Ch);
  for Cdm := TimePlot to VectorPlot do
    NoScales[Cdm] := True;
  with CalParams do
  begin
    OpInt := 1;
    DispMode := TimePlot;
  end;
end;

procedure Abort(m: string);
var
  Os, NS: string;
begin
  RealToString(Time, 6, NS);
  Os := 'ABORTED: ' + m;
  WriteLn;
  WriteLn;
  WriteLn(' SOLVER : aborted at t= ', NS, ' : ', m);
  if mopen then
  begin
    CloseMX(mxf);
    IntegerToString(FileRow, Os);
    Write('         ', Os, ' rows --> ', MfileName);
  end;
  WriteLn;
  WriteLn;
  Halt(1);
end;

procedure SaveState(var W: WinRec; var B: WinSetRec);
begin
  B.Mfill := W.MsgFillColor;
  B.Mtxt := W.MsgTxtColor;
  B.Mbdr := W.MsgBdrColor;
  B.Dfill := W.DataFillColor;
  B.CntMs := W.CenterMessages;
  B.BxMs := W.BoxMessages;
  B.EoE := W.EraseOnExit;
  B.NulSt := W.NullStart;
  DisableClipping(W);
end;

procedure RestoreState(var W: WinRec; var B: WinSetRec);
begin
  W.MsgFillColor := B.Mfill;
  W.MsgTxtColor := B.Mtxt;
  W.MsgBdrColor := B.Mbdr;
  W.DataFillColor := B.Dfill;
  W.CenterMessages := B.CntMs;
  W.BoxMessages := B.BxMs;
  W.EraseOnExit := B.EoE;
  W.NullStart := B.NulSt;
  RestoreClipping(W);
end;

procedure GetNewStopTime(var tmx: Double; tmn, ti: Double; op: Integer);
var
  OK, OldNullStart: Boolean;
begin
  OldNullStart := OpWin.NullStart;
  OpWin.NullStart := True;
  repeat
    GetReal(OpWin, tmx, 6, 'Next halt at t = ', RptX, RptY);
    OK := (tmx > tmn + op * ti);
    if not OK then ConsoleUI.Beep;
  until OK;
  tmx := tmx - 0.5 * ti;
  OpWin.NullStart := OldNullStart;
end;

function CheckOverWrite(X, Y: Integer): Boolean;
var
  Ok: Boolean;
  B: WinSetRec;
begin
  if BatchMode then
  begin
    CheckOverWrite := True;
    Exit;
  end;
  SaveState(OpWin, B);
  OpWin.NullStart := True;
  ConsoleUI.Beep;
  OpWin.CenterMessages := False;
  OpWin.BoxMessages := True;
  OpWin.EraseOnExit := True;
  GetBoolean(OpWin, Ok, 'WARNING: File exists! Overwrite it ', X, Y);
  RestoreState(OpWin, B);
  CheckOverWrite := Ok;
end;

procedure OpenResultsFile(var mf: string; var mfo: Boolean);
var
  Em, Os: string;
  ONS, nullresponse, okay: Boolean;
begin
  Em := 'FILENAME ERROR: file is NOT opened !';
  ONS := OpWin.NullStart;
  WriteLn;
  WriteLn('OUTPUT FILENAMES');
  WriteLn;
  repeat
    repeat
      OpWin.CenterMessages := False;
      OpWin.BoxMessages := False;
      OpWin.EraseOnExit := False;
      GetString(OpWin, mf, 70, 'Results --> ', LmX, 0);
      nullresponse := (Length(mf) = 0);
      if (Pos('.mx', mf) = 0) and not nullresponse then
        mf := mf + '.mx';
      if TurboP.FileExists(mf) then
        okay := CheckOverWrite(RptX, LqY)
      else
        okay := True;
      OpWin.NullStart := False;
    until okay;

    if nullresponse then
    begin
      mfo := False;
      WriteLn('Results --> nowhere');
    end
    else
    begin
      NewMX(mxf, mf, NoofOptVar + 1);
      mfo := (MxResult = 0);
      if mfo then
        WriteLn('Results --> ', mf)
      else
      begin
        ConsoleUI.Beep;
        WriteLn(Em);
      end;
    end;
  until mfo or nullresponse;
  OpWin.NullStart := ONS;
end;

procedure OpenParamFile(var tf: string; var tfo: Boolean);
var
  Em, Os: string;
  ONS, Okay, NullResponse: Boolean;
begin
  Em := 'FILENAME ERROR: file is NOT opened !';
  ONS := OpWin.NullStart;
  OpWin.NullStart := False;
  repeat
    repeat
      OpWin.CenterMessages := False;
      OpWin.BoxMessages := False;
      OpWin.EraseOnExit := False;
      GetString(OpWin, tf, 70, 'Params ---> ', LmX, 0);
      NullResponse := (Length(tf) = 0);
      if tf = 'stdout' then
        Okay := True
      else if TurboP.FileExists(tf) then
        Okay := CheckOverWrite(RptX, LqY)
      else
        Okay := True;
    until Okay;

    if NullResponse then
    begin
      tfo := False;
      WriteLn('Params ---> nowhere');
    end
    else
    begin
      if tf = 'stdout' then
      begin
        tfo := False;
        WriteLn('SORRY - stdout not implemented');
      end
      else
      begin
        {$I-}
        Assign(txf, tf);
        Rewrite(txf);
        {$I+}
        tfo := (IOResult = 0);
        if tfo then
          WriteLn('Params ---> ', tf)
        else
        begin
          ConsoleUI.Beep;
          WriteLn(Em);
        end;
      end;
    end;
  until tfo or NullResponse;
  OpWin.NullStart := ONS;
end;

procedure GETCOEFFS(var ca: CVEC);
var
  Cn: Integer;
  PS: string;
  B: WinSetRec;
begin
  SaveState(OpWin, B);
  WriteLn;
  WriteLn('COEFFICIENTS');
  WriteLn;
  with OpWin do
  begin
    EraseOnExit := False;
    for Cn := 1 to NoofCoeffs do
    begin
      IntegerToString(Cn, PS);
      PS := 'C[' + PS;
      if Cn < 10 then
        PS := PS + ']  = '
      else
        PS := PS + '] = ';
      GetReal(OpWin, ca[Cn], 6, PS, 0, 0);
    end;
  end;
  RestoreState(OpWin, B);
end;

procedure FILEOUT(var t: Double; var m: MPAD; var rw: LongInt);
var
  ovn: Integer;
  diag: string;
begin
  diag := 'Unsuccessful attempt to write to O/P file !';
  WriteElement(mxf, rw, 1, t);
  if (MxResult <> 0) then Abort(diag);
  for ovn := 1 to NoofOptVar do
  begin
    WriteElement(mxf, rw, ovn + 1, m.opt[ovn]);
    if (MxResult <> 0) then Abort(diag);
  end;
  rw := rw + 1;
end;

function FiniteSeg(X1, Y1, X2, Y2: Integer): Boolean;
begin
  FiniteSeg := ((X1 <> X2) or (Y1 <> Y2));
end;

procedure DISPLAY_INITIAL_STATE(var IS_: SVEC; T: SVEC);
var
  cn, ocn: Integer;
  PS: string;
  B: WinSetRec;
begin
  SaveState(OpWin, B);
  with OpWin do
  begin
    EraseOnExit := False;
    ocn := 0;
    for cn := 1 to NoofStaVar do
      if T[cn] = NoEntry then
      begin
        ocn := ocn + 1;
        if ocn = 1 then
        begin
          WriteLn;
          WriteLn('INITIAL STATE');
          WriteLn;
        end;
        IntegerToString(cn, PS);
        PS := 'S[' + PS;
        if cn < 10 then
          PS := PS + ']  = '
        else
          PS := PS + '] = ';
        GetReal(OpWin, IS_[cn], 6, PS, 0, 0);
      end
      else
        IS_[cn] := T[cn];
  end;
  RestoreState(OpWin, B);
end;

procedure WriteTime(t: Double; var P: PlotInfo; var C: CREC);
begin
  { no-op in console mode - time is shown via REPORT }
end;

procedure PLOTOUT(var C: CREC; var t: Double; var Mo: MPAD; S: SVEC;
  var Lp: PntVec; PltInf: PlotInfo);
var
  Pl: PointList;
  Dl: DataList;
  P_: PntVec;
  D: DtaVec;
  i: Integer;
begin
  if C.DispMode = VectorPlot then
  begin
    Pl.ListPtr := @P_.S;
    Dl.ListPtr := @D.S;
  end
  else
  begin
    Pl.ListPtr := @P_.M;
    Dl.ListPtr := @D.M;
  end;
  case C.DispMode of
    TimePlot:
    begin
      Dl.NoOfValues := NoofPltVar;
      for i := 1 to NoofPltVar do
      begin
        D.M[i].X := t;
        D.M[i].Y := Mo.plt[i];
      end;
    end;
    PhasePlot:
    begin
      Dl.NoOfValues := NoofPltVar div 2;
      if Dl.NoOfValues = 0 then
        Abort('Phase plot with one component !')
      else
        for i := 1 to Dl.NoOfValues do
        begin
          D.M[i].X := Mo.plt[2 * i - 1];
          D.M[i].Y := Mo.plt[2 * i];
        end;
    end;
    VectorPlot:
    begin
      Dl.NoOfValues := C.VmImx - C.VmImn + 1;
      for i := 1 to Dl.NoOfValues do
      begin
        D.S[i].X := C.VmImn + i - 1;
        D.S[i].Y := S[C.VmImn + i - 1];
      end;
    end;
  end;
  Pl.NoOfPoints := Dl.NoOfValues;
  ListMap(Dl, Pl, PltInf);
  { no graphical output in console mode }
  Lp := P_;
end;

procedure REPORT(t: Double; r: LongInt; mfn: string);
var
  Os, Ns, Ts: string;
begin
  IntegerToString(r, Ns);
  RealToString(t, 6, Ts);
  Os := 'CALC. HALTED at t = ' + Ts;
  if topen then
    WriteLn(txf, ' to t = ', Ts);
  if mopen then
  begin
    Os := Os + ':  ' + Ns + ' rows in ' + mfn + '.';
    if topen then
      WriteLn(txf, '      ', Ns, ' rows stored in ', mfn, '.');
  end;
  if topen then WriteLn(txf);
  WriteLn(Os);
  RptStr := Os;
end;

procedure CHANGEMXFILE(var Mfn: string; var frw: LongInt; var Mop: Boolean);
var
  em, OldMfn, NewMfn: string;
  B: WinSetRec;
  OvrWrt: Boolean;
begin
  SaveState(OpWin, B);
  em := 'FILENAME ERROR: file not opened !';
  OldMfn := Mfn;
  NewMfn := Mfn;
  repeat
    GetString(OpWin, NewMfn, 70, 'Results --> ', RptX, RptY);
    if (Length(NewMfn) = 0) or (NewMfn <> OldMfn) then
    begin
      if Mop then CloseMX(mxf);
      Mop := False;
      frw := 1;
      if (Pos('.mx', NewMfn) = 0) and (Length(NewMfn) > 0) then
        NewMfn := NewMfn + '.mx';
      if Length(NewMfn) = 0 then
        OvrWrt := False
      else if not TurboP.FileExists(NewMfn) then
        OvrWrt := True
      else
        OvrWrt := CheckOverWrite(CntX, CntY);
      if OvrWrt then
      begin
        NewMX(mxf, NewMfn, NoofOptVar + 1);
        Mop := (MxResult = 0);
        if not Mop then
        begin
          WriteLn(em);
          ConsoleUI.Beep;
        end;
      end;
    end;
  until Mop or (Length(NewMfn) = 0);
  RestoreState(OpWin, B);
  Mfn := NewMfn;
end;

procedure GetPlotType(var C: CREC);
var
  OS: string;
  Ch: Char;
begin
  case C.DispMode of
    TimePlot: Ch := 'T';
    PhasePlot: Ch := 'P';
    VectorPlot: Ch := 'V';
  end;
  OS := 'DISPLAY MODE: T)imeplot, P)haseplot, V)ectorplot ';
  OpWin.GoodChar := ['T', 't', 'P', 'p', 'V', 'v'];
  GetChar(OpWin, Ch, OS, RptX, RptY);
  case Ch of
    'T', 't': C.DispMode := TimePlot;
    'P', 'p': C.DispMode := PhasePlot;
    'V', 'v': C.DispMode := VectorPlot;
  end;
  if NoScales[C.DispMode] then OpWin.NullStart := True;
  if C.DispMode = VectorPlot then
    GetBoolean(OpWin, C.EraseLastDist,
      'Erase each distribution plot before drawing next one ', RptX, RptY);
end;

procedure GetOrdinateScale(var P: PlotInfo; var C: CREC; X1, X2, RY, dY: Integer);
var
  Cm: DispType;
begin
  Cm := C.DispMode;
  WriteLn('PLOT ORDINATE RANGE :');
  if NoScales[Cm] then OpWin.NullStart := True;
  repeat
    GetReal(OpWin, C.Ymn[Cm], 6, 'min = ', X1, RY + dY);
    GetReal(OpWin, C.Ymx[Cm], 6, 'max = ', X2, RY + dY);
    if C.Ymx[Cm] <= C.Ymn[Cm] then ConsoleUI.Beep;
    OpWin.NullStart := False;
  until C.Ymn[Cm] < C.Ymx[Cm];
  P.DataMinY := C.Ymn[Cm];
  P.DataMaxY := C.Ymx[Cm];
end;

procedure GetAxisSpecs(var P: PlotInfo; var C: CREC);
var
  OK: Boolean;
  Cm: DispType;
  B: WinSetRec;
  dY: Integer;
begin
  SaveState(OpWin, B);
  Cm := C.DispMode;
  dY := Round(0.65 * NrmChrHt);
  case Cm of
    TimePlot:
    begin
      GetOrdinateScale(P, C, 0, 0, RptY, dY);
      P.DataMinX := C.tmin;
      P.DataMaxX := C.tmax;
    end;
    PhasePlot:
    begin
      if NoScales[Cm] then OpWin.NullStart := True;
      WriteLn('PLOT ABSCISSA RANGE :');
      repeat
        GetReal(OpWin, C.Xmn[Cm], 6, 'min = ', 0, 0);
        GetReal(OpWin, C.Xmx[Cm], 6, 'max = ', 0, 0);
        if C.Xmx[Cm] <= C.Xmn[Cm] then ConsoleUI.Beep;
        OpWin.NullStart := False;
      until C.Xmn[Cm] < C.Xmx[Cm];
      P.DataMinX := C.Xmn[Cm];
      P.DataMaxX := C.Xmx[Cm];
      GetOrdinateScale(P, C, 0, 0, CntY, dY);
    end;
    VectorPlot:
    begin
      if NoScales[Cm] then OpWin.NullStart := True;
      WriteLn('VECTOR INDEX RANGE  :');
      repeat
        GetInteger(OpWin, C.VmImn, 6, 'min = ', 0, 0);
        OK := (C.VmImn > 0) and (C.VmImn < NoofStaVar);
        if not OK then ConsoleUI.Beep;
        OpWin.NullStart := False;
      until OK;
      if NoScales[Cm] then OpWin.NullStart := True;
      repeat
        GetInteger(OpWin, C.VmImx, 6, 'max = ', 0, 0);
        OK := (C.VmImx >= C.VmImn) and (C.VmImx <= NoofStaVar);
        if not OK then ConsoleUI.Beep;
        OpWin.NullStart := False;
      until OK;
      if C.VmImn > C.VmImx then
        P.DataMinX := C.VmImn
      else
        P.DataMinX := C.VmImn - 1;
      P.DataMaxX := C.VmImx;
      GetOrdinateScale(P, C, 0, 0, CntY, dY);
    end;
  end;
  RestoreState(OpWin, B);
  NoScales[Cm] := False;
end;

procedure MakeFrame(var P: PlotInfo; var C: CREC);
begin
  GetPlotType(C);
  GetAxisSpecs(P, C);
  DefineFrame(FrmHeight, FrmWidth, FrmBotMarg, FrmLeftMarg, OpWin, P);
  SetScales(P.DataMinX, P.DataMaxX, P.DataMinY, P.DataMaxY, P);
  IntrY := P.Frame.Top - Round(5.0 * NrmChrHt);
  case C.DispMode of
    TimePlot:
    begin
      SetMainTitle('CALCULATION RESULTS', P);
      SetXLegend('time', P);
      SetYLegend('Output', P);
    end;
    PhasePlot:
    begin
      SetMainTitle('PHASE PLOT', P);
      SetXLegend('Odd Components', P);
      SetYLegend('Even Components', P);
    end;
    VectorPlot:
    begin
      SetMainTitle('STATE VECTOR AT TIME --->', P);
      P.DoubleSizeTitle := False;
      SetXLegend('State Vector Index', P);
      SetYLegend('Value', P);
    end;
  end;
  CurDispMode := C.DispMode;
  DrawFrame(P);
  SetForDrawing(P);
end;

procedure FstPlt(C: CREC; var P: PntVec; Mo: MPAD; S: SVEC;
  t: Double; Pi: PlotInfo);
var
  i: Integer;
  D: DtaVec;
  Pl: PointList;
  Dl: DataList;
begin
  if C.DispMode = VectorPlot then
  begin
    Pl.ListPtr := @P.S;
    Dl.ListPtr := @D.S;
  end
  else
  begin
    Pl.ListPtr := @P.M;
    Dl.ListPtr := @D.M;
  end;
  case C.DispMode of
    TimePlot:
    begin
      Dl.NoOfValues := NoofPltVar;
      for i := 1 to NoofPltVar do
      begin
        D.M[i].X := t;
        D.M[i].Y := Mo.plt[i];
      end;
    end;
    PhasePlot:
    begin
      Dl.NoOfValues := NoofPltVar div 2;
      if Dl.NoOfValues = 0 then
        Abort('Phase plot with one component !')
      else
        for i := 1 to Dl.NoOfValues do
        begin
          D.M[i].X := Mo.plt[2 * i - 1];
          D.M[i].Y := Mo.plt[2 * i];
        end;
    end;
    VectorPlot:
    begin
      Dl.NoOfValues := C.VmImx - C.VmImn + 1;
      for i := 1 to Dl.NoOfValues do
      begin
        D.S[i].X := C.VmImn + i - 1;
        D.S[i].Y := S[C.VmImn + i - 1];
      end;
    end;
  end;
  Pl.NoOfPoints := Dl.NoOfValues;
  ListMap(Dl, Pl, Pi);
  { no graphical output in console mode }
end;
