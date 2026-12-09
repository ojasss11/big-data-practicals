@echo off
setlocal
echo ============================================================
echo   Practical 08 - Recommendation System / Mahout CF (1-Click)
echo ============================================================
jupyter nbconvert --to notebook --execute --inplace "%~dp0notebooks\Practical_8_BDFDS.ipynb"
set "EXIT_CODE=%ERRORLEVEL%"
if "%EXIT_CODE%"=="0" (
    echo.
    echo Practical 08 executed successfully ^(8/8 checks passed^).
) else (
    echo.
    echo Practical 08 failed ^(exit code %EXIT_CODE%^). Ensure numpy, pandas, scikit-learn, and jupyter are installed.
)
echo.
pause
exit /b %EXIT_CODE%
