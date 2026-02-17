{****************************************************************************}
{*                                                                          *}
{*                                CPFC-HFR.CDF                              *}
{*                                                                          *}
{* CONTOUR definition file for three-level constant production foodchain    *}
{* with Holling type II trophic interactions.                               *}
{*                                                                          *}
{* State Variables:  S[1] <--> Phi (Primary production rate)                *}
{*                   S[2] <--> dc  (Carnivore per-capita mortality rate )   *}
{*                                                                          *}
{* Parameters: C[1] <--- H0 (Carnivore half-saturation herbivore biomass)   *}
{*             C[2] <--- Signal - C[2]>0   A1*A2 = A3                       *}
{*                              - C[2]=0   A3=0                             *}
{*                              - C[2]<0   Cstar=0                          *}
{*                                                                          *}
{* Constants: ah (1)   = alpha_h (herbivore maximum uptake rate)            *}
{*            ac (1)   = alpha_c (carnivore maximum uptake rate)            *}
{*            P0 (1)   = (herbivore half-saturation plany biomass)          *}
{*            dp (0.1) = (plant per-capita mortality rate)                  *}
{*            dh (0.1) = (herbivore per-capita mortality rate)              *}
{*                                                                          *}
{****************************************************************************}
                   
              
CONST FuncDim    = 1; 
      NoOfCons   = 2;
      StateDim   = FuncDim+1;
      ShowScan   = TRUE;

      ah=1.0;    ac=1.0;
      P0=1.0;    
      dh=0.1;    dp=0.1;

TYPE FuncVarNum  = 1..FuncDim;
     StVarNum    = 1..StateDim;
     ConsVarNum  = 1..NoOfCons;
     FuncVec     = ARRAY[FuncVarNum] OF DOUBLE;
     StateVec    = ARRAY[StVarNum]   OF DOUBLE;
     ConsVec     = ARRAY[ConsVarNum] OF DOUBLE;



PROCEDURE GetFunction( VAR F:FuncVec;  VAR S:StateVec;  VAR C:ConsVec );
var Hst,Cst,Pst,dc,phi,Z,X1,X2,X3,X4,X5,X6,A1,A2,A3,H0:double;
BEGIN phi:=S[1]; dc:=S[2]; H0:=C[1];
      Hst:=dc*H0/(ac-dc);
      Z:=phi-dp*P0-ah*Hst;
      Pst:=Z+sqrt(Z*Z+4*dp*phi*P0);  Pst:=Pst/2/dp;
      Cst:=phi-dp*Pst-dh*Hst;  Cst:=Cst/dc;
      X1:=ah*Hst*P0/(P0+Pst)/(P0+Pst);
      X2:=ah*Pst/(Pst+P0);
      X3:=ac*Hst*Cst/(H0+Hst)/(H0+Hst);
      X4:=ac*Hst/(Hst+H0);
      X5:=ac*H0*Cst/(H0+Hst)/(H0+Hst);
      A1:=(dp+X1-X3);
      A2:=X1*X2+X5*X4-dp*X3-X1*X3;
      A3:=(dp+X1)*X5*X4;
      if C[2]>0 then F[1]:=A1*A2-A3 
         else if C[1]=0.0 then F[1]:=A1 
              else F[1]:=Cst;
      
END;


FUNCTION StateOK( VAR S:StateVec; VAR C:ConsVec ):BOOLEAN;

BEGIN StateOK:=TRUE;
END;
