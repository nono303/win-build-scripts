@echo off
set J8_TEST=no

setlocal enabledelayedexpansion
set argCount=0
for %%x in (%*) do (
   set /A argCount+=1
   set "argVec[!argCount!]=%%~x"
)
for /L %%i in (2,1,%argCount%) do (
	if /I "!argVec[%%i]!"=="j8"		set J8_TEST=yes
)

FOR /F "tokens=* USEBACKQ" %%F in (`do_php %PATH_UTILS%\sub\version.php mod_zstd`) do (set MOD_ZSTD_VERSION=%%F)
set MOD_ZSTD_PATH=%PATH_SRC%\%1
set MOD_ZSTD_RELEASE=%MSVC_DEPS%-%ARCH%%AVXB%
if not exist %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\. mkdir %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%
if NOT "%C_STD_VER%"=="" (set __CNFC=/std:c%C_STD_VER%)

FOR /F "tokens=* USEBACKQ" %%F in (`do_php %PATH_UTILS%\sub\version.php zstd`) do (set ZSTD_VERSION=%%F)
FOR /F "tokens=* USEBACKQ" %%F in (`do_php %PATH_UTILS%\sub\version.php httpd`) do (set HTTPD_VERSION=%%F)

if not exist %PATH_INSTALL%\bin\liblzma.dll	(call go.bat liblzma NOLOG)
if not exist %PATH_INSTALL%\bin\libz.dll	(call go.bat zlib NOLOG)
if not exist %PATH_INSTALL%\bin\libzstd.dll	(call go.bat zstd NOLOG)

cl.exe /nologo ^
-IC:\sdk\release\vs18_x64-avx2\include ^
/DWIN32 /DNDEBUG /D_WINDOWS ^
/Gw /Gy /Zc:inline /O2 /Ob3 /Oi /Ot /Oy /Zf /Zi /FS /GL /MP%NUMBER_OF_PROCESSORS% /cgthreads8 /w ^
%AVX% %__CNFC% ^
-DLONG_NAME="mod_zstd for Apache HTTP Server" ^
-DBIN_NAME=mod_zstd.so ^
/Fo%MOD_ZSTD_PATH%\releases\mod_zstd.c.obj ^
/Fd%MOD_ZSTD_PATH%\releases\ ^
-c %MOD_ZSTD_PATH%\mod_zstd.c

link.exe /NOLOGO ^
%MOD_ZSTD_PATH%\releases\mod_zstd.c.obj ^
/out:%MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.so ^
/implib:%MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.lib ^
/pdb:%MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.pdb ^
/dll /machine:%ARCH% /DEBUG /LTCG /OPT:REF,ICF ^
%PATH_INSTALL%\lib\libzstd.lib ^
C:\sdk\release\vs18_x64-avx2\lib\libhttpd.lib ^
C:\sdk\release\vs18_x64-avx2\lib\libapr-1.lib ^
C:\sdk\release\vs18_x64-avx2\lib\libaprutil-1.lib

call %PATH_UTILS%\fileutils rm %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.exp
call %PATH_UTILS%\fileutils rm %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.lib
echo.
call do_php %PATH_UTILS%\sub\version.php %1 %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.so "httpd:%HTTPD_VERSION% libzstd:%ZSTD_VERSION%"

if "%J8_TEST%"=="yes" (
	call C:\bin\wscc_sysinternals\pskill httpd
	call %PATH_UTILS%\fileutils rm S:/httpd/modules/mod_zstd.*
	call %PATH_UTILS%\fileutils cp %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\mod_zstd.* S:\httpd\modules\*
	net start Apache2.4
) else (
	if exist %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%.zip call %PATH_UTILS%\fileutils rm %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%.zip
	call %PATH_UTILS%\fileutils cp %PATH_INSTALL%\bin\libzstd.pdb %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\*
	call %PATH_UTILS%\fileutils cp %PATH_INSTALL%\bin\libzstd.dll %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\*
	%BIN_SEVENZ% a -tzip -y -ba -bso1 %MOD_ZSTD_PATH%\releases\%1-%MOD_ZSTD_VERSION%_%MOD_ZSTD_RELEASE%.zip %MOD_ZSTD_PATH%\releases\%MOD_ZSTD_RELEASE%\*.*
	if %AVXECHO%==avx2 if %MSVC_VER%==18 if %ARG_ALL%==1 call go bininfo %MOD_ZSTD_PATH%\releases recurse checkavx updaterc ext:dll-so
)
