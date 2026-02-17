ECHO OFF
CLS
IF Exist Solver.exe Rename Solver.exe SHold.exe
BPC -cw Solver.pas -$N+ -$M30000,8192
ECHO.
IF Exist Solver.exe IF Exist SHOLD.exe DEL SHold.exe
IF Exist SolvDefs.Inc DEL SolvDefs.Inc
IF Exist SolvCons.Inc DEL SolvCons.Inc
IF Exist SolvSwch.Inc DEL SolvSwch.Inc
IF Exist SolvInt.Slv DEL SolvInt.Slv
IF Exist Solver.Pas DEL Solver.Pas
PAUSE
ECHO ON
CLS
