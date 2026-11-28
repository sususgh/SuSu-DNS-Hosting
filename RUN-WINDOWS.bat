@echo off
setlocal
cd /d "%~dp0"
echo ==========================================
echo SuSu DNS - Windows host preparation
echo ==========================================
echo This prepares Docker prerequisites only.
echo It does NOT install the SuSu DNS application.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\prepare-windows.ps1"
if errorlevel 1 (
  echo.
  echo Preparation failed. Read the error above.
  pause
  exit /b 1
)
echo.
echo Finished. If Docker Desktop was installed, launch it and reboot if requested.
pause
