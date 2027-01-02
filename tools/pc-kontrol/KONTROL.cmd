@echo off
title Bilgisayar kontrolu
net session >nul 2>&1
if %errorlevel%==0 goto calis
if "%1"=="izinsiz" goto calis
powershell -NoProfile -Command "try { Start-Process -FilePath '%~f0' -Verb RunAs -ErrorAction Stop } catch { Start-Process -FilePath '%~f0' -ArgumentList 'izinsiz' }"
exit /b
:calis
powershell -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0kontrol.ps1"
if errorlevel 1 pause
