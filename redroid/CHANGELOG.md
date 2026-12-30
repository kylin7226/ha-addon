# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致。
The version must match `version` in `config.yaml`.

## 1.0.4

- 补充 Android init 及系统服务所需的 capability：`SYSLOG`（`bpfloader` 加载 BPF
  程序）、`BLOCK_SUSPEND` 与 `WAKE_ALARM`（`system_suspend`、音频与电源 HAL），
  避免关键服务 `cap_set_proc` 失败触发 `reboot_on_failure`。

### English

- Add capabilities required by Android init and system services: `SYSLOG` (for
  `bpfloader` to load BPF programs), `BLOCK_SUSPEND` and `WAKE_ALARM` (for
  `system_suspend`, audio and power HALs), preventing critical services from failing
  `cap_set_proc` and triggering `reboot_on_failure`.

## 1.0.3

- 修复 Android init 因 `/sys/fs/cgroup` 只读而启动失败的问题：启动前将
  `/sys/fs/cgroup` 重新挂载为可写，避免 `SetupCgroups` 失败后触发
  `apexd-bootstrap` 的 `reboot_on_failure`。

### English

- Fix Android init startup failure when `/sys/fs/cgroup` is read-only: remount
  `/sys/fs/cgroup` read-write before starting init so `SetupCgroups` succeeds and
  `apexd-bootstrap` no longer triggers `reboot_on_failure`.

## 1.0.2

- 修复只读 `/dev` 下设备节点准备失败的问题：改为把宿主机设备节点复制到容器私有
  tmpfs，不再对 `/dev` 下节点执行绑定挂载，也不会在失败时删除宿主机设备节点。
- 更新文档：HAOS-CN 19.1+ 内核已通过 `rock5b-0006` 补丁提供
  `/dev/dma_heap/system-uncached`。

### English

- Fix device preparation under read-only `/dev`: copy host device nodes into the
  container-private tmpfs instead of bind-mounting them over `/dev` entries, and never
  delete host nodes on failure.
- Update docs: HAOS-CN 19.1+ kernels now provide `/dev/dma_heap/system-uncached` via
  the `rock5b-0006` patch.

## 1.0.1

- 修复容器启动即退出（`exec /system/bin/sh: no such file or directory`）：镜像在 Android
  init 挂载 `/apex/com.android.runtime` 前 `/system/bin/sh` 与 toybox 的链接是悬空的。
  Dockerfile 改为多阶段构建，把镜像自带的 bootstrap linker 与库预填到
  `/apex/com.android.runtime`，init 启动后挂载真实 apex 覆盖。

### English

- Fix container exiting immediately on start (`exec /system/bin/sh: no such file or
  directory`): before Android init mounts `/apex/com.android.runtime`, the symlinks used
  by `/system/bin/sh` and toybox are dangling. The Dockerfile now uses a multi-stage build
  to pre-fill `/apex/com.android.runtime` with the image's bootstrap linker and libs; init
  mounts the real apex over them.

## 1.0.0

- 首个版本：基于上游 `cnflysky/redroid-rk3588:lineage-24`（LineageOS 24 / Android 17）派生，
  追加 `run.sh` 包装脚本：准备可写 `/dev`（tmpfs + 绑定宿主设备节点）、检查 binder/PSI/Mali/DMA-BUF，
  并把 Supervisor 选项映射为 `androidboot.redroid_*` 启动参数。
- 设备指纹：`ro.product.model`/`ro.product.manufacturer`/`ro.product.brand`/`ro.serialno`/`gsm.sim.imei`。
- 传感器模拟：`androidboot.redroid.accel_*`（加速度计）与 `androidboot.redroid.gyro_*`（陀螺仪）。
- 启用 Magisk、虚假 WiFi、安全显示器、input 子系统（scrcpy 物理键鼠）、虚拟电池。
- ADB 映射到宿主机 `5555/tcp`，默认开启授权认证。
- `full_access: true` + `apparmor: false`，安装后需在应用页面关闭「保护模式」。

### English

- Initial release: derived from upstream `cnflysky/redroid-rk3588:lineage-24` (LineageOS 24 / Android 17),
  adding a `run.sh` wrapper that prepares a writable `/dev` (tmpfs + bind host device nodes), checks
  binder/PSI/Mali/DMA-BUF, and maps Supervisor options to `androidboot.redroid_*` boot arguments.
- Device fingerprint: `ro.product.model`/`ro.product.manufacturer`/`ro.product.brand`/`ro.serialno`/`gsm.sim.imei`.
- Sensor simulation: `androidboot.redroid.accel_*` (accelerometer) and `androidboot.redroid.gyro_*` (gyroscope).
- Magisk, fake Wi-Fi, secure display, input subsystem (scrcpy physical keyboard/mouse) and virtual battery enabled.
- ADB mapped to host `5555/tcp`, authorization on by default.
- `full_access: true` + `apparmor: false`; turn off "Protection mode" on the app page after install.
