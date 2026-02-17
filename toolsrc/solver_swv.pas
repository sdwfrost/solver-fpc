{****************************************************************************}
{*                                                                          *}
{*                        Program Template SOLVER                           *}
{*                     Switching Function Variant                           *}
{*                                                                          *}
{*   Solves User-Defined Coupled, Non-Linear, Delay Differential Equations  *}
{*   with State-Dependent Discontinuities (Switches)                        *}
{*                        Free Pascal Console Version                       *}
{*                                                                          *}
{*  Original Author: W. S. C. Gurney                                       *}
{*  Revised by: N. Broekhuizen (17/11/95)                                   *}
{*  Ported to Free Pascal: 2026                                             *}
{*                                                                          *}
{****************************************************************************}

program SOLVER;

{$mode objfpc}{$H-}

uses TurboP, MxFiler, ConsoleUI, YamlInput;

{*****************************************************************************}
{*                       User Constant Definitions                           *}
{*****************************************************************************}

{$I solvcons.inc}

{*****************************************************************************}
{*                        Global Type Definitions                            *}
{*****************************************************************************}

type
  StNo = 1..NoofStaVar;
  SVEC = array[StNo] of Double;
  HsNo = 1..NoofHisVar;
  HVEC = array[HsNo] of Double;
  OpNo = 1..NoofOptVar;
  OVEC = array[OpNo] of Double;
  PlNo = 1..NoofPltVar;
  PVEC = array[PlNo] of Double;
  CfNo = 1..NoofCoeffs;
  CVEC = array[CfNo] of Double;

  SwNo = 1..NoofSwitches;
  SWFVEC = array[SwNo] of Double;
  SWVEC = array[SwNo] of Boolean;

  DispType = (TimePlot, PhasePlot, VectorPlot);

  MPAD = record
    his: HVEC;
    opt: OVEC;
    plt: PVEC;
  end;

  CREC = record
    DispMode: DispType;
    EraseLastDist: Boolean;
    Xmx, Xmn, Ymx, Ymn: array[DispType] of Double;
    tmax, tmin, tincr, LstTimeLabel, MaxLag, acc: Double;
    OpInt, VmImn, VmImx: Integer;
  end;

  TLIST = record
    No_Of_Transitions: Integer;
    Switch_Nums: array[SwNo] of Integer;
    Trans_Pnts: array[SwNo] of Double;
  end;

  PntVec = record
    S: array[StNo] of ScreenPoint;
    M: array[PlNo] of ScreenPoint;
  end;

  DtaVec = record
    S: array[StNo] of DataPoint;
    M: array[PlNo] of DataPoint;
  end;

  EvalPntType = (IncStart, IncCenter, IncEnd);

  IncInfoRec = record
    TimeStep: Double;
    EvalPnt: EvalPntType;
  end;

{*****************************************************************************}
{*     Forward declarations of PastValue, PastTime, Switch_State, and       *}
{*     Abort for use in SOLVDEFS.INC, RINGBUF.INC and SOLVCOM.INC          *}
{*****************************************************************************}

function PastValue(Vn: HsNo; PastTime: Double): Double; forward;
function PastTime(Vn: HsNo; Qtarg: Double): Double; forward;
function Maturation(Rcol, Dcol: HsNo; TrL, TrH, DmL, DmH: Double): Double; forward;
procedure Abort(m: string); forward;
function Switch_State(n: SwNo): Boolean; forward;

{****************************************************************************}
{*                            Global Variables                              *}
{****************************************************************************}

var
  Time: Double;
  opcount, Vn: Integer;
  FileRow: LongInt;
  MfileName, TfileName, SfileName, TminStr: string;
  CalParams: CREC;
  NoScales: array[DispType] of Boolean;
  ok, sopen, mopen, topen, newcalc, newinit: Boolean;
  done, cont, halted: Boolean;
  mxf: MxFilid;
  txf, sxf: Text;
  coeffs: CVEC;
  state, laststate, grad, initstate, template: SVEC;
  L_P: PntVec;
  memo: MPAD;
  plotmap: PlotInfo;
  switch_func_vals: SWFVEC;
  switch_state_array: SWVEC;
  CurIncInfo: IncInfoRec;
  CurDispMode: DispType;
  OpWin: WinRec;
  yamlMode: Boolean;
  yamlFile: string;

{****************************************************************************}
{*                      User Problem Definitions                            *}
{****************************************************************************}

{$I solvswch.inc}
{$I solvdefs.inc}

