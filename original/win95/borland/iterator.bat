ECHO OFF
CLS
IF Exist Iterator.exe Rename Iterator.exe IHold.exe
BPC -CW  Iterator.pas -$N+ /$M30000,8192
ECHO.
IF Exist Iterator.exe IF Exist IHOLD.exe DEL IHold.exe
IF Exist IterDefs.Inc DEL IterDefs.Inc
IF Exist IterCons.Inc DEL IterCons.Inc
IF Exist Iterator.pas DEL Iterator.pas
PAUSE
ECHO ON
CLS
