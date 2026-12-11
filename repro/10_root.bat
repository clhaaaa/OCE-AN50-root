@echo off
setlocal
title OCE-AN50 以 root 执行命令
cd /d "%~dp0"
set "ADB=%~dp0..\adb.exe"
if not exist "%ADB%" set "ADB=adb"

if "%~1"=="" (
  echo 用法: 10_root.bat ^<命令^>
  echo   例: 10_root.bat id
  echo   例: 10_root.bat getprop ro.build.display.id
  exit /b 1
)

"%ADB%" push "%~dp0bin\hu" /data/local/tmp/hu >nul 2>&1
"%ADB%" shell chmod 755 /data/local/tmp/hu >nul 2>&1
"%ADB%" shell "/data/local/tmp/hu %*"
