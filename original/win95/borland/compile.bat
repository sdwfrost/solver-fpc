@echo off
bpc -cw turbop.pas -$N+ -u..\modules
bpc -cw mswinlib.pas -$N+ -u..\modules
bpc -cw plotlib.pas -$N+ -u..\modules
bpc -cw psplot.pas -$N+ -u..\modules
bpc -cw matrix.pas -$N+ -u..\modules
bpc -cw mxfiler.pas -$N+ -u..\modules
bpc -cw drivlib.pas -$N+ -u..\modules

