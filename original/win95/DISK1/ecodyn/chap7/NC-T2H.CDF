{****************************************************************************}
{*                                                                          *}
{*                                 nc-t2h.cdf                               *}
{*                                                                          *}
{*                                                                          *}
{*   CONTOUR definition file for three-level nutrient cycling model with    *}
{*   linear plant functional response and type 2 herbivore functional       *}
{*   response.                                                              *}
{*                                                                          *}
{*   State Variables: S[1] <--> Total nutrient stock (S)                    *}
{*                    S[2] <--> Herbivore per-capita mortality (delta_h)    *}
{*                                                                          *}
{*   Parameters       C[1] <--> Plant attack rate (alpha_p)                 *}
{*                    C[2] <--  Signal - C[2]>0 computes stability bdry     *}
{*                                     - C[2]<=0 computes No SS bdry        *}
{*                                                                          *}
{*   Constants        P0 (1)    Half-sat. plant biomass for herb. uptake    *}
{*                    dp (0.1)  Plant background mortality                  *}
{*                    ah(1.1)   Herbivore max. uptake rate                  *}
{*                                                                          *}
{****************************************************************************}
                   
              
CONST FuncDim    = 1; 
      NoOfCons   = 2;
      StateDim   = FuncDim+1;
      ShowScan   = TRUE;

      P0=1.0;     ah=1.1;
      dp=0.1;     
     

TYPE FuncVarNum  = 1..FuncDim;
     StVarNum    = 1..StateDim;
     ConsVarNum  = 1..NoOfCons;
     FuncVec     = ARRAY[FuncVarNum] OF DOUBLE;
     StateVec    = ARRAY[StVarNum]   OF DOUBLE;
     ConsVec     = ARRAY[ConsVarNum] OF DOUBLE;



PROCEDURE GetFunction( VAR F:FuncVec;  VAR S:StateVec;  VAR C:ConsVec );
var Rmx,dh,Pst,Hst,ap:double;
BEGIN Rmx:=S[1]; dh:=S[2]; ap:=C[1];
      Pst:=dh*P0/(ah-dh);
      Hst:=(ap*(Rmx-Pst)-dp)/(ap+(ah-dh)/P0);
      if C[2]>0 then F[1]:=ap-(ah-dh)*(ah-dh)*Hst/ah/P0/P0
                else F[1]:=Hst;    
END;


FUNCTION StateOK( VAR S:StateVec; VAR C:ConsVec ):BOOLEAN;

BEGIN StateOK:=TRUE;
END;
