{****************************************************************************}
{*                               RINGBUF.INC                               *}
{*            Ring Buffer procedures for program template SOLVER            *}
{*                                                                         *}
{*  Original Author: W. S. C. Gurney                                       *}
{*  Ported to Free Pascal: 2026                                             *}
{****************************************************************************}

const
  Max_RB_Len = 4000000;
  RealSize = 8;

type
  RBArr = array[1..Max_RB_Len] of HVEC;
  RBPtr = ^RBArr;
  HIRec = record
    RB: RBPtr;
    BufHead, BufLen: Integer;
    LastUpdateTime, MeshStep: Double;
  end;

var
  HBInfo: HIRec;
  LastPosn: array[HsNo] of Integer;
  QlastLow, QlastHigh: array[HsNo] of Double;

procedure MakeRingBuffer(ExpLen: Integer; var H: HIRec);
var
  SpaceNeeded, SliceSize: Integer;
begin
  SliceSize := RealSize * NoofHisVar;
  if ExpLen > (MaxLongInt div SliceSize) then
    Abort('can''t configure specified RingBuffer');
  SpaceNeeded := ExpLen * SliceSize;
  GetMem(H.RB, SpaceNeeded);
  if H.RB = nil then
    Abort('not enough memory for specified RingBuffer');
  H.BufLen := ExpLen;
end;

procedure InitPastTime;
var
  Vn: HsNo;
begin
  for Vn := 1 to NoofHisVar do
  begin
    LastPosn[Vn] := HBInfo.BufLen div 2;
    QlastHigh[Vn] := HBInfo.RB^[LastPosn[Vn]][Vn];
    QlastLow[Vn] := HBInfo.RB^[LastPosn[Vn] - 1][Vn];
  end;
end;

procedure ConfirmBufSize(var Bl: Integer; YPos: Integer);
var
  Li: Integer;
  WB: WinSetRec;
begin
  SaveState(OpWin, WB);
  OpWin.NullStart := False;
  OpWin.EraseOnExit := True;
  Li := Bl;
  repeat
    GetInteger(OpWin, Li, 7, 'RING BUFFER:  Length = ', LmX, YPos);
    if (Li < 0) or (Li > Max_RB_Len) then
      ConsoleUI.Beep;
  until (Li >= 0) and (Li <= Max_RB_Len);
  Bl := Li;
  RestoreState(OpWin, WB);
end;

procedure WriteHistory(var H: HIRec; var mo: MPAD; time: Double);
begin
  with H do
    if BufLen > 0 then
    begin
      if BufHead = BufLen then
        BufHead := 1
      else
        BufHead := BufHead + 1;
      RB^[BufHead] := mo.his;
      LastUpdateTime := time;
    end;
end;

procedure UpDateRingBuffer(var H: HIRec; var M0, M1, M2: MPAD; t: Double);
var
  ElapsTime, StartTime, Lti: Double;
  NoOfSteps, i, j: Integer;
  A, B: HVEC;
  OM: MPAD;
begin
  StartTime := H.LastUpdateTime;
  ElapsTime := (t - StartTime);
  NoOfSteps := Round(ElapsTime / H.MeshStep);
  for i := 1 to NoofHisVar do
  begin
    A[i] := (4 * M1.his[i] - 3 * M0.his[i] - M2.his[i]) / ElapsTime;
    B[i] := 2.0 * (M0.his[i] + M2.his[i] - 2 * M1.his[i]);
    B[i] := B[i] / (ElapsTime * ElapsTime);
  end;
  for j := 1 to NoOfSteps do
  begin
    Lti := j * H.MeshStep;
    for i := 1 to NoofHisVar do
      OM.his[i] := M0.his[i] + Lti * A[i] + Lti * Lti * B[i];
    WriteHistory(H, OM, StartTime + Lti);
  end;
  M0 := M2;
end;

procedure Init_RingBuffer(ExpLen: Integer; var H: HIRec; Ts, Dt: Double; C: CVEC);
var
  SliceNo, i, CoLines, YPos: Integer;
  t: Double;
  PS, Ns: string;
  NullHis, ThisSlice: HVEC;
  Wb: WinSetRec;
