# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致。
The version must match `version` in `config.yaml`.

## 1.0.14

- 修复启动日志中大量 `WARNING: linker: Warning: failed to find generated linker configuration from "/linkerconfig/ld.config.txt"`：`/init` 启动前 `/linkerconfig` 为空，`run.sh` 调用每个动态链接的 shell/toybox 进程都会告警。镜像预置最小 `/linkerconfig/ld.config.txt` 占位，init 启动后挂载 tmpfs 并生成真实配置覆盖它。

### English

- Fix the flood of `WARNING: linker: Warning: failed to find generated linker configuration from "/linkerconfig/ld.config.txt"` at startup: before `/init` runs, `/linkerconfig` is empty and every dynamically linked shell/toybox process invoked by `run.sh` warns. The image now ships a minimal `/linkerconfig/ld.config.txt` placeholder, which init replaces with the generated configuration after mounting tmpfs there.

## 1.0.13

- 真正开启 Magisk root：`init.magisk.rc` 的 `post-fs-data` 改为常驻 `magiskd` service，避免 init 在 `exec` 临时 service 退出后杀掉整个 cgroup（容器 cgroup 根拒绝 daemon 迁出，返回 `EBUSY`），`magiskd` 与 `su` 保持可用，`bootloop` 计数不再累积进入安全模式。
- 默认语言设为简体中文：改写各分区 `ro.product.locale=zh-CN`；首次启动（`persist.sys.locale` 为空时）设置 `persist.sys.locale=zh-Hans-CN`，之后保留用户在系统设置中的修改。
- 默认时区设为北京：首次启动（`persist.sys.timezone` 为空时）设置 `persist.sys.timezone=Asia/Shanghai`，之后保留用户修改。
- 镜像内置中文输入法 Trime（同文输入法）3.3.14 arm64（含 `pinyin_simp` 简体拼音方案），首次启动自动安装、启用并设为默认输入法；首次安装时预置为应用内部存储，跳过 3.3 默认外部同步存储的手动授权，开箱即可输入中文。
- `device_type: tablet` 将 `ro.vendor.api_level` 设为 `202404`，让系统按 Wi-Fi-only 设备隐藏 Settings 中的 IMEI/电话/SIM 行；`phone` 保持原值并继续生成 IMEI，同时通过 `gsm.sim.imei` 属性下发（Android 17 镜像没有电话服务，Settings 的 IMEI 值仍可能显示未知）。
- 切换 `device_type` 时同步更新通用与各分区的 `ro.product.model`/`brand`/`manufacturer`/`device`/`name`/`board`，避免已有数据切换档案后通用型号仍保留旧值。

### English

