@echo off
rem ============================================================
rem  Magisk 模块一键安装 (OCE-AN50 / live 模式)
rem  用法: 21_install_module.bat 模块.zip
rem  前提: 已跑过 20_magisk.bat (magiskd 在运行, su 可用)
rem ============================================================
setlocal
set ADB=%~dp0bin\adb.exe
set ZIP=%~f1

if "%ZIP%"=="" (
  echo [!] 用法: 21_install_module.bat 模块.zip
  echo     例如: 21_install_module.bin C:/downloads/Riru-v27.zip
  exit /b 1
)
if not exist "%ZIP%" (
  echo [!] 找不到文件: %ZIP%
  exit /b 1
)

echo [1/3] 检查设备与 magiskd...
"%ADB%" devices | findstr /r /c:"device$" >nul || (
  echo [!] 没有检测到设备, 请连接手机
  exit /b 1
)
"%ADB%" shell "su -c id" >nul 2>&1 || (
  echo [!] su 不可用, 请先跑 20_magisk.bat 安装 Magisk
  exit /b 1
)

echo [2/3] 推送模块: %ZIP%
"%ADB%" push "%ZIP%" /data/local/tmp/module.zip >nul

echo [3/3] 安装模块...
"%ADB%" shell "su -c '/debug_ramdisk/magisk --install-module /data/local/tmp/module.zip'"
if errorlevel 1 (
  echo [!] 安装失败, 请看上面的报错
  exit /b 1
)

echo.
echo [√] 安装完成. 已装模块列表:
"%ADB%" shell "su -c 'ls /data/adb/modules/ 2>/dev/null'"
echo.
echo 提示: live 模式下重启后 Magisk 与模块都会失效,
echo       重启后重跑 20_magisk.bat 再装一次模块即可.
pause
