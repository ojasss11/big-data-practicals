@echo off
setlocal
echo ============================================================
echo   Practical 01 - HDFS Operations (1-Click Runner)
echo ============================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\run_hdfs_lab.ps1"
set "EXIT_CODE=%ERRORLEVEL%"
if "%EXIT_CODE%"=="0" (
    echo.
    echo Opening NameNode Web UI: http://localhost:9870 ...
    start "" "http://localhost:9870"
) else (
    echo.
    echo Practical 01 finished with errors ^(exit code %EXIT_CODE%^).
)
echo.
pause
exit /b %EXIT_CODE%

