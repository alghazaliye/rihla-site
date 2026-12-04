@echo off
chcp 65001 >nul
setlocal
set "DST=C:\xampp\mysql\data\mysql"
set "SRC=C:\xampp\mysql\backup\mysql"
set "BK=C:\xampp\mysql\_proxies_priv_corrupt_backup"

echo ==================================================
echo   Rihla - Fix corrupt mysql.proxies_priv (Aria)
echo ==================================================
echo.
echo [IMPORTANT] Make sure MySQL is STOPPED in XAMPP Control Panel,
echo             otherwise the files will be locked.
echo.
pause

if not exist "%BK%" mkdir "%BK%"

echo.
echo [1/2] Backing up corrupt files to %BK% ...
move /Y "%DST%\proxies_priv.MAD" "%BK%\proxies_priv.MAD.corrupt" >nul
move /Y "%DST%\proxies_priv.MAI" "%BK%\proxies_priv.MAI.corrupt" >nul
move /Y "%DST%\proxies_priv.frm" "%BK%\proxies_priv.frm.corrupt" >nul

echo [2/2] Restoring pristine files from %SRC% ...
copy /Y "%SRC%\proxies_priv.MAD" "%DST%\proxies_priv.MAD" >nul
copy /Y "%SRC%\proxies_priv.MAI" "%DST%\proxies_priv.MAI" >nul
copy /Y "%SRC%\proxies_priv.frm" "%DST%\proxies_priv.frm" >nul

echo.
echo Result:
dir /b "%DST%\proxies_priv.*"
echo.
echo Done. Now click "Start" for MySQL in XAMPP Control Panel.
echo.
pause