- Actually enable Magisk root: change the `post-fs-data` action in `init.magisk.rc` to a long-lived `magiskd` service. Android init kills the temporary oneshot service cgroup created by `exec` once the command exits (and the container cgroup root rejects the daemon's cgroup escape with `EBUSY`), so `magiskd` and `su` now stay available and the `bootloop` counter no longer accumulates into safe mode.
- Default language is Simplified Chinese: rewrite `ro.product.locale=zh-CN` in each partition's `build.prop`, and on first boot (when `persist.sys.locale` is empty) set `persist.sys.locale=zh-Hans-CN`; later changes in Android Settings are preserved.
- Default timezone is Beijing: on first boot (when `persist.sys.timezone` is empty) set `persist.sys.timezone=Asia/Shanghai`; later changes are preserved.
- Bundle the Chinese IME Trime 3.3.14 arm64 (with the `pinyin_simp` Simplified Chinese Pinyin schema) in the image; on first boot it is installed, enabled and selected as the default IME, with its storage mode preset to app-specific storage so it works without the manual SAF grant required by 3.3's default external sync mode.
- For `device_type: tablet`, set `ro.vendor.api_level=202404` so Android treats it as Wi-Fi-only and hides the IMEI/phone/SIM rows in Settings; `phone` keeps the original value and still generates an IMEI, also exposing it via the `gsm.sim.imei` property (the Android 17 image has no telephony service, so the IMEI value in Settings may still show as unknown).
- Switching `device_type` now updates both the generic and per-partition `ro.product.model`/`brand`/`manufacturer`/`device`/`name`/`board` properties, so the generic model no longer keeps the previous profile's value on existing data.

## 1.0.12

- 设备模拟只保留 `device_type`（`phone` / `tablet`）两个内置档案：`phone` 为 Pixel 7（`panther`，含 IMEI），`tablet` 为 Pixel Tablet（`tangorpro`，无 SIM/IMEI）；移除 `characteristics`、`product_model`、`product_manufacturer`、`product_brand`、`serialno`、`sim_imei`、`fake_wifi_mac`、`fake_wifi_bssid` 等写死的身份选项。
- 型号、品牌、制造商、设备代号、指纹、序列号、WiFi MAC/BSSID 与 IMEI 改为按所选设备档案和安装种子派生；首次启动生成 `.redroid-identity-seed` 持久化，重启身份稳定，切换 `device_type` 后身份随之变化，删除种子文件可重置。
- 修复 `Pixel 7` 等带空格型号在启动参数中被截断成 `Pixel` 的问题：改为在启动前改写各分区 `build.prop`，`ro.product.model` 不再通过命令行下发；设备代号与指纹同步改为对应机型（`panther` / `tangorpro`）。
- `tablet` 不生成也不下发任何 IMEI；`phone` 生成 TAC `35824005` 开头的 15 位 Luhn 合法 IMEI。

### English

- Device simulation is now limited to two built-in `device_type` profiles: `phone` = Pixel 7 (`panther`, with IMEI) and `tablet` = Pixel Tablet (`tangorpro`, no SIM/IMEI). Removed hardcoded identity options `characteristics`, `product_model`, `product_manufacturer`, `product_brand`, `serialno`, `sim_imei`, `fake_wifi_mac` and `fake_wifi_bssid`.
- Model, brand, manufacturer, device, fingerprint, serial, fake Wi-Fi MAC/BSSID and IMEI are derived from the selected profile plus a per-installation seed persisted as `.redroid-identity-seed`: stable across restarts, changes when switching `device_type`, and reset by deleting the seed file.
- Fixed models with spaces (e.g. `Pixel 7`) being truncated to `Pixel` in boot arguments by patching each partition's `build.prop` before init and no longer passing `ro.product.model` on the command line; device codename and fingerprint now match the selected device (`panther` / `tangorpro`).
- `tablet` generates and passes no IMEI; `phone` generates a Luhn-valid 15-digit IMEI under TAC `35824005`.

## 1.0.11

- `gpu_mode` 默认改回 `host`：HAOS-CN 已修复 `valhall_kbase` 供电域时序并内嵌 CSF 固件（提交 `4dd90d1`、`874faa7`），Rock 5B 实机在 19.1 内核下可用 Mali-G610 硬件渲染启动到桌面；`guest` 保留为无 Mali kbase 时的回退（LineageOS 24 在 `guest` 下无法完成启动）。
- 启动时将容器 PID 命名空间的 `kernel.pid_max` 降到 65535：宿主机 systemd 会把 `pid_max` 提高到 4194304，32 位 bionic 进程（`crash_dump32`、`webview_zygote` 等）遇到 PID > 65535 会中止并递归拉起 `crash_dump32`，形成 fork 炸弹直至 `system_server` OOM。
- 构建期修补三个 Android 17 库，并校验原始/修补后的 sha256（上游镜像变化时构建直接失败）：
  - `libalarm_jni.so`：alarm timerfd 改用 `CLOCK_REALTIME`/`CLOCK_BOOTTIME`，避免无 `CAP_WAKE_ALARM` 时 `AlarmManagerService` 回退到 handler 并在空 operation 上 NPE，导致 `system_server` 崩溃循环；
  - `libinputflinger.so`：跳过 `CAP_BLOCK_SUSPEND` 检查，避免 `EventHub` 构造时 abort；
  - `libmeminfo.so`：`gpuMem` BPF map 缺失时走正常返回而非 abort（HAOS 内核没有 `CONFIG_FTRACE`）。
- 实机验证（Rock 5B，HAOS-CN `19.1.dev530226738210001`，内核 `6.18.68-haos`）：`pid_max=65535`，`system_server` 不再崩溃循环，`sys.boot_completed=1`，SurfaceFlinger 使用 Mali GPU 渲染并显示桌面，ADB 5555 可连接。

### English

- Default `gpu_mode` back to `host`: HAOS-CN fixed the `valhall_kbase` power-domain sequence and embeds CSF firmware (commits `4dd90d1`, `874faa7`), so Rock 5B boots to the launcher with Mali-G610 hardware rendering on the 19.1 kernel; `guest` remains a fallback for systems without Mali kbase (LineageOS 24 cannot finish booting in `guest`).
- Lower `kernel.pid_max` to 65535 in the container's PID namespace at startup: systemd raises host `pid_max` to 4194304, and 32-bit bionic processes (`crash_dump32`, `webview_zygote`, ...) abort on PIDs > 65535 and recursively respawn `crash_dump32`, causing a fork bomb until `system_server` OOMs.
- Patch three Android 17 libraries at build time and verify original/patched sha256 (the build fails loudly if the upstream image changes):
  - `libalarm_jni.so`: use `CLOCK_REALTIME`/`CLOCK_BOOTTIME` for alarm timerfds so `AlarmManagerService` does not fall back to a handler without `CAP_WAKE_ALARM` and NPE on null operations, crashing `system_server` in a loop;
  - `libinputflinger.so`: skip the `CAP_BLOCK_SUSPEND` check that aborts `EventHub` construction;
  - `libmeminfo.so`: return normally instead of aborting when the `gpuMem` BPF map is missing (the HAOS kernel lacks `CONFIG_FTRACE`).
- Verified on Rock 5B (HAOS-CN `19.1.dev530226738210001`, kernel `6.18.68-haos`): `pid_max=65535`, no `system_server` crash loop, `sys.boot_completed=1`, SurfaceFlinger renders the launcher on the Mali GPU, and ADB on 5555 connects.

## 1.0.10

- 新增 `gpu_mode` 选项，默认 `guest`（软件渲染，并下发 `androidboot.redroid_gpu_mode=guest`、不向容器复制 `/dev/mali0`）。
- 根因：HAOS-CN 主线内核下厂商 `valhall_kbase` 的供电域时序与主线不兼容，Android `surfaceflinger` 打开 `/dev/mali0` 时在 `kbase_pm_init_hw` → `kbase_reg_write32` 触发 `Asynchronous SError Interrupt`（`0xbe000011`）内核 panic，导致整机硬复位；此前所有 sysrq/cgroup 修补都无法阻止这一硬件错误。
- 设为 `host` 才要求 `/dev/mali0`，适用于厂商 BSP 内核且 Mali kbase 正常的环境。
- 实机验证（`guest`）：宿主不再 panic/复位，容器保持运行、ADB 可连接并读取 Android 17 属性；但该 LineageOS 24 镜像的 `surfaceflinger` 强依赖 Vulkan/EGL RenderEngine，无 GPU 时会循环崩溃，Android 达不到 `sys.boot_completed`，完整图形界面仍需厂商 Mali kbase。

### English

- Added `gpu_mode` (default `guest`): pass `androidboot.redroid_gpu_mode=guest` and stop copying `/dev/mali0` into the container.
- Root cause: on HAOS-CN's mainline kernel the vendor `valhall_kbase` power-domain sequence is incompatible; when Android `surfaceflinger` opens `/dev/mali0`, `kbase_pm_init_hw` → `kbase_reg_write32` raises `Asynchronous SError Interrupt` (`0xbe000011`) and panics the host. No sysrq/cgroup fix can prevent this hardware fault.
- Only `host` mode requires `/dev/mali0`, for vendor BSP kernels with a working Mali kbase driver.

## 1.0.9

- 修正 `1.0.8` 的 Dockerfile 阶段顺序：补丁后的 `/system/bin/init` 现在与预填 `/apex/com.android.runtime` 位于同一个最终阶段，避免 `/system/bin/sh` 找不到 bootstrap 库而报 `exec /system/bin/sh: no such file or directory`。

### English

- Fixed the Dockerfile stage order in `1.0.8`: the patched `/system/bin/init` now lands in the same final stage as the pre-filled `/apex/com.android.runtime`, avoiding `exec /system/bin/sh: no such file or directory` from missing bootstrap libraries.

## 1.0.8

- 换用镜像层直接中和 Android 二阶段 init 的宿主 sysrq 写入路径：`/system/bin/init` 在关机看门狗超时、卸载超时时会写 `/proc/sysrq-trigger`（[redroid-doc#946](https://github.com/remote-android/redroid-doc/issues/946)），特权容器下这会直接重启或 panic 宿主机。构建期用等长替换把该路径改为不存在的 `/proc/sysrq-blocked`，使写入无害失败；不再只依赖宿主 `kernel.sysrq = 0` 掩码。
- `run.sh` 的 `reboot_on_failure` 清理补上根目录 `/init.rc`（此前只处理 `/system/etc/init` 与 `/vendor/etc/init`，漏掉了 `rootdir/init.rc` 里的 boringssl 自检服务）。

### English

- Neutralize Android's host sysrq writes in the image itself: the second-stage `/system/bin/init` writes `/proc/sysrq-trigger` on shutdown watchdog timeout and unmount timeout ([redroid-doc#946](https://github.com/remote-android/redroid-doc/issues/946)); in a privileged container that hits the host and can reboot or panic it. At build time replace the string with an equal-length non-existent path `/proc/sysrq-blocked`, so the write fails harmlessly instead of relying only on the host `kernel.sysrq = 0` mask.
- Include root `/init.rc` in the `reboot_on_failure` cleanup (previously only `/system/etc/init` and `/vendor/etc/init` were patched, missing the boringssl self-test services in `rootdir/init.rc`).

## 1.0.7

- 修复 Docker 私有 cgroup 命名空间下 Android init 创建 `/sys/fs/cgroup/system/uid_*` 失败（`No such file or directory`）导致的 `bootstrap-apexd-failed` 与宿主硬复位：先将自身移入 `/sys/fs/cgroup/redroid` 子组，再在 cgroup v2 根启用 `cpuset/cpu/io/memory/pids` 控制器，使 Android init 能正常建立按 UID 分组的 cgroup。

### English

- Fixed Android init failing to create `/sys/fs/cgroup/system/uid_*` under Docker's private cgroup namespace (`No such file or directory`), which led to `bootstrap-apexd-failed` and a host hard reset: move PID 1 into `/sys/fs/cgroup/redroid` first, then enable `cpuset/cpu/io/memory/pids` controllers on the cgroup v2 root so Android init can create per-UID cgroups.

## 1.0.6

- 给默认选项中的 `fake_wifi_bssid`、`fake_wifi_mac` 加引号：未加引号的
  `66:55:44:33:22:11` 会被 YAML 解析成整数，导致 Supervisor 校验
  `fake_wifi_bssid: str` 失败、应用无法启动。

### English

- Quote `fake_wifi_bssid` and `fake_wifi_mac` defaults: unquoted
  `66:55:44:33:22:11` is parsed by YAML as an integer, failing Supervisor's
  `fake_wifi_bssid: str` schema validation and preventing startup.

## 1.0.5

- 移除配置中 Supervisor 不接受的能力 `SYSLOG`、`BLOCK_SUSPEND`、`WAKE_ALARM`。
- 在启动 Android init 前修补系统 rc：以不含 `SYSLOG` 的服务替换 apex 中的
  `bpfloader` 并放宽 `kptr_restrict`，移除 `system_suspend`、音频、健康与
  RIL 服务对 `BLOCK_SUSPEND`/`WAKE_ALARM` 的请求，并清除 `reboot_on_failure`
  条目；`/dev` 设备节点复制时跳过宿主看门狗节点。

### English

- Remove capabilities `SYSLOG`, `BLOCK_SUSPEND` and `WAKE_ALARM` rejected by
  Supervisor's add-on whitelist.
- Patch system rc files before starting Android init: replace the apex
  `bpfloader` with a service that drops `SYSLOG` and relaxes `kptr_restrict`,
  drop `BLOCK_SUSPEND`/`WAKE_ALARM` from `system_suspend`, audio, health and
  RIL services, and remove `reboot_on_failure` entries; skip host watchdog
  nodes when copying device nodes into the private `/dev`.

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
