{*****************************************************************************}
{*                               SOLVINT_EUL.INC                             *}
{*        Raw Euler integration algorithm for SOLVER                         *}
{*****************************************************************************}

const method = 'Euler';

procedure GET_AVERAGE_GRAD(var G, S: SVEC; t, dt: Double; C: CVEC);
begin
  CurIncInfo.TimeStep := dt;
  CurIncInfo.EvalPnt := IncStart;
  Get_Gradient(G, S, C, t);
end;
