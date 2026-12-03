@echo off
title VER-IT Software Installer
cd /d "%~dp0"

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo.
    echo   Starte neu mit Administratorrechten ...
    powershell -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

if not exist "modules\" (
    echo.
    echo   FEHLER: Ordner "modules" fehlt!
    echo   Bitte den KOMPLETTEN Ordner kopieren, nicht nur die .ps1
    echo.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-software.ps1"
pause
