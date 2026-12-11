@echo off
setlocal enabledelayedexpansion
title OCE-AN50 Magisk 31.1 安装 (上游完整流程, 含 Zygisk)
cd /d "%~dp0"

set "ADB=%~dp0..\adb.exe"
if not exist "%ADB%" set "ADB=adb"
set "RDIR=/data/local/tmp/magisk-adb"
set "PB=%~dp0bin\magisk-payload"

echo ============================================================
echo    OCE-AN50 (Mate 40E) Magisk 31.1 安装 - 上游完整流程
echo ============================================================
echo    Zygisk    : 默认启用 (上游流程自动预置 zygisk=1)
echo    修复      : 黑屏缺陷已于 2026-12-11 修复 (ASHMEM_FOPS_OFF 偏移错, 见 docs)
echo    实测      : 安装/su/管理器 UI/图形 全部正常, 屏幕不再变黑
echo ============================================================
echo.

rem ---------- 0. 设备 ----------
"%ADB%" get-state >nul 2>&1
if errorlevel 1 goto :NODEV

rem ---------- 1. 需要已有 root ----------
echo ---------- [1] 检查 root ----------
"%ADB%" shell "/data/local/tmp/hu -c id" > "%TEMP%\oce_id.txt" 2>nul
findstr /c:"uid=0" "%TEMP%\oce_id.txt" >nul 2>&1
if errorlevel 1 (
  echo   [X] 没有 root 通道: 先跑 一键root.bat
  goto :END
)
echo   [OK] root 通道正常

rem ---------- 2. 二次确认 ----------
echo.
echo   [!] 流程说明: 会 stop/start zygote (屏幕黑一下再回来, 约 1 分钟).
echo       黑屏缺陷已修复 (2026-12-11), 实测图形/root/Magisk/Zygisk/LSPosed 全部正常.
echo.
set "GO="
set /p "GO=确认继续? 输入 y 回车: "
if /i not "%GO%"=="y" goto :END

rem ---------- 3. 推 payload ----------
echo.
echo ---------- [2] 推送 payload ----------
"%ADB%" shell mkdir -p %RDIR%/assets >nul 2>&1
for %%f in ("%PB%\arm64-v8a\*") do "%ADB%" push "%%~ff" "%RDIR%/%%~nxf" >nul 2>&1
for %%f in ("%PB%\assets\*.sh") do "%ADB%" push "%%~ff" "%RDIR%/assets/%%~nxf" >nul 2>&1
"%ADB%" push "%~dp0bin\magisk-43499-device.sh" "%RDIR%/setup.sh" >nul 2>&1
"%ADB%" push "%~dp0bin\magisk-prep.sh" "%RDIR%/prep.sh" >nul 2>&1
"%ADB%" push "%~dp0bin\magisk-run.sh"  "%RDIR%/run.sh" >nul 2>&1
"%ADB%" push "%~dp0bin\magisk-grant.sh" "%RDIR%/grant.sh" >nul 2>&1
echo   payload 已就位

rem ---------- 4. 安装 ----------
echo.
echo ---------- [3] live 安装 (含 zygote 重启, 屏幕会黑一下) ----------
"%ADB%" shell "/data/local/tmp/hu -c 'chmod -R 755 %RDIR%'" >nul 2>&1
"%ADB%" shell "/data/local/tmp/hu sh %RDIR%/setup.sh up"

rem ---------- 5. 验证 ----------
echo.
echo ---------- [4] 验证 ----------
echo   magisk 版本:
"%ADB%" shell "/data/local/tmp/hu /debug_ramdisk/magisk -v"
echo   授权 shell(2000):
"%ADB%" shell "/data/local/tmp/hu -f %RDIR%/grant.sh"
echo   su 自检:
"%ADB%" shell "su -c id" 2>nul
"%ADB%" shell "/debug_ramdisk/su -c id" 2>nul

rem ---------- 6. 稳定性观察 ----------
echo.
echo ---------- [5] 稳定性观察 30 秒 ----------
echo   前:
"%ADB%" shell "pidof system_server; pidof surfaceflinger; cat /proc/uptime"
ping -n 32 127.0.0.1 >nul
echo   后:
"%ADB%" shell "pidof system_server; pidof surfaceflinger; cat /proc/uptime"
echo.
echo   如果 pid 变了或 uptime 归零, 说明系统刚重启过 -> 立刻 adb reboot 回到干净状态.

rem ---------- 7. 管理器 ----------
echo.
echo ---------- [6] 安装管理器 APK ----------
"%ADB%" install -r "%~dp0bin\Magisk-31.1.apk"

echo.
echo ============================================================
echo   结束. 复查:
echo     10_root.bat id
echo     adb shell /debug_ramdisk/magisk -v
echo   重启后失效, 每次开机要重跑: 一键root.bat 然后 20_magisk.bat
echo ============================================================
goto :END

:NODEV
echo   [X] 找不到设备: 确认 USB 调试已开、已授权、屏幕已解锁
echo       如果手机停在 "修复模式/恢复" 界面, 先在屏幕上点 "重启"

:END
echo.
pause
exit /b 0
