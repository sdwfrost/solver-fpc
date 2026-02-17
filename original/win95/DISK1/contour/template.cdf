{****************************************************************************}
{*                                                                          *}
{*                                                                          *}
{*                                                                          *}
{*                                                                          *}
{*                                                                          *}
{****************************************************************************}
                   
              
CONST FuncDim    = 
      NoOfCons   =

      StateDim   = FuncDim+1;

      ShowScan   = TRUE;

TYPE FuncVarNum  = 1..FuncDim;
     StVarNum    = 1..StateDim;
     ConsVarNum  = 1..NoOfCons;
     FuncVec     = ARRAY[FuncVarNum] OF DOUBLE;
     StateVec    = ARRAY[StVarNum]   OF DOUBLE;
     ConsVec     = ARRAY[ConsVarNum] OF DOUBLE;



PROCEDURE GetFunction( VAR F:FuncVec;  VAR S:StateVec;  VAR C:ConsVec );

BEGIN
END;


FUNCTION StateOK( VAR S:StateVec; VAR C:ConsVec ):BOOLEAN;

BEGIN StateOK:=TRUE;
END;
