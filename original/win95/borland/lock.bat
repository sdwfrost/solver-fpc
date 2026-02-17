ECHO OFF
CLS
IF Exist Locker.exe Rename Locker.exe Hold.exe
BPC -CW Locker.pas -$N+ -$M30000,8192
ECHO.
IF Exist Locker.exe IF Exist HOLD.exe DEL Hold.exe
IF Exist Map.def DEL Map.Def
IF Exist Map.exc DEL Map.exc
IF Exist Locker.pas DEL Locker.pas
PAUSE
ECHO ON
CLS
