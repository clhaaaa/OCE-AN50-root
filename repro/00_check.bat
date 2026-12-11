@echo off
title OCE-AN50 状态检查
cd /d "%~dp0"
set "ADB=%~dp0..\adb.exe"
if not exist "%ADB%" set "ADB=adb"

echo ============================================================
echo   OCE-AN50 (Mate 40E) 状态检查
echo ============================================================

"%ADB%" devices -l
echo.

echo   机型/系统/平台:
"%ADB%" shell "getprop ro.product.model; getprop ro.build.display.id; getprop ro.board.platform"
echo.
echo   内核: %KVER%
"%ADB%" shell "cat /proc/version"
echo.
echo   boot_id / uptime:
"%ADB%" shell "cat /proc/sys/kernel/random/boot_id; cat /proc/uptime"
echo.

echo   --- ashmem 节点 (OCE: shell 可用的是 /dev/ashmem^<boot_id^>, 10:118) ---
"%ADB%" shell "ls -l /dev/ashmem* 2>&1"
echo.

echo   --- exploit 残留 ---
"%ADB%" shell "ls -l /data/local/tmp/exp.log /data/local/tmp/.cve_miscfops_poison 2>&1"
echo.

echo   --- root 通道 (hu) ---
"%ADB%" push "%~dp0bin\hu" /data/local/tmp/hu >nul 2>&1
"%ADB%" shell chmod 755 /data/local/tmp/hu >nul 2>&1
"%ADB%" shell "/data/local/tmp/hu -c id" 2>&1
echo.

echo   --- 最近一次 exploit 日志尾部 ---
"%ADB%" shell "tail -8 /data/local/tmp/exp.log 2>&1"
echo.

echo ============================================================
echo   判定:
echo     * hu 输出 uid=0(root)        -^> 已经是 root
echo     * .cve_miscfops_poison 存在   -^> 本 boot 内不能重跑, 需重启
echo     * boot_id 被改写是正常的       -^> 本方案会写它, 重启即恢复
echo ============================================================
echo.
pause
