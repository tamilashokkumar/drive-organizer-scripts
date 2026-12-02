@echo off
:: Run file organizer on F:, G:, H: drives
:: Usage: Run-Organize.bat [--dry-run] [--verbose]

set SCRIPT=D:\root\Organize-Drives.ps1
set ARGS=

for %%a in (%*) do (
    if "%%a"=="--dry-run" set ARGS=%ARGS% -DryRun
    if "%%a"=="--verbose" set ARGS=%ARGS% -Verbose
)

echo ==========================================
echo  File Organizer for F: G: H:
echo ==========================================
echo.
echo Drives: F:, G:, H:
echo Script: %SCRIPT%
echo Args: %ARGS%
echo.
echo WARNING: This will MOVE files into organized folders.
echo Run with --dry-run first to preview changes.
echo.
if "%ARGS%"=="" (
    choice /C YN /M "Continue with actual organization?"
    if errorlevel 2 goto :eof
)

powershell -ExecutionPolicy Bypass -File "%SCRIPT%" -Drives @('F:','G:','H:') %ARGS%

echo.
echo Done. Press any key to exit...
pause >nul