{****************************************************************************}
{*                        Integrator Definition                             *}
{****************************************************************************}

{$I solvint.inc}

{****************************************************************************}
{*              Procedures common to all SOLVER variants                    *}
{****************************************************************************}

{$I solvcom.inc}

{****************************************************************************}
{*                    Ring Buffer Service Routines                          *}
{****************************************************************************}

{$I ringbuf.inc}

{*****************************************************************************}
{*         Procedures and Functions special to program SOLVER.SWV            *}
{*****************************************************************************}

function Switch_State(n: SwNo): Boolean;
begin
  Switch_State := switch_state_array[n];
end;

procedure GET_SWITCH_STATES(var States: SWVEC; funcvals: SWFVEC);
var
  i: Integer;
begin
  for i := 1 to NoofSwitches do
    States[i] := (funcvals[i] >= 0);
end;

procedure Count_Transitions(S1, S2: SWVEC; var T: TLIST);
var
  i, TrNo: Integer;
begin
  with T do
  begin
    TrNo := 0;
    for i := 1 to NoofSwitches do
      if (S1[i] <> S2[i]) then
      begin
        TrNo := TrNo + 1;
        Switch_Nums[TrNo] := i;
      end;
    No_Of_Transitions := TrNo;
  end;
end;

procedure Pre_Init(var S: SWVEC);
var
  n: Integer;
begin
  for n := 1 to NoofSwitches do
    S[n] := True;
end;

procedure OpenSwitchFile(var sf, tf: string; var sfo: Boolean);
var
  NullResponse, Okay: Boolean;
begin
  if BatchMode then
  begin
    if Length(sf) = 0 then
    begin
      sfo := False;
      WriteLn('Switch ---> nowhere');
    end
    else
    begin
      if (Pos('.rep', sf) = 0) then
        sf := sf + '.rep';
      {$I-}
      Assign(sxf, sf);
      Rewrite(sxf);
      {$I+}
      sfo := (IOResult = 0);
      if sfo then
        WriteLn('Switch ---> ', sf)
      else
        WriteLn('Switch file error: ', sf);
    end;
    Exit;
  end;

  repeat
    repeat
      OpWin.CenterMessages := False;
      OpWin.BoxMessages := False;
      OpWin.EraseOnExit := False;
      GetString(OpWin, sf, 70, 'Switch ---> ', LmX, 0);
      NullResponse := (Length(sf) = 0);
      if (Pos('.rep', sf) = 0) and not NullResponse then
        sf := sf + '.rep';
      if sf = 'stdout' then
        Okay := True
      else if TurboP.FileExists(sf) then
        Okay := CheckOverWrite(RptX, LqY)
      else
        Okay := True;
    until Okay;

    if NullResponse then
    begin
      sfo := False;
      WriteLn('Switch ---> nowhere');
    end
    else
    begin
      if sf = 'stdout' then
      begin
        sfo := False;
        WriteLn('SORRY - stdout not implemented');
      end
      else
      begin
        {$I-}
        Assign(sxf, sf);
        Rewrite(sxf);
        {$I+}
        sfo := (IOResult = 0);
        if sfo then
          WriteLn('Switch ---> ', sf)
        else
        begin
          ConsoleUI.Beep;
          WriteLn('FILENAME ERROR: file is NOT opened !');
        end;
      end;
    end;
  until sfo or NullResponse;
end;

procedure WriteLogo;
begin
  WriteLn;
  WriteLn('================================================================');
  WriteLn('                         SOLVER');
  WriteLn('                  ', Version);
  WriteLn('           Switching Function Version');
  WriteLn('        Integrator: ', method);
  WriteLn('================================================================');
  WriteLn;
end;

procedure WriteConsts;
var
  Os: string;
begin
  WriteLn('CURRENT CONSTANTS');
  WriteLn;
  IntegerToString(NoofStaVar, Os);
  Write('  NoOfStaVar = ', Os);
  IntegerToString(NoofHisVar, Os);
  Write('  NoOfHisVar = ', Os);
  IntegerToString(NoofOptVar, Os);
  WriteLn('  NoOfOptVar = ', Os);
  IntegerToString(NoofCoeffs, Os);
  Write('  NoOfCoeffs = ', Os);
  IntegerToString(RingBufLen, Os);
  Write('  RingBufLen = ', Os);
  IntegerToString(NoofSwitches, Os);
  WriteLn('  NoOfSwitches = ', Os);
  WriteLn;
end;

