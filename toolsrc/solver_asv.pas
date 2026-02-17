{****************************************************************************}
{*                                                                          *}
{*                        Program Template SOLVER                           *}
{*                      Adaptive Time-Step Version                          *}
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

uses TurboP, MxFiler, ConsoleUI;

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
    EvenOP, EraseLastDist: Boolean;
    Xmx, Xmn, Ymx, Ymn: array[DispType] of Double;
    tmax, tmin, tincr, MaxLag, acc, OPInterval, Tslop: Double;
    MaxMult, VmImn, VmImx, OpInt: Integer;
    LstTimeLabel: Double;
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
  Time, Err, CurInc, TnextOP: Double;
  opcount, CurMult, guard: Integer;
  FileRow: LongInt;
  MfileName, TfileName, TminStr: string;
  CalParams: CREC;
  NoScales: array[DispType] of Boolean;
  ok, mopen, topen, newcalc, newinit: Boolean;
  done, cont: Boolean;
  mxf: MxFilid;
  txf: Text;
  coeffs: CVEC;
  state, NS1, NS2, grad, initstate, template: SVEC;
  L_P: PntVec;
  memo, lastmemo, midmemo: MPAD;
  plotmap: PlotInfo;
  CurIncInfo: IncInfoRec;
  CurDispMode: DispType;
  OpWin: WinRec;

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
{*               Procedures and Functions special to SOLVER.ASV              *}
{*****************************************************************************}

procedure WriteLogo;
begin
  WriteLn;
  WriteLn('================================================================');
  WriteLn('                         SOLVER');
  WriteLn('                  ', Version);
  WriteLn('            Adaptive Time-Step Version');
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
  mti: Double;
  Os, Ns: string;
  EntryNullStart, OK: Boolean;
begin
  with OpWin, Cp do
  begin
    EntryNullStart := NullStart;
    EraseOnExit := False;
    WriteLn;
    WriteLn('CALCULATION PARAMETERS');
    WriteLn;
    NullStart := False;
    Os := 'Start at time    = ';
    GetReal(OpWin, tmin, 6, Os, LmX, 0);
    NullStart := EntryNullStart;
    if not EntryNullStart then tmax := tmax + 0.5 * tincr;
    Os := 'Stop at time     = ';
    repeat
      GetReal(OpWin, tmax, 6, Os, 0, 0);
      if EntryNullStart then OK := (tmax > tmin)
                        else OK := (tmax > (tmin + tincr));
      if not OK then ConsoleUI.Beep;
    until OK;
    Os := 'Minimum timestep = ';
    repeat
      GetReal(OpWin, tincr, 6, Os, LmX, 0);
      if tincr <= 0.0 then ConsoleUI.Beep;
    until tincr > 0.0;
    tmax := tmax - 0.5 * tincr;
    NullStart := False;
    Os := 'Maximum timestep = ';
    mti := MaxMult * tincr;
    EraseOnExit := True;
    repeat
      GetReal(OpWin, mti, 6, Os, 0, 0);
      MaxMult := Round(mti / tincr);
      mti := MaxMult * tincr;
      RealToString(mti, 6, Ns);
      WriteLn('  (Actual maximum timestep = ', Ns, ')');
      if MaxMult < 1 then ConsoleUI.Beep;
    until MaxMult > 1;
    NullStart := False;
    EraseOnExit := False;
    Os := 'Output Interval  = ';
    GetReal(OpWin, OPInterval, 6, Os, LmX, 0);
    OPInterval := tincr * Round(OPInterval / tincr);
    EvenOP := (OPInterval > 0.0);
    if EvenOP then RealToString(OPInterval, 6, Ns)
              else Ns := 'step length';
    WriteLn('  (Actual output interval = ', Ns, ')');
    Os := 'Tolerable error  = ';
    repeat
      GetReal(OpWin, acc, 6, Os, 0, 0);
      if acc <= 0.0 then ConsoleUI.Beep;
    until acc > 0.0;
  end;
  Cp.Tslop := 0.1 * Cp.tincr;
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
  Write(txf, ' SOLVER Rev ' + Version + ' (Adaptive TimeStep)');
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
    RealToString(MaxMult * tincr, 6, N2);
    WriteLn(txf, '  Minimum timestep = ', N1);
    WriteLn(txf, '  Maximum timestep = ', N2);
    if EvenOP then RealToString(OPInterval, 6, N1)
              else N1 := 'step length';
    RealToString(acc, 6, N2);
    WriteLn(txf, '  Output Interval = ', N1);
    WriteLn(txf, '  Tolerable error = ', N2);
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

function Send(t, tno, tslop: Double; EvnOP: Boolean): Boolean;
begin
  if not EvnOP then
    Send := True
  else
    Send := (Abs(t - tno) < tslop);
