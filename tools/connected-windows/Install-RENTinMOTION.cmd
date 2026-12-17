@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0Manage-RENTinMOTION.ps1" -Action Install -Feed "%~dp0."
set "rim_result=%errorlevel%"
if not "%rim_result%"=="0" echo Installation stopped. See the error above.
pause
exit /b %rim_result%
