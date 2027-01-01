# Redroid Android (RK3588)

![Supports aarch64 Architecture][aarch64-shield]

[中文](#zh) | [English](#en)

<a id="zh"></a>

## 中文

在 Rock 5B / RK3588 的 Home Assistant OS 上运行 Android。直接使用上游为 Rockchip 构建的
`cnflysky/redroid-rk3588` 镜像（LineageOS 24 / Android 17），通过 Mali-G610 GPU 硬件加速渲染，
用 ADB（5555）连接，可用 scrcpy 查看与控制画面。

本应用只做三件事：把镜像拉下来、准备可写的 `/dev`、把 Supervisor 选项映射成 Android 启动参数。
Android 本身的配置在系统设置里。

### 前置条件（需在 HAOS-CN 内核中准备）

- `CONFIG_ANDROID_BINDER_IPC=y`、`CONFIG_ANDROID_BINDERFS=y`
- `CONFIG_PSI=y`
- `CONFIG_DMABUF_HEAPS=y`、`CONFIG_DMABUF_HEAPS_SYSTEM=y`、`CONFIG_DMABUF_HEAPS_CMA=y`
- Rockchip Mali CSF kbase 驱动（`CONFIG_MALI_VALHALL=y` 或 `CONFIG_MALI_BIFROST=y`）、
  `/dev/mali0`（HAOS-CN 的 `valhall_kbase` 已内嵌 CSF 固件，无需单独的
  `/lib/firmware/mali_csffw.bin`）
- 内核需为 HAOS-CN `rock5b-dev-19` 的 `19.1.dev530226738210001` 或更新版本（含
  `valhall_kbase` 供电域修复与内嵌 CSF 固件，提交 `4dd90d1`、`874faa7`）；旧内核在
  `gpu_mode: host` 下打开 `/dev/mali0` 会触发 SError panic
- 主线 Panthor 不被该镜像支持；镜像没有软件渲染回退

### GPU 模式

`gpu_mode` 默认 `host`，使用 Mali-G610 硬件渲染（已在 Rock 5B + 上述内核实机验证可启动到
桌面）。`guest` 会以软件渲染启动且不暴露 `/dev/mali0`，仅用于排查或无 Mali kbase 的环境；
LineageOS 24 的 `surfaceflinger` 依赖 Vulkan/EGL，`guest` 下无法达到 `sys.boot_completed`。

### 兼容性修补

加载项容器无法获得 `CAP_BLOCK_SUSPEND`、`CAP_WAKE_ALARM`，HAOS 内核也没有
`CONFIG_FTRACE`。镜像在构建期修补三个 Android 17 库并校验原始/修补后的 sha256：

- `libalarm_jni.so`：alarm timerfd 改用 `CLOCK_REALTIME`/`CLOCK_BOOTTIME`，避免
  `AlarmManagerService` 回退到 handler 后因空 operation 导致 `system_server` 崩溃循环
- `libinputflinger.so`：跳过 `CAP_BLOCK_SUSPEND` 检查，避免 `EventHub` 构造时 abort
- `libmeminfo.so`：`gpuMem` BPF map 缺失时正常返回而非 abort

启动脚本还会把容器 PID 命名空间的 `kernel.pid_max` 降到 65535，避免 32 位 Android 进程
遇到 PID > 65535 时中止并递归拉起 `crash_dump32` 导致 fork 炸弹。

### 默认语言、时区与中文输入法

- 首次启动默认语言为简体中文：改写各分区 `ro.product.locale=zh-CN`，并在
  `persist.sys.locale` 为空时设置 `persist.sys.locale=zh-Hans-CN`。
- 默认时区为北京：在 `persist.sys.timezone` 为空时设置 `persist.sys.timezone=Asia/Shanghai`。
- 之后在 Android 系统设置中修改语言或时区会保留，启动脚本只在属性为空时写入默认值。
- 镜像内置同文输入法 Trime 3.3.14（arm64，含 `pinyin_simp` 简体拼音方案），构建期从
  GitHub Release 下载并校验 sha256。首次启动（`/data/.redroid-trime-initialized` 不存在时）
  自动安装、启用并设为默认输入法，并预置为应用内部存储，无需手动选择存储目录；
  若用户已手动选择其他输入法则保留用户选择。

### Magisk root

镜像内的 `init.magisk.rc` 在启动前由 `run.sh` 修补：`post-fs-data` 不再用 `exec` 启动
临时进程，而是启动常驻的 `magiskd` service。容器 cgroup 根拒绝 Magisk daemon 迁出
（`EBUSY`），原来的 `exec` 进程退出后 init 会清理整个临时 service cgroup 并杀掉
`magiskd`，导致 `su` 不可用且 `bootloop` 计数累积进入安全模式。修补后 `magiskd`
保持运行，`su` 可用，`boot-completed` 正常触发并将 `bootloop` 归零。

### 保护模式

本应用需要访问宿主机 GPU、DMA-BUF、binder 等设备，配置了 `full_access: true`。
Supervisor 只有在**关闭保护模式**后才授予全部设备权限：打开应用页面 → 信息 → 关闭「保护模式」，再启动。

### 连接 Android

```sh
adb connect <HAOS_IP>:5555
scrcpy --tcpip=<HAOS_IP>:5555
```

默认 `adb_secure: true`。首次连接显示 `unauthorized` 时，把本机 `~/.android/adbkey.pub`
复制到加载项数据目录的 `misc/adb/adb_keys` 后重启；或临时把 `adb_secure` 改为 `false`。

### 配置项

见应用页面的「配置」标签。常用：`width`/`height`/`fps`/`dpi` 屏幕，`magisk`、`fake_wifi`、
`fake_wifi_ssid`、`fake_wifi_speed`，设备类型 `device_type`，
传感器 `accel_x/y/z`（加速度计 m/s²）与 `gyro_x/y/z`（陀螺仪 rad/s）。

`device_type` 只有两个值：

- `phone`：Pixel 7（`panther`），`ro.build.characteristics=default`，生成 15 位 Luhn 合法 IMEI 并通过 `gsm.sim.imei` 属性下发（该镜像没有电话服务，Settings 的 IMEI 值可能显示“未知”）；
- `tablet`（默认）：Pixel Tablet（`tangorpro`），`ro.build.characteristics=tablet`，不生成任何 IMEI，并将 `ro.vendor.api_level` 设为 `202404`，使系统按 Wi-Fi-only 设备隐藏 Settings 中的 IMEI/电话/SIM 行。

型号、品牌、制造商、设备代号、`ro.build.fingerprint`、序列号、WiFi MAC/BSSID 由所选设备档案派生，
不再提供任意写死的设备信息选项。首次启动会在加载项数据目录生成 `.redroid-identity-seed` 作为
派生种子；同一安装重启后身份保持不变，切换 `device_type` 会得到对应型号的新身份。
删除 `.redroid-identity-seed` 后重启可重新生成一套新身份。

<a id="en"></a>

## English

Runs Android on Home Assistant OS for Rock 5B / RK3588 using the upstream
`cnflysky/redroid-rk3588` image (LineageOS 24 / Android 17), rendered on the Mali-G610 GPU and
accessed over ADB (5555) with scrcpy.

This app pulls the image, prepares a writable `/dev`, and maps Supervisor options to Android boot
arguments. Android's own settings live in the Android system.

### Prerequisites (HAOS-CN kernel)

- `CONFIG_ANDROID_BINDER_IPC=y`, `CONFIG_ANDROID_BINDERFS=y`
- `CONFIG_PSI=y`
- `CONFIG_DMABUF_HEAPS=y`, `CONFIG_DMABUF_HEAPS_SYSTEM=y`, `CONFIG_DMABUF_HEAPS_CMA=y`
- Rockchip Mali CSF kbase driver (`CONFIG_MALI_VALHALL=y` or `CONFIG_MALI_BIFROST=y`),
  `/dev/mali0` (HAOS-CN embeds the CSF firmware in `valhall_kbase`, so no separate
  `/lib/firmware/mali_csffw.bin` is required)
- Kernel must be HAOS-CN `rock5b-dev-19` `19.1.dev530226738210001` or newer (contains the
  `valhall_kbase` power-domain fix and embedded CSF firmware, commits `4dd90d1`, `874faa7`);
  older kernels trigger an SError panic when `gpu_mode: host` opens `/dev/mali0`
- Mainline Panthor is not supported by this image and there is no software-rendering fallback

### GPU mode

`gpu_mode` defaults to `host`, using Mali-G610 hardware rendering (verified on Rock 5B with
the kernel above to boot to the launcher). `guest` starts with software rendering and hides
`/dev/mali0`; it is only for debugging or systems without Mali kbase. LineageOS 24's
`surfaceflinger` requires Vulkan/EGL and cannot reach `sys.boot_completed` in `guest` mode.

### Compatibility patches

The add-on container cannot receive `CAP_BLOCK_SUSPEND` or `CAP_WAKE_ALARM`, and the HAOS
kernel has no `CONFIG_FTRACE`. The image patches three Android 17 libraries at build time and
verifies both the original and patched sha256:

- `libalarm_jni.so`: use `CLOCK_REALTIME`/`CLOCK_BOOTTIME` for alarm timerfds so
  `AlarmManagerService` does not fall back to a handler and crash `system_server` in a loop on
  null operations
- `libinputflinger.so`: skip the `CAP_BLOCK_SUSPEND` check that aborts `EventHub` construction
- `libmeminfo.so`: return normally instead of aborting when the `gpuMem` BPF map is missing

The startup script also lowers `kernel.pid_max` to 65535 in the container's PID namespace, so
32-bit Android processes never abort on PIDs > 65535 and recursively respawn `crash_dump32`
into a fork bomb.

### Default language, timezone and Chinese IME

On first boot the default language is Simplified Chinese (`ro.product.locale=zh-CN` and
`persist.sys.locale=zh-Hans-CN` when empty) and the default timezone is Beijing
(`persist.sys.timezone=Asia/Shanghai` when empty). Changes made later in Android Settings are
preserved. The image bundles Trime 3.3.14 (arm64, with the `pinyin_simp` Simplified Chinese
Pinyin schema), downloaded and sha256-verified at build time; on first boot it is installed,
enabled and selected as the default IME with app-specific storage preset so no manual storage
grant is required.

### Magisk root

`run.sh` patches `init.magisk.rc` before init starts: `post-fs-data` now starts a long-lived
`magiskd` service instead of using `exec`. The container cgroup root rejects the daemon's
cgroup escape with `EBUSY`, so init previously killed `magiskd` together with the temporary
`exec` service cgroup, leaving `su` unavailable and accumulating the `bootloop` counter into
safe mode. With the service fix, `magiskd` and `su` stay available and `boot-completed`
resets the `bootloop` counter.

### Protection mode

The app needs the host GPU, DMA-BUF and binder devices, so it sets `full_access: true`. Turn off
"Protection mode" on the app page (Info tab) before starting.

### Connecting

```sh
adb connect <HAOS_IP>:5555
scrcpy --tcpip=<HAOS_IP>:5555
```

`adb_secure` is `true` by default. On `unauthorized`, copy `~/.android/adbkey.pub` to the add-on
data dir `misc/adb/adb_keys` and restart, or set `adb_secure: false` temporarily.

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
