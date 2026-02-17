{*****************************************************************************}
{*                               SOLVINT_RK2.INC                             *}
{*     Second order Runge-Kutta integration algorithm for SOLVER             *}
{*****************************************************************************}

const method = 'Runge Kutta 2';

procedure GET_AVERAGE_GRAD(var G, S: SVEC; t, dt: Double; C: CVEC);
var
  HalfInc: Double;
  G1, middle: SVEC;
  i: Integer;
begin
  CurIncInfo.TimeStep := dt;
  HalfInc := 0.5 * dt;

  CurIncInfo.EvalPnt := IncStart;
  Get_Gradient(G1, S, C, t);
  for i := 1 to NoofStaVar do
    middle[i] := S[i] + G1[i] * HalfInc;

  CurIncInfo.EvalPnt := IncCenter;
  Get_Gradient(G, middle, C, t + HalfInc);
end;
