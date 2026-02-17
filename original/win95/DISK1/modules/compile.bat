@echo off
tpcw %1win31\win31.pas /$N+ /e..\modules /$m20000,8192
tpcw %1win31\lzexpand.pas /$N+ /e..\modules /$m20000,8192
tpcw turbop.pas /$N+ /u..\modules /$m20000,8192
tpcw mswinlib.pas /$N+ /u..\modules /$m20000,8192
tpcw plotlib.pas /$N+ /u..\modules /$m20000,8192
tpcw psplot.pas /$N+ /u..\modules /$m20000,8192
tpcw matrix.pas /$N+ /u..\modules /$m20000,8192
tpcw mxfiler.pas /$N+ /u..\modules /$m20000,8192
tpcw drivlib.pas /$N+ /u..\modules /$m20000,8192

