@echo off
setlocal
set "GODOT_EXE=Godot_v4.7.2-stable_win64.exe"
if exist "%~dp0%GODOT_EXE%" (
    start "" "%~dp0%GODOT_EXE%" --path "%~dp0."
    exit /b
)
if exist "%~dp0..\tools\godot\%GODOT_EXE%" (
    start "" "%~dp0..\tools\godot\%GODOT_EXE%" --path "%~dp0."
    exit /b
)
where /q godot.exe
if not errorlevel 1 (
    start "" godot.exe --path "%~dp0."
    exit /b
)
echo Godot not found. Put %GODOT_EXE% next to this file,
echo add godot.exe to PATH, or open project.godot in Godot 4.7.
pause
exit /b 1
