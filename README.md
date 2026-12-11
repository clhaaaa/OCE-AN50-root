# Mate 40E (OCE-AN50) 一键 root — CVE-2026-43499 移植包

> 设备：HUAWEI Mate 40E **OCE-AN50** / 麒麟 **990E** / HarmonyOS **4.2.0.192**
> 内核：Linux **5.10.43** aarch64（2025-10-14 构建）
> 来源：[djakh564/LIO-AL00-Proot](https://github.com/djakh564/LIO-AL00-Proot)（Mate 30 Pro 4G / 麒麟 990 5G 版）

## 一句话结论

**在 990E 上不需要改任何偏移值。** LIO-AL00 的整张 offset 表在 OCE-AN50 上逐项实测通过，
本次移植改的是「怎么找到 ashmem 节点」这一处设备差异，加上构建/脚本。

## 用法

```
1) 00_check.bat          看状态（设备、内核、ashmem 节点、是否已 root）
2) 一键root.bat          提权（默认 3 轮，失败会自动重启重试）
3) 10_root.bat id        以 root 执行命令
4) 20_magisk.bat         Magisk 31.1 安全模式安装（能装上，但屏幕会黑，见「已知限制」）
```

`10_root.bat` 后面的词会整串交给 root 上下文执行，带参数直接跟：

```
10_root.bat ls -l /data/local/tmp
10_root.bat getprop ro.build.display.id
```

（注意 `hu -c` 只吃一个参数，所以脚本走的是 `hu <cmd...>` 拼接路径，别自己加 `-c`。）

要求：USB 调试已开、已授权本机、屏幕已解锁。**不需要** root、不需要解 BL。

成功判据：

```
10_root.bat id
# uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell) context=u:r:shell:s0
```

## 已经在真机上验证过的事实

设备侧 KASLR：`base=0xffffffdde5480000`（slide `0x1dd5480000`，512 KiB 粒度）。

| 验证项 | 证据 |
|---|---|
| KASLR 泄漏 | tracefs `sched_blocked_reason`：`worker_thread+0x590/0x960`、`rcu_gp_kthread+0xb40/0x1aa8`，**符号 size 与 LIO 表一致**，互证出同一 base |
| 写原语 | 把 `boot_id` 缓冲写成自身地址，回读 UUID 与写入值逐字节一致 |
| 任意读 | 读 `init_task+0x810` 得到 `"swapper/"` → `INIT_TASK_OFF` / `TS_COMM_OFF` 正确 |
| fake fops / CFI | `probe SET_NAME=0/0 GET_NAME=0/0`、`cfi write ret=35`、`cfi read ret=35`、`misc_fops` 恢复成 `ashmem_fops` |
| task/cred | `comm="swapper/..."`、`pid=tgid=0`、`real_cred==cred==init_cred`、`tasks.next/prev` 合法 |
| per-cpu / cred_jar | `cred_jar=0xffffff801f101e00`、8 个 `per_cpu_offset[]` 全部合法 |
| SELinux | `hvc3: redirect live (nprim=3816 nodes=10 ALL permissive)` |
| root | `uid=0`、`CapEff=000001ffffffffff`、`mount -t tmpfs` 成功（enforcing 下必失败） |
| 成功率 | 单次成功约 15 s；**冷启动实测：第 1 轮在 CFI 阶段失败，自动重启后第 2 轮首次尝试即成功** |

## OCE 与 LIO 的真实差异（本次改的两处）

1. **ashmem 节点**：Mate 40E 上 shell 能打开的是 `/dev/ashmem<boot_id>`
   （label `ashmem_libcutils_device`，misc **10:118**）；`/dev/ashmem` 是
   `ashmem_device`，shell 打不开。而 `/dev/hwlog_exception` 也是 **10:117** 且
   shell 能开，原扫描逻辑会误选它 → 后续 pread/ioctl 全打到 hwlog 上。
   - 修正：扫描时只认设备名 `ashmem*`；并新增 `ASHMEM_NODE` 环境变量覆盖。
2. **boot_id 会被本方案改写**（写回 ctl_table 地址，LIO 文档里 `e5ff-ffff` 就是这个
   痕迹）。boot_id 一变，`/dev/ashmem<boot_id>` 就找不到，必须靠上面那个扫描兜底，
   否则同一个 boot 内第二次运行必然失败。

## 已知限制（与 LIO 相同）

- **重启后失效**：Magisk / relay 都是 live 状态，每次开机需要重跑 `一键root.bat`。
- **单轮不是 100% 成功**：写原语是竞态，可能整轮空转（本机冷启动第一次就碰到：
  `cfi stage failed step=4 errno=25`，`misc_fops` 没被写进去）。脚本默认 **3 轮**，
  每轮失败会自动 `adb reboot` 换 boot 再试（这是必须的：失败轮可能弄脏 `misc_fops`）。
  所以最坏情况大约要 3~5 分钟、重启 2 次。
- 开机等待最多 4 分钟；超时会提示你去看屏幕（可能需要解锁 / 点「允许 USB 调试」）。
- `getenforce` 仍显示 `Enforcing`，这是设计如此（伪造 policydb，不是改 enforcing 开关）。
- 失败的尝试可能把 `misc_fops` 弄脏，脚本会写 `.cve_miscfops_poison` 并强制换 boot。
- **★ root 之后图形栈会坏，这是本方案最硬的限制**（已用 A/B 证实）：
  同一次开机内，`uptime 48 s` 未 root 时 `screencap` 正常（15427 字节），
  root 后 45 秒（`uptime 93 s`）就变成 rc=1、0 字节。根因是 fake policydb 让 TEE
  会话全灭（`tzdriver ... open session failed code=0xffff0000` /
  `dev_secinfo ... ret=0x8ff70031`，报错的是 kworker，说明是通道级失效），
  而 hisi 的 ion 图形分配要过 TEE → `GraphicBufferAllocator: Failed to allocate ...
  error=5 (EIO)`。
  - 后果：**已存在的窗口继续显示，但任何新窗口都是黑的**（打开设置、安装器、
    新 App 都会黑屏）。桌面看着正常只是因为它早就抓着 buffer 了。
  - **无法通过配置规避**：`SVC_PERM`（hvc3 假 policydb）正是拿到 root 的前提
    （`fops.c:2239`：init 域 execve 全靠它），关掉就没 root。二选一。
  - 所以：**把 root 当命令行工具用，短时、用完重启**；别指望同时操作手机界面。
- **Magisk 能装上，但实际不可用**：magiskd 起来、`su -c id` 直接给 `uid=0(root)`、
  `magisk --install-module` 能装模块、72 秒内 pid 全未变——这些都在 990E 上实测通过。
  但管理器 APK 装不上（安装页是全屏新窗口，正好撞上上面的图形失效 → 黑屏挂死），
  Zygisk 不可用，模块脚本在 live 模式下也不会执行。
  - `20_magisk.bat` 会跑完安装并验证 `su`，但请预期**屏幕会黑**；
    收尾用 `adb reboot` 恢复。
  - 上游流程（`stop`/`start` + `sys.boot_completed 0`）会在此基础上把 SF 的崩溃
    放大成 bootfail：4 次即 `hisi_reboot`，反复触发进 **eRecovery 修复模式**
    （adb 消失、多出 `Linux File-CD Gadget` 光驱，只能在屏幕点「重启」）。
  - 本包给的是去掉这两步的 `bin/magisk-safe.sh`：正因为去掉了，这次没进 eRecovery。
  - 完整证据链见 `../repo/docs/OCE-AN50-magisk.md`。

## 文件

```
OCE-AN50-root/
├── 一键root.bat        提权主入口（后台跑 + 轮询日志 + 失败重启重试）
├── 00_check.bat        状态检查
├── 10_root.bat         以 root 执行命令（走 hu relay）
├── 20_magisk.bat       Magisk 31.1 安全模式安装（实验性，需输 y 确认）
├── bin/
│   ├── cve-2026-43499  exploit（LD_PRELOAD，含内嵌 exp64 与 hu）
│   ├── cve-exp64       32/64 位 stamp 子进程（仅参考，已内嵌）
│   ├── hu              root relay 客户端
│   ├── magisk-safe.sh  Magisk live 安装脚本（去掉 stop/start zygote 的改造版）
│   ├── magisk-prep.sh / magisk-run.sh / magisk-grant.sh   设备端小脚本
│   ├── magisk-payload/ Magisk 31.1 全套二进制 + assets
│   └── Magisk-31.1.apk 管理器
└── logs/               每次运行的日志

源码在 ../repo/lion-port（新增 src/targets/OCE-AN50/ 与 build.sh），
移植记录见 ../repo/docs/OCE-AN50-port.md，Magisk 实测记录见 ../repo/docs/OCE-AN50-magisk.md
```

## 免责声明

仅用于**自有设备**的安全研究与学习测试。对非授权设备使用可能违法，后果自负。
