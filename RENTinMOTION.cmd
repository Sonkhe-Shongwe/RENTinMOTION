@echo off
setlocal
python -B "%~dp0tools\ldw_oneclick.py"
if errorlevel 1 (
    echo RENTinMOTION did not complete. Read the first error above.
    pause
    exit /b 1
)
