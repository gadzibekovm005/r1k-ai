@echo off
chcp 65001 >nul
setlocal

set "ROOT=%~dp0"
cd /d "%ROOT%"

echo ==================================================
echo   R1k AI - installation
echo ==================================================

if not exist "requirements.txt" (
    echo [ERROR] requirements.txt was not found.
    pause
    exit /b 1
)

if exist ".venv\Scripts\python.exe" goto :install_packages

set "PYTHON_CMD="
where py >nul 2>&1
if not errorlevel 1 (
    py -3.12 -c "import sys" >nul 2>&1
    if not errorlevel 1 set "PYTHON_CMD=py -3.12"
    if defined PYTHON_CMD goto :create_venv

    py -3.11 -c "import sys" >nul 2>&1
    if not errorlevel 1 set "PYTHON_CMD=py -3.11"
    if defined PYTHON_CMD goto :create_venv
)

where python >nul 2>&1
if not errorlevel 1 (
    python -c "import sys; raise SystemExit(0 if (3, 11) <= sys.version_info[:2] <= (3, 12) else 1)" >nul 2>&1
    if not errorlevel 1 set "PYTHON_CMD=python"
)

if not defined PYTHON_CMD (
    echo [ERROR] Python 3.11 or 3.12 x64 was not found.
    echo Install it from https://www.python.org/downloads/windows/
    echo During installation enable "Add Python to PATH".
    pause
    exit /b 1
)

:create_venv
echo [1/4] Creating isolated environment .venv ...
%PYTHON_CMD% -m venv ".venv"
if errorlevel 1 goto :failed

:install_packages
echo [2/4] Updating pip ...
".venv\Scripts\python.exe" -m pip install --upgrade pip
if errorlevel 1 goto :failed

echo [3/4] Installing application dependencies ...
".venv\Scripts\python.exe" -m pip install -r requirements.txt
if errorlevel 1 goto :failed

echo [4/4] Running startup check ...
set "QT_QPA_PLATFORM=offscreen"
".venv\Scripts\python.exe" whisper_qt_gui.py --smoke-test
set "QT_QPA_PLATFORM="
if errorlevel 1 goto :failed

echo.
echo [OK] Installation completed.
echo Start the program with "R1k AI.vbs".
pause
exit /b 0

:failed
echo.
echo [ERROR] Installation did not complete.
echo Check the messages above and docs\TROUBLESHOOTING.md.
pause
exit /b 1
