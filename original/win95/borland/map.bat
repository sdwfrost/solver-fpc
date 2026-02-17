ECHO OFF
CLS
IF Exist Mapper.exe Rename Mapper.exe Hold.exe
BPC -CW Mapper.pas -$N+ /$M30000,8192
ECHO.
IF Exist Mapper.exe IF Exist HOLD.exe DEL Hold.exe
IF Exist Map.def DEL Map.Def
IF Exist Mapper.pas DEL Mapper.pas
PAUSE
ECHO ON
CLS
