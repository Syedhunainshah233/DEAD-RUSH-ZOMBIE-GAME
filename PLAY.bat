@echo off
rem Double click: game chalu. Har dafa nayi tasveerein khud import ho jati hain.
cd /d "%~dp0"
set "GODOT=%~dp0..\Godot_v4.8-stable_win64.exe"
set "GODOTC=%~dp0..\Godot_v4.8-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot nahi mila. Is folder ko Godot wale folder ke andar rakhein.
  pause
  exit /b 1
)
echo Tayyari ho rahi hai. Pehli dafa thora zyada waqt lagta hai...
"%GODOTC%" --headless --path "%~dp0." --import >nul 2>&1
start "" "%GODOT%" --path "%~dp0."
