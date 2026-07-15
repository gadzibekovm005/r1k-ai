@echo off
chcp 65001 >nul
setlocal

set "ROOT=%~dp0"
cd /d "%ROOT%"

if not exist ".venv\Scripts\pythonw.exe" (
    echo [ERROR] The environment is not installed. Run install.bat first.
    pause
    exit /b 1
)

set "XDG_CACHE_HOME=%ROOT%cache"
set "HF_HOME=%ROOT%cache\huggingface"

start "" "%ROOT%.venv\Scripts\pythonw.exe" "%ROOT%whisper_qt_gui.py"
exit /b 0
