@echo off
setlocal
title RENTinMOTION Setup
echo RENTinMOTION Setup
echo Installing the Windows rental workspace for this user.
powershell.exe -NoProfile -File "%~dp0Manage-RENTinMOTION.ps1" -Action Install -Feed "%~dp0."
set "rim_result=%errorlevel%"
if not "%rim_result%"=="0" (
    echo Setup could not complete. See the message above.
) else (
    echo Open RENTinMOTION Connected from the Start menu to choose a workspace.
)
pause
exit /b %rim_result%
