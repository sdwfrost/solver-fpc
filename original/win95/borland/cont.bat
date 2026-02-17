ECHO OFF
CLS
IF Exist Contour.exe Rename Contour.exe Hold.exe
BPC -CW Contour.pas -$N+ -$M30000,8192
ECHO.
IF Exist Contour.exe IF Exist HOLD.exe DEL Hold.exe
IF Exist Contour.def DEL Contour.Def
IF Exist Contour.pas DEL Contour.pas
PAUSE
ECHO ON
CLS