begin
  SaveState(OpWin, Wb);
  PS := 'RING BUFFER: initialising element --> ';
  with OpWin do
  begin
    BoxMessages := False;
    CenterMessages := False;
  end;
  CoLines := 1 + (NoofCoeffs div 3);
  if CoLines > 5 then CoLines := 5;
  YPos := (Coeff_St_Ln + 2) * NrmChrHt + CoLines * LineHt + 2 * LineHt;
  for i := 1 to NoofHisVar do
    NullHis[i] := 0.0;
  if not RingBufferAllocated then
  begin
    if ExpLen > 0 then ConfirmBufSize(ExpLen, YPos);
    if ExpLen > 0 then
      MakeRingBuffer(ExpLen, H)
    else
      H.BufLen := 0;
    RingBufferAllocated := True;
  end;
  if H.BufLen > 0 then
  begin
    WriteLn(PS);
    for SliceNo := 1 to H.BufLen do
    begin
      if (SliceNo mod (H.BufLen div 50 + 1)) = 0 then
      begin
        IntegerToString(SliceNo, Ns);
        Write(#13, 'Initialising ring buffer element: ', Ns);
      end;
      if SliceNo = H.BufLen then
        t := Ts - H.BufLen * Dt
      else
        t := Ts + (SliceNo - H.BufLen) * Dt;
      ThisSlice := NullHis;
      Get_History(ThisSlice, C, t);
      H.RB^[SliceNo] := ThisSlice;
    end;
    WriteLn;
    H.BufHead := H.BufLen - 1;
    H.LastUpdateTime := Ts - Dt;
    H.MeshStep := Dt;
    CalParams.MaxLag := Dt * (H.BufLen - 1);
  end;
  if HBInfo.BufLen > 3 then InitPastTime;
  RestoreState(OpWin, Wb);
end;

{****************************************************************************}
{*           USER SERVICE FUNCTIONS DECLARED FORWARD IN SOLVER              *}
{****************************************************************************}

function PastValue(Vn: HsNo; PastTime: Double): Double;
var
  disp, A, B, C, lag: Double;
  dispnt, midpnt, leftpnt, rightpnt: Integer;
  S: string;
  lv, mv, rv: HVEC;
begin
  if HBInfo.BufLen = 0 then
    Abort('Cant use PastValue with no R/B')
  else
  begin
    lag := HBInfo.LastUpdateTime - PastTime;
    if (lag < 0.0) or (lag > CalParams.MaxLag) then
    begin
      PastValue := 0.0;
      if lag < 0.0 then
        S := 'Negative lag in PastValue !'
      else
        S := 'Lag too big in PastValue ! ';
      Abort(S);
    end
    else
      with HBInfo do
      begin
        dispnt := Round(lag / HBInfo.MeshStep);
        disp := (dispnt * HBInfo.MeshStep - lag) / HBInfo.MeshStep;
        A := 0.5 * disp * (disp - 1.0);
        B := (1.0 - disp * disp);
        C := 0.5 * disp * (disp + 1.0);
        if dispnt < BufHead then
          midpnt := BufHead - dispnt
        else
          midpnt := BufLen + BufHead - dispnt;
        if midpnt = 1 then
          leftpnt := BufLen
        else
          leftpnt := midpnt - 1;
        if midpnt = BufLen then
          rightpnt := 1
        else
          rightpnt := midpnt + 1;
        lv := HBInfo.RB^[leftpnt];
        mv := HBInfo.RB^[midpnt];
        rv := HBInfo.RB^[rightpnt];
        PastValue := A * lv[Vn] + B * mv[Vn] + C * rv[Vn];
      end;
  end;
end;

function PastTime(Vn: HsNo; Qtarg: Double): Double;
var
  P: HVEC;
  LittleDisp, BigDisp: Double;
begin
  if HBInfo.BufLen < 4 then
    Abort('R/B too short to use PastTime');
  if Qtarg > QlastHigh[Vn] then
    repeat
      QlastLow[Vn] := QlastHigh[Vn];
      if LastPosn[Vn] = HBInfo.BufLen then
        LastPosn[Vn] := 1
      else
        LastPosn[Vn] := LastPosn[Vn] + 1;
      P := HBInfo.RB^[LastPosn[Vn]];
      QlastHigh[Vn] := P[Vn];
    until (Qtarg < QlastHigh[Vn]) or (LastPosn[Vn] = HBInfo.BufHead)
  else if Qtarg < QlastLow[Vn] then
    repeat
      QlastHigh[Vn] := QlastLow[Vn];
      if LastPosn[Vn] = 1 then
        LastPosn[Vn] := HBInfo.BufLen
      else
        LastPosn[Vn] := LastPosn[Vn] - 1;
      if LastPosn[Vn] = 1 then
        P := HBInfo.RB^[HBInfo.BufLen]
      else
        P := HBInfo.RB^[LastPosn[Vn] - 1];
      QlastLow[Vn] := P[Vn];
    until (Qtarg > QlastLow[Vn]) or (LastPosn[Vn] = HBInfo.BufHead);

  with HBInfo do
  begin
    LittleDisp := MeshStep * (QlastHigh[Vn] - Qtarg);
    LittleDisp := LittleDisp / (QlastHigh[Vn] - QlastLow[Vn]);
    if LastPosn[Vn] < BufHead then
      BigDisp := MeshStep * (BufHead - LastPosn[Vn])
    else
      BigDisp := MeshStep * (BufHead + BufLen - LastPosn[Vn]);
  end;
  PastTime := HBInfo.LastUpdateTime - BigDisp - LittleDisp;
  if (LastPosn[Vn] = HBInfo.BufHead) then
    Abort('PastTime cant find target Q value.');
end;

function Maturation(Rcol, Dcol: HsNo; TrL, TrH, DmL, DmH: Double): Double;
const
  Eps = 1E-10;
var
  Dt, LeftPart, RightPart, HisVal, TLeftPoint, TRightPoint, TSpan: Double;
  M, LeftBitOff, RightBitOff, Fst, NxtLst, Av, Mv, Dgrad, DInc, Dlp, Dnow: Double;
  ISpan, LeftDis, RightDis, HBPnt, Pn, TempI: Integer;
  P: HVEC;
  BeltStopped: Boolean;
begin
  if HBInfo.BufLen < 4 then
    Abort('R/B too short to use Maturation');
  Dt := HBInfo.MeshStep;
  TSpan := Abs(TrH - TrL);
  BeltStopped := (TSpan < (Dt * 1E-2));
  if BeltStopped then Dgrad := 0.0 else Dgrad := (DmH - DmL) / TSpan;
  DInc := Dgrad * Dt;
  LeftBitOff := 0.0;
  RightBitOff := 0.0;
  Fst := 0.0;
  NxtLst := 0.0;
  with HBInfo do
  begin
    LeftDis := 1 + Trunc(((LastUpdateTime - TrL) / Dt) - Eps);
    RightDis := Trunc(((LastUpdateTime - TrH) / Dt) + Eps);
    if RightDis > LeftDis then
    begin
      TempI := RightDis;
      RightDis := LeftDis;
      LeftDis := TempI;
      Abort('Limits inverted in MATURATION !');
    end;
    if RightDis < 0 then
    begin
      RightDis := 0;
      LeftDis := 1;
      Abort('Negative lag in MATURATION !');
    end;
    if LeftDis = RightDis then LeftDis := LeftDis + 1;
    ISpan := LeftDis - RightDis;
    TLeftPoint := LastUpdateTime - Dt * LeftDis;
    TRightPoint := LastUpdateTime - Dt * RightDis;
    LeftPart := (TrL - TLeftPoint) / Dt;
    RightPart := (TRightPoint - TrH) / Dt;
    if BeltStopped then
      Dlp := 0.5 * (DmH + DmL)
    else
      Dlp := DmL - Dgrad * (TrL - TLeftPoint);
    if LeftDis < BufHead then
      HBPnt := BufHead - LeftDis
    else
      HBPnt := BufLen + BufHead - LeftDis;
  end;

  M := 0.0;
  for Pn := 0 to ISpan do
  begin
    P := HBInfo.RB^[HBPnt];
    Dnow := Dlp + DInc * Pn;
    HisVal := P[Rcol] * Exp(P[Dcol] - Dnow);
    if (Pn > 0) and (Pn < ISpan) then
      M := M + HisVal
    else
      M := M + 0.5 * HisVal;
    if Pn = 0 then Fst := HisVal;
    if Pn = ISpan - 1 then NxtLst := HisVal;
    if Pn = 1 then
    begin
      Mv := Fst + LeftPart * (HisVal - Fst);
      Av := 0.5 * (Fst + Mv);
      LeftBitOff := Av * LeftPart;
    end;
    if Pn = ISpan then
    begin
      Mv := HisVal + RightPart * (NxtLst - HisVal);
      Av := 0.5 * (HisVal + Mv);
      RightBitOff := Av * RightPart;
    end;
    if HBPnt = HBInfo.BufLen then HBPnt := 1 else HBPnt := HBPnt + 1;
  end;
  Maturation := Dt * (M - LeftBitOff - RightBitOff);
end;
