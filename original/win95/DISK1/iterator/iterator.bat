ECHO OFF
CLS
IF Exist Iterator.exe Rename Iterator.exe IHold.exe
TPCW Iterator.pas /$N+ /$M30000,8192
ECHO.
IF Exist Iterator.exe IF Exist IHOLD.exe DEL IHold.exe
IF Exist IterDefs.Inc DEL IterDefs.Inc
IF Exist IterCons.Inc DEL IterCons.Inc
IF Exist Iterator.Pas DEL Iterator.Pas
PAUSE
ECHO ON
CLS
