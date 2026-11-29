@echo off
setlocal
cd /d "%~dp0"
echo ==========================================
echo SuSu DNS - Windows installation
echo ==========================================
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\prepare-windows.ps1"
if errorlevel 1 (
  echo Preparation failed. If Docker Desktop was just installed, launch it and rerun this file.
  pause
  exit /b 1
)
docker info >nul 2>&1
if errorlevel 1 (
  echo Docker Desktop is not ready. Start it, then rerun RUN-WINDOWS.bat.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install.ps1"
if errorlevel 1 (
  echo Installation failed. Read the error above.
  pause
  exit /b 1
)
echo Installation command finished. Check http://127.0.0.1:8080
pause
