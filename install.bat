@echo off
chcp 65001 >nul
title vMix RU — Установщик русской локализации для vMix 28

:menu
cls
echo.
echo   ======================================================
echo     vMix RU — Русская локализация для vMix 28
echo     https://github.com/Lasckuer/vMix-ru
echo   ======================================================
echo.
echo     [1] Установить / обновить русификатор vMix RU
echo     [2] Проверить статус установки
echo     [3] Откатить к оригинальному переводу vMix
echo     [0] Выход
echo.
set /p choice="  Выберите действие [1/2/3/0]: "

if "%choice%"=="1" goto install
if "%choice%"=="2" goto status
if "%choice%"=="3" goto uninstall
if "%choice%"=="0" exit /b 0
goto menu

:install
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
echo.
pause
goto menu

:status
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Status
echo.
pause
goto menu

:uninstall
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Uninstall
echo.
pause
goto menu
