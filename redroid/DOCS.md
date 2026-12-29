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
  `/dev/mali0`、`/lib/firmware/mali_csffw.bin`
- 主线 Panthor 不被该镜像支持，且镜像没有软件渲染回退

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

见应用页面的「配置」标签。常用：`width`/`height`/`fps`/`dpi` 屏幕，`magisk`、`fake_wifi`，
设备形态 `characteristics`（`tablet` 平板/`default` 手机/`tv`，平板无 SIM/IMEI），
设备指纹 `product_model`/`product_manufacturer`/`product_brand`/`serialno`/`sim_imei`，
传感器 `accel_x/y/z`（加速度计 m/s²）与 `gyro_x/y/z`（陀螺仪 rad/s）。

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
  `/dev/mali0`, `/lib/firmware/mali_csffw.bin`
- Mainline Panthor is not supported by this image and there is no software-rendering fallback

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
