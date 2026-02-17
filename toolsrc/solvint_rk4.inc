{*****************************************************************************}
{*                               SOLVINT_RK4.INC                             *}
{*     Fourth order Runge-Kutta integration algorithm for SOLVER             *}
{*****************************************************************************}

const method = 'Runge Kutta 4';

procedure GET_AVERAGE_GRAD(var G, S: SVEC; t, dt: Double; C: CVEC);
const
  twosix = 0.3333333333333333;
  onesix = 0.1666666666666667;
var
  i, Vn: Integer;
  halfinc, fullinc: Double;
  G1, G2, G3, G4, middle1, middle2, finish: SVEC;
begin
  CurIncInfo.TimeStep := dt;
  fullinc := dt;
  halfinc := 0.5 * fullinc;

  CurIncInfo.EvalPnt := IncStart;
  Get_Gradient(G1, S, C, t);
  for Vn := 1 to NoofStaVar do
    middle1[Vn] := S[Vn] + G1[Vn] * halfinc;

  CurIncInfo.EvalPnt := IncCenter;
  Get_Gradient(G2, middle1, C, t + halfinc);
  for Vn := 1 to NoofStaVar do
    middle2[Vn] := S[Vn] + G2[Vn] * halfinc;
  Get_Gradient(G3, middle2, C, t + halfinc);
  for Vn := 1 to NoofStaVar do
    finish[Vn] := S[Vn] + G3[Vn] * fullinc;

  CurIncInfo.EvalPnt := IncEnd;
  Get_Gradient(G4, finish, C, t + fullinc);

  for i := 1 to NoofStaVar do
    G[i] := onesix * G1[i] + twosix * G2[i] + twosix * G3[i] + onesix * G4[i];
end;
