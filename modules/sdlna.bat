@echo off && call %PATH_UTILS%\init.bat %1

dotnet build ^
--nologo ^
--force ^
--no-incremental ^
--tl:on ^
--configuration Release ^
-t:"Clean;sdlna"

call do_php %PATH_UTILS%\sub\version.php %1 %PATH_SRC%\%1\sdlna\bin\Release\net10.0\sdlna.exe