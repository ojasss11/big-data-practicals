@echo off
setlocal
echo ============================================================
echo   Practical 10 - Federated Learning for Edge (1-Click)
echo ============================================================
jupyter nbconvert --to notebook --execute --inplace "%~dp0notebooks\Practical_10_BDFDS.ipynb"
set "EXIT_CODE=%ERRORLEVEL%"
if "%EXIT_CODE%"=="0" (
    echo.
    echo Practical 10 executed successfully ^(8/8 checks passed^).
) else (
    echo.
    echo Practical 10 failed ^(exit code %EXIT_CODE%^). Ensure numpy, scikit-learn, and jupyter are installed.
)
echo.
pause
exit /b %EXIT_CODE%