procedure TITLEPAGE(var mf, tf, sf: string; var mfo, tfo, sfo: Boolean);
begin
  WriteLogo;
  WriteConsts;
  OpenResultsFile(mf, mfo);
  OpenParamFile(tf, tfo);
  OpenSwitchFile(sf, tf, sfo);
end;

procedure GETCALPARAMS(var Cp: CREC);
var
  cti: Double;
  Os, Ms: string;
  EntryNullStart: Boolean;
begin
  with OpWin, Cp do
  begin
    EntryNullStart := NullStart;
    EraseOnExit := False;
    WriteLn;
    WriteLn('CALCULATION PARAMETERS');
    WriteLn;
    if not EntryNullStart then tmax := tmax + 0.5 * tincr;
    Os := 'Integration time step = ';
    repeat
      GetReal(OpWin, tincr, 6, Os, LmX, 0);
      if tincr <= 0 then ConsoleUI.Beep;
    until tincr > 0.0;
    NullStart := False;
    Os := 'Start time = ';
    GetReal(OpWin, tmin, 6, Os, 0, 0);
    cti := OpInt * tincr;
    Os := 'Output time increment = ';
    EraseOnExit := True;
    repeat
      GetReal(OpWin, cti, 6, Os, LmX, 0);
      if cti <= 0 then ConsoleUI.Beep;
      OpInt := Round(cti / tincr);
      cti := OpInt * tincr;
      RealToString(cti, 6, Ms);
      WriteLn('  (Actual output increment = ', Ms, ')');
    until OpInt > 0;
    NullStart := EntryNullStart;
    EraseOnExit := False;
    Os := 'Halt time  = ';
    repeat
      GetReal(OpWin, tmax, 6, Os, 0, 0);
      if tmax < (tmin + tincr) then ConsoleUI.Beep;
    until tmax >= tmin + tincr;
    tmax := tmax - 0.5 * tincr;
  end;
end;

procedure ALLTOFILE(var ca: CVEC; var cp: CREC);
var
  cn: Integer;
  OS, N1, N2, N3, N4, N5, N6: string;
begin
  IntegerToString(NoofStaVar, N1);
  IntegerToString(NoofHisVar, N2);
  IntegerToString(NoofOptVar, N3);
  IntegerToString(NoofPltVar, N4);
  IntegerToString(NoofCoeffs, N5);
  IntegerToString(RingBufLen, N6);
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf);
  Write(txf, ' SOLVER Rev ' + Version + ' (Switching Function)');
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf, ' CONSTANTS');
  WriteLn(txf);
  OS := '  NoOfStaVar=' + N1 + '     NoOfHisVar=' + N2;
  OS := OS + '     NoOfOptVar=' + N3 + '     NoOfPltVar=' + N4;
  WriteLn(txf, OS);
  WriteLn(txf);
  OS := '          NoOfCoeffs=' + N5;
  OS := OS + '                     RingBufLen=' + N6;
  WriteLn(txf, OS);
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf, ' CALCULATION PARAMETERS');
  WriteLn(txf);
  with cp do
  begin
    RealToString(tincr, 6, N1);
    RealToString(OpInt * tincr, 6, N2);
    WriteLn(txf, '  Calculation timestep= ', N1);
    WriteLn(txf, '  Output timestep     = ', N2);
  end;
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf, ' COEFFICIENTS');
  WriteLn(txf);
  for cn := 1 to NoofCoeffs do
  begin
    IntegerToString(cn, OS);
    RealToString(ca[cn], 6, N1);
    OS := '  C[' + OS;
    if cn < 10 then
      OS := OS + '] = ' + N1
    else
      OS := OS + ']= ' + N1;
    while Length(OS) < 17 do OS := OS + ' ';
    Write(txf, OS);
    if ((cn mod 3) = 0) then WriteLn(txf);
  end;
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf);
  WriteLn(txf);
  RealToString(cp.tmin, 6, N5);
  Write(txf, ' RUN: from t = ', N5);
end;

procedure REPORT_TRANS(T: TLIST; tim, timinc: Double);
var
  n: Integer;
begin
  WriteLn(sxf);
  with T do
    for n := 1 to No_Of_Transitions do
    begin
      Write(sxf, 'Switch number ', Switch_Nums[n], ' became ');
      if switch_state_array[Switch_Nums[n]] then
        Write(sxf, 'FALSE')
      else
        Write(sxf, 'TRUE ');
      WriteLn(sxf, ' at t = ', (tim + Trans_Pnts[n] * timinc):12:6);
    end;
end;

