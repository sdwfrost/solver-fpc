{****************************************************************************}
{*                                                                          *}
{*                        Program Template SOLVER                           *}
{*                        Fixed Time-Step Version                           *}
{*                                                                          *}
{*   Solves User-Defined Coupled, Non-Linear, Delay Differential Equations  *}
{*                        Free Pascal Console Version                       *}
{*                                                                          *}
{*  Original Author: W. S. C. Gurney                                       *}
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
{*     Forward declarations of PastValue, PastTime, Maturation and Abort     *}
{*****************************************************************************}

function PastValue(Vn: HsNo; PastTime: Double): Double; forward;
function PastTime(Vn: HsNo; Qtarg: Double): Double; forward;
function Maturation(Rcol, Dcol: HsNo; TrL, TrH, DmL, DmH: Double): Double; forward;
procedure Abort(m: string); forward;

{****************************************************************************}
{*                            Global Variables                              *}
{****************************************************************************}

var
  Time: Double;
  opcount, Vn: Integer;
  FileRow: LongInt;
  MfileName, TfileName, TminStr: string;
  CalParams: CREC;
  NoScales: array[DispType] of Boolean;
  ok, mopen, topen, newcalc, newinit: Boolean;
  done, cont, halted: Boolean;
  mxf: MxFilid;
  txf: Text;
  coeffs: CVEC;
  state, laststate, grad, initstate, template: SVEC;
  L_P: PntVec;
  memo: MPAD;
  plotmap: PlotInfo;
  CurIncInfo: IncInfoRec;
  CurDispMode: DispType;
  OpWin: WinRec;
  yamlMode: Boolean;
  yamlFile: string;

{****************************************************************************}
{*                      User Problem Definitions                            *}
{****************************************************************************}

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
{*               Procedures and Functions special to SOLVER.FSV              *}
{*****************************************************************************}

procedure WriteLogo;
begin
  WriteLn;
  WriteLn('================================================================');
  WriteLn('                         SOLVER');
  WriteLn('                  ', Version);
  WriteLn('              Fixed Time-Step Version');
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
  WriteLn('  RingBufLen = ', Os);
  WriteLn;
end;

procedure TITLEPAGE(var mf, tf: string; var mfo, tfo: Boolean);
begin
  WriteLogo;
  WriteConsts;
  OpenResultsFile(mf, mfo);
  OpenParamFile(tf, tfo);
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
  Write(txf, ' SOLVER Rev ' + Version + ' (Fixed TimeStep)');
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
      TITLEPAGE(MfileName, TfileName, mopen, topen);
      done := False;
      halted := False;
      if not yamlMode then
        CalParams.tmin := 0.0;
      opcount := 0;
      FileRow := 1;
      IntrY := LqY - 3 * NrmChrHt;

      GETCALPARAMS(CalParams);
      GETCOEFFS(coeffs);
      Init_RingBuffer(RingBufLen, HBInfo, tmin, tincr, coeffs);
      SET_NULL_STATE(template);
      Get_Initial_State(template, coeffs);
      DISPLAY_INITIAL_STATE(initstate, template);
      state := initstate;
      Time := CalParams.tmin;
      CalParams.LstTimeLabel := CalParams.tmin;

      Get_Memo(memo, state, coeffs, Time);
      WriteHistory(HBInfo, memo, Time);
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
        GET_AVERAGE_GRAD(grad, state, Time, tincr, coeffs);
        for Vn := 1 to NoofStaVar do
          state[Vn] := state[Vn] + grad[Vn] * tincr;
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
      if mopen then CloseMX(mxf);
      mopen := False;
      OpWin.NullStart := True;
      GetBoolean(OpWin, newcalc, 'New calculation ', CntX, CntY);
      OpWin.NullStart := False;

    until not newcalc;
  CloseWindow(OpWin);
end.
