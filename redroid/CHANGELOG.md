# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致。
The version must match `version` in `config.yaml`.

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