procedure DEBOUNCE(var NewS, OldS: SWVEC; var T: TLIST; var NewF, OldF: SWFVEC);
var
  TrNo, SwIdx: Integer;
begin
  for TrNo := 1 to T.No_Of_Transitions do
  begin
    SwIdx := T.Switch_Nums[TrNo];
    if NewF[SwIdx] = OldF[SwIdx] then
      NewS[SwIdx] := not OldS[SwIdx];
  end;
end;

procedure FIND_TRANS(I, M, F: SWFVEC; var T: TLIST);
var
  TrNo: Integer;
  x0, x1, x2, a0, a1, a2, temp, root, d1, d2: Double;
  message, number: string;
begin
  message := 'Switch location error at switch number ';
  for TrNo := 1 to T.No_Of_Transitions do
  begin
    x0 := I[T.Switch_Nums[TrNo]];
    x1 := M[T.Switch_Nums[TrNo]];
    x2 := F[T.Switch_Nums[TrNo]];
    a0 := x0;
    a1 := 4 * x1 - x2 - 3 * x0;
    a2 := 2 * x0 + 2 * x2 - 4 * x1;
    temp := a1 * a1 - 4 * a0 * a2;
    if (temp < 0) then
    begin
      IntegerToString(T.Switch_Nums[TrNo], number);
      message := message + number;
      Abort(message);
    end
    else if (Abs(a0 * a2 * 1E10) < (a1 * a1)) then
      T.Trans_Pnts[TrNo] := -a0 / a1
    else
    begin
      root := Sqrt(temp);
      d1 := 0.5 * (-a1 + root) / a2;
      d2 := 0.5 * (-a1 - root) / a2;
      if (d1 >= 0.0) and (d1 <= 1.0) then
        T.Trans_Pnts[TrNo] := d1
      else if (d2 <= 1.0) and (d2 >= 0.0) then
        T.Trans_Pnts[TrNo] := d2
      else
      begin
        IntegerToString(T.Switch_Nums[TrNo], number);
        message := message + number;
        Abort(message);
      end;
    end;
  end;
end;

procedure SORT_TRANS(var T: TLIST; dt: Double);
var
  i, n: Integer;
  tmin, eps: Double;
  O: TLIST;
begin
  if T.No_Of_Transitions > 1 then
  begin
    O := T;
    tmin := 1.1;
    eps := 1E-10 * dt;
    for i := 1 to O.No_Of_Transitions do
      if O.Trans_Pnts[i] < tmin then
        tmin := O.Trans_Pnts[i];
    n := 0;
    for i := 1 to O.No_Of_Transitions do
      if O.Trans_Pnts[i] - tmin <= eps then
      begin
        n := n + 1;
        T.Switch_Nums[n] := O.Switch_Nums[i];
        T.Trans_Pnts[n] := O.Trans_Pnts[i];
      end;
    T.No_Of_Transitions := n;
  end;
end;

procedure STEP_TO_NEXT_TRANS(var S: SVEC; var t, dt: Double; C: CVEC);
var
  G, mid_state, end_state: SVEC;
  initial_switches, end_switches, NewS, OldS: SWVEC;
  initial_funcs, mid_funcs, end_funcs, NewF, OldF: SWFVEC;
  trans_info: TLIST;
  halfinc, step: Double;
  TrNo, SwIdx, VnI: Integer;
begin
  initial_funcs := switch_func_vals;
  initial_switches := switch_state_array;
  GET_AVERAGE_GRAD(G, S, t, dt, C);
  for VnI := 1 to NoofStaVar do
    end_state[VnI] := S[VnI] + G[VnI] * dt;
  Get_Switch_Functions(end_funcs, end_state, t + dt, C);
  GET_SWITCH_STATES(end_switches, end_funcs);
  Count_Transitions(initial_switches, end_switches, trans_info);
  if (trans_info.No_Of_Transitions = 0) then
  begin
    S := end_state;
    t := t + dt;
    dt := 0.0;
    switch_state_array := end_switches;
    switch_func_vals := end_funcs;
  end
  else
  begin
    halfinc := 0.5 * dt;
    GET_AVERAGE_GRAD(G, S, t, halfinc, C);
    for VnI := 1 to NoofStaVar do
      mid_state[VnI] := S[VnI] + G[VnI] * halfinc;
    Get_Switch_Functions(mid_funcs, mid_state, t + halfinc, C);
    FIND_TRANS(initial_funcs, mid_funcs, end_funcs, trans_info);
    SORT_TRANS(trans_info, dt);
    if sopen then REPORT_TRANS(trans_info, t, dt);
    with trans_info do
    begin
      step := Trans_Pnts[1] * dt;
      GET_AVERAGE_GRAD(G, S, t, step, C);
      for VnI := 1 to NoofStaVar do
        S[VnI] := S[VnI] + G[VnI] * step;
      t := t + step;
      dt := dt - step;
      OldS := switch_state_array;
      Get_Switch_Functions(OldF, S, t, C);
      for TrNo := 1 to No_Of_Transitions do
      begin
        SwIdx := Switch_Nums[TrNo];
        Reset_State(SwIdx, t, OldS[SwIdx], S, C);
      end;
      Get_Switch_Functions(NewF, S, t, C);
      GET_SWITCH_STATES(NewS, NewF);
      DEBOUNCE(NewS, OldS, trans_info, NewF, OldF);
      switch_state_array := NewS;
      switch_func_vals := NewF;
    end;
  end;