end;

procedure MakeStep(SI: SVEC; C: CVEC; t, Dt: Double; var SM, SE: SVEC; var MxEr: Double);
const
  Relative_Error_Threshold = 1E-150;
var
  SC, G, ErSc: SVEC;
  HalfInc, ErI: Double;
  i: Integer;
begin
  HalfInc := 0.5 * Dt;
  GET_AVERAGE_GRAD(G, SI, t, Dt, C);
  for i := 1 to NoofStaVar do
  begin
    SC[i] := SI[i] + G[i] * Dt;
    ErSc[i] := Abs(SI[i]) + Dt * Abs(G[i]);
  end;
  GET_AVERAGE_GRAD(G, SI, t, HalfInc, C);
  for i := 1 to NoofStaVar do
    SM[i] := SI[i] + G[i] * HalfInc;
  GET_AVERAGE_GRAD(G, SM, t + HalfInc, HalfInc, C);
  for i := 1 to NoofStaVar do
    SE[i] := SM[i] + G[i] * HalfInc;

  MxEr := 0.0;
  for i := 1 to NoofStaVar do
  begin
    if ErSc[i] > Relative_Error_Threshold then
      ErI := (Abs(SE[i] - SC[i])) / ErSc[i]
    else
      ErI := Abs(SE[i] - SC[i]);
    if ErI > MxEr then MxEr := ErI;
  end;
end;

{*****************************************************************************}
{*                               MAIN PROGRAM                                *}
{*****************************************************************************}

begin
  InitSolver;

  with CalParams do
  begin
    MaxMult := 100;
    OPInterval := 0.0;
    acc := 0.0001;
  end;

  with CalParams do
    repeat
      TITLEPAGE(MfileName, TfileName, mopen, topen);
      done := False;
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

      Get_Memo(lastmemo, state, coeffs, Time);
      WriteHistory(HBInfo, lastmemo, Time);
      if mopen then FILEOUT(Time, lastmemo, FileRow);
      if topen then ALLTOFILE(coeffs, CalParams);

      MakeFrame(plotmap, CalParams);
      FstPlt(CalParams, L_P, lastmemo, state, Time, plotmap);

      WriteLn;
      WriteLn('Integration running...');

      {***************************************************************}
      {*                      Main Integration Loop                  *}
      {***************************************************************}

      CurMult := 1;
      Err := acc;
      TnextOP := tmin + OPInterval;

      while not (done) do
      begin
        guard := 0;
        repeat
          guard := guard + 1;
          if Err < (acc * (CurMult / MaxMult) * (CurMult / MaxMult)) then
            CurMult := MaxMult
          else
            CurMult := Round(CurMult * Sqrt(acc / Err));
          if (CurMult < 1) or (guard > 4) then CurMult := 1;
          CurInc := CurMult * tincr;
          if EvenOP then
            if (Time + 2 * CurInc) > TnextOP then
              CurInc := 0.5 * (TnextOP - Time);
          MakeStep(state, coeffs, Time, 2 * CurInc, NS1, NS2, Err);
        until (Err < acc) or (guard > 5);

        state := NS1;
        Time := Time + CurInc;
        Get_Memo(midmemo, state, coeffs, Time);
        PLOTOUT(CalParams, Time, midmemo, state, L_P, plotmap);
        if Send(Time, TnextOP, Tslop, EvenOP) then
        begin
          TnextOP := TnextOP + OPInterval;
          if mopen then FILEOUT(Time, midmemo, FileRow);
        end;

        state := NS2;
        Time := Time + CurInc;
        opcount := opcount + 1;
        Get_Memo(memo, state, coeffs, Time);
        PLOTOUT(CalParams, Time, memo, state, L_P, plotmap);
        if Send(Time, TnextOP, Tslop, EvenOP) then
        begin
          TnextOP := TnextOP + OPInterval;
          if mopen then FILEOUT(Time, memo, FileRow);
        end;

        if HBInfo.BufLen > 1 then
          UpDateRingBuffer(HBInfo, lastmemo, midmemo, memo, Time);

        if Time >= tmax then
        begin
          REPORT(Time, FileRow - 1, MfileName);
          OpWin.NullStart := True;
          GetBoolean(OpWin, done, CntMsg, CntX, CntY);
          done := not done;
          OpWin.NullStart := False;
          if not done then
          begin
            tmin := Time;
            GetNewStopTime(tmax, tmin, tincr, 0);
            CHANGEMXFILE(MfileName, FileRow, mopen);
            if topen then
            begin
              RealToString(tmin, 6, TminStr);
              Write(txf, ' RUN: from t = ', TminStr);
            end;
            MakeFrame(plotmap, CalParams);
            FstPlt(CalParams, L_P, memo, state, Time, plotmap);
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
