@echo off
setlocal
title MICROVERSE IPA Build
cls
echo # MICROVERSE IPA BUILD SYSTEM
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0BUILD_IPA.ps1"
set "BUILD_EXIT=%ERRORLEVEL%"

echo.
if not "%BUILD_EXIT%"=="0" (
    echo BUILD FAILED
    echo Details: build\reports\VALIDATION_REPORT.md
    echo.
    pause
    exit /b %BUILD_EXIT%
)

echo BUILD SUCCESSFUL
echo Your IPA artifact or build status is available on GitHub Actions.
echo.
pause
exit /b 0