end;

procedure GET_NEW_STATE(var S: SVEC; t, dt: Double; C: CVEC);
var
  remainder, local_time: Double;
begin
  local_time := t;
  remainder := dt;
  repeat
    STEP_TO_NEXT_TRANS(S, local_time, remainder, C);
  until remainder = 0.0;
end;

{*****************************************************************************}
{*                          YAML Input Support                               *}
{*****************************************************************************}

procedure ParseCommandLine;
var
  idx: Integer;
begin
  yamlMode := False;
  yamlFile := '';
  idx := 1;
  while idx <= ParamCount do
  begin
    if ParamStr(idx) = '-y' then
    begin
      if idx < ParamCount then
      begin
        yamlFile := ParamStr(idx + 1);
        yamlMode := True;
        idx := idx + 2;
      end
      else
      begin
        WriteLn('Error: -y requires a YAML filename');
        Halt(1);
      end;
    end
    else
      idx := idx + 1;
  end;
end;

procedure LoadFromYaml;
var
  cn, nCoeffs, nState: Integer;
  dm: Char;
  oi: Double;
begin
  LoadYamlFile(yamlFile);
  if not YamlLoaded then
  begin
    WriteLn('Error: could not load YAML file: ', yamlFile);
    Halt(1);
  end;
  WriteLn('Loading parameters from: ', yamlFile);
  WriteLn;

  { Pre-populate filenames }
  MfileName := YamlString('results', '');
  TfileName := YamlString('params', '');
  SfileName := YamlString('switch_report', '');

  { Pre-populate calculation parameters }
  CalParams.tincr := YamlDouble('dt', 0.1);
  CalParams.tmin := YamlDouble('start_time', 0.0);
  CalParams.tmax := YamlDouble('halt_time', 100.0);

  { Compute output interval }
  if YamlHasKey('output_interval') then
  begin
    oi := YamlDouble('output_interval', CalParams.tincr);
    CalParams.OpInt := Round(oi / CalParams.tincr);
    if CalParams.OpInt < 1 then CalParams.OpInt := 1;
  end
  else
    CalParams.OpInt := 1;

  { Pre-populate coefficients }
  nCoeffs := YamlArrayCount('coefficients');
  for cn := 1 to NoofCoeffs do
  begin
    if cn <= nCoeffs then
      coeffs[cn] := YamlArrayDouble('coefficients', cn - 1, 0.0)
    else
      coeffs[cn] := 0.0;
  end;

  { Pre-populate initial state }
  nState := YamlArrayCount('initial_state');
  for cn := 1 to NoofStaVar do
  begin
    if cn <= nState then
      initstate[cn] := YamlArrayDouble('initial_state', cn - 1, 0.0)
    else
      initstate[cn] := 0.0;
  end;

  { Display mode }
  dm := YamlChar('display_mode', 'T');
  case dm of
    'T', 't': CalParams.DispMode := TimePlot;
    'P', 'p': CalParams.DispMode := PhasePlot;
    'V', 'v': CalParams.DispMode := VectorPlot;
  else
    CalParams.DispMode := TimePlot;
  end;

  { Plot ranges }
  CalParams.Ymn[CalParams.DispMode] := YamlDouble('ordinate_min', 0.0);
  CalParams.Ymx[CalParams.DispMode] := YamlDouble('ordinate_max', 1.0);

  if CalParams.DispMode = PhasePlot then
  begin
    CalParams.Xmn[PhasePlot] := YamlDouble('abscissa_min', 0.0);
    CalParams.Xmx[PhasePlot] := YamlDouble('abscissa_max', 1.0);
  end;

  if CalParams.DispMode = VectorPlot then
  begin
    CalParams.VmImn := YamlInt('vector_min', 1);
    CalParams.VmImx := YamlInt('vector_max', NoofStaVar);
    CalParams.EraseLastDist := YamlBool('erase_dist', False);
  end;

  { Mark all scale ranges as provided }
  NoScales[CalParams.DispMode] := False;

  { Enable batch mode }
  BatchMode := True;
