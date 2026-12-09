@echo off
setlocal
echo ============================================================
echo   Practical 05 - HiveQL Analytics ^& Partitioning (1-Click)
echo ============================================================
jupyter nbconvert --to notebook --execute --inplace "%~dp0notebooks\Practical_5_BDFDS.ipynb"
set "EXIT_CODE=%ERRORLEVEL%"
if "%EXIT_CODE%"=="0" (
    echo.
    echo Practical 05 executed successfully ^(13/13 checks passed^).
) else (
    echo.
    echo Practical 05 failed ^(exit code %EXIT_CODE%^). Ensure duckdb, pandas, numpy, and jupyter are installed.
)
echo.
pause
exit /b %EXIT_CODE%
