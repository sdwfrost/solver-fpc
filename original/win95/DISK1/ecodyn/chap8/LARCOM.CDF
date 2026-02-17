{****************************************************************************}
{*                                                                          *}
{*                               LARCOM.CDF                                 *}
{*                                                                          *}
{*           CONTOUR definition file for larval competition model           *}
{*                                                                          *}
{* State Variables:  S[1]  <-----  DeltaJ       Larval PerCapita Mortality  *}
{*                   S[2]  <-----  Beta         Adult PerCapita Fecundity   *}
{*                   S[3]  <-----  Omega*TauStar                            *}
{*                                                                          *}
{* Coefficients   :  C[1]  <-----  DeltaA/DeltaJ                            *}
{*                                                                          *}
{* Notes 1) Sensible starting values of OmegaTau lie in pi --> 2pi          *}
{*       2) Solver runs suggest a boundary near:                            *}
{*                        DeltaJ=DeltaA=0.1, Beta=3.5, OmegaTau=5           *}
{*                                                                          *}
{****************************************************************************}


CONST FuncDim    = 2;
      NoOfCons   = 1;
      StateDim   = FuncDim+1;
      ShowScan   = TRUE;

TYPE FuncVarNum  = 1..FuncDim;
     StVarNum    = 1..StateDim;
     ConsVarNum  = 1..NoOfCons;
     FuncVec     = ARRAY[FuncVarNum] OF DOUBLE;
     StateVec    = ARRAY[StVarNum]   OF DOUBLE;
     ConsVec     = ARRAY[ConsVarNum] OF DOUBLE;


PROCEDURE GetFunction( VAR F:FuncVec;  VAR S:StateVec;  VAR C:ConsVec );
VAR OmegaTau,Omega,Omega2,DeltaJ,DeltaA,Beta:DOUBLE;
    TauStar,Psi,SinWTS,CosWTS               :DOUBLE;
BEGIN Beta:=S[2]; DeltaJ:=S[1]; OmegaTau:=S[3];
      DeltaA:=C[1]*DeltaJ;
      TauStar:=(1/DeltaJ)*ln(Beta/DeltaA);
      Omega:=OmegaTau/TauStar;
      Omega2:=Omega*Omega;      
      Psi:=1-DeltaJ/(Beta-DeltaA);
      SinWTS:=sin(OmegaTau); CosWTS:=cos(OmegaTau);                     
      F[1]:=DeltaJ*SinWTS + Omega*Psi*(1-CosWTS);
      F[2]:=-Omega2/DeltaA + DeltaJ*(1-CosWTS) - Psi*Omega*SinWTS;
END;


FUNCTION StateOK( VAR S:StateVec; VAR C:ConsVec ):BOOLEAN;
BEGIN StateOK:=TRUE;
END;