end;

{*****************************************************************************}
{*                               MAIN PROGRAM                                *}
{*****************************************************************************}

begin
  InitSolver;
  ParseCommandLine;
  if yamlMode then
    LoadFromYaml;

  with CalParams do
    repeat
      TITLEPAGE(MfileName, TfileName, SfileName, mopen, topen, sopen);
      done := False;
      halted := False;
      if not yamlMode then
        CalParams.tmin := 0.0;
      opcount := 0;
      FileRow := 1;
      IntrY := LqY - 3 * NrmChrHt;

      if not BatchMode then
      begin
        repeat
          GETCALPARAMS(CalParams);
          GETCOEFFS(coeffs);
          Init_RingBuffer(RingBufLen, HBInfo, tmin, tincr, coeffs);
          SET_NULL_STATE(template);
          Get_Initial_State(template, coeffs);
          DISPLAY_INITIAL_STATE(initstate, template);
          state := initstate;
          Time := CalParams.tmin;
          CalParams.LstTimeLabel := CalParams.tmin;
          OpWin.NullStart := True;
          OpWin.CenterMessages := True;
          GetBoolean(OpWin, ok, 'Set up OK ', WinCenX, LqY);
          OpWin.NullStart := False;
        until ok;
      end
      else
      begin
        GETCALPARAMS(CalParams);
        GETCOEFFS(coeffs);
        Init_RingBuffer(RingBufLen, HBInfo, tmin, tincr, coeffs);
        SET_NULL_STATE(template);
        Get_Initial_State(template, coeffs);
        DISPLAY_INITIAL_STATE(initstate, template);
        state := initstate;
        Time := CalParams.tmin;
        CalParams.LstTimeLabel := CalParams.tmin;
      end;

      Get_Memo(memo, state, coeffs, Time);
      WriteHistory(HBInfo, memo, Time);
      Get_Switch_Functions(switch_func_vals, state, Time, coeffs);
      GET_SWITCH_STATES(switch_state_array, switch_func_vals);
      if mopen then FILEOUT(Time, memo, FileRow);
      if topen then ALLTOFILE(coeffs, CalParams);

      MakeFrame(plotmap, CalParams);
      FstPlt(CalParams, L_P, memo, state, Time, plotmap);

      WriteLn;
      WriteLn('Integration running...');

      {***************************************************************}
      {*                      Main Integration Loop                  *}
      {***************************************************************}

      while not (done) do
      begin
        GET_NEW_STATE(state, Time, tincr, coeffs);
        Time := Time + tincr;
        opcount := opcount + 1;
        Get_Memo(memo, state, coeffs, Time);
        WriteHistory(HBInfo, memo, Time);
        if opcount >= OpInt then
        begin
          opcount := 0;
          PLOTOUT(CalParams, Time, memo, state, L_P, plotmap);
          if mopen then FILEOUT(Time, memo, FileRow);
        end;

        if halted or (Time >= tmax) then
        begin
          REPORT(Time, FileRow - 1, MfileName);
          OpWin.NullStart := True;
          GetBoolean(OpWin, done, CntMsg, CntX, CntY);
          done := not done;
          OpWin.NullStart := False;
          if not done then
          begin
            tmin := Time;
            GetNewStopTime(tmax, tmin, tincr, OpInt);
            CHANGEMXFILE(MfileName, FileRow, mopen);
            if topen then
            begin
              RealToString(tmin, 6, TminStr);
              Write(txf, ' RUN: from t = ', TminStr);
            end;
            MakeFrame(plotmap, CalParams);
            FstPlt(CalParams, L_P, memo, state, Time, plotmap);
            halted := False;
          end;
        end;
      end;

      if topen then Close(txf);
      topen := False;
      if sopen then Close(sxf);
      sopen := False;
      if mopen then CloseMX(mxf);
      mopen := False;
      OpWin.NullStart := True;
      GetBoolean(OpWin, newcalc, 'New calculation ', CntX, CntY);
      OpWin.NullStart := False;

    until not newcalc;
  CloseWindow(OpWin);
end.
