@echo off
setlocal
set "DATA=C:\xampp\mysql\data"
set "MYSQLD=C:\xampp\mysql\bin\mysqld.exe"
set "INI=C:\xampp\mysql\bin\my.ini"

echo ============================================================
echo   Rihla - MySQL Aria log recovery
echo ============================================================
echo.

echo [1/4] Stopping any running mysqld...
taskkill /F /IM mysqld.exe >nul 2>&1
timeout /t 3 >nul

echo [2/4] Backing up (renaming) the Aria redo log files...
if exist "%DATA%\aria_log_control" (
  if exist "%DATA%\aria_log_control.bak" del /f /q "%DATA%\aria_log_control.bak"
  ren "%DATA%\aria_log_control" "aria_log_control.bak"
  echo     renamed: aria_log_control  -^> aria_log_control.bak
)
if exist "%DATA%\aria_log.00000001" (
  if exist "%DATA%\aria_log.00000001.bak" del /f /q "%DATA%\aria_log.00000001.bak"
  ren "%DATA%\aria_log.00000001" "aria_log.00000001.bak"
  echo     renamed: aria_log.00000001 -^> aria_log.00000001.bak
)

echo [3/4] Starting MySQL (port 3307)...
start "" "%MYSQLD%" --defaults-file="%INI%"
timeout /t 9 >nul

echo [4/4] Last lines of mysql_error.log:
echo ------------------------------------------------------------
powershell -NoProfile -Command "Get-Content '%DATA%\mysql_error.log' -Tail 15"
echo ------------------------------------------------------------
echo.
echo If you see 'ready for connections' above, the fix SUCCEEDED.
echo If you still see 'Aborting', send me this log text.
echo.
pause
endlocal
