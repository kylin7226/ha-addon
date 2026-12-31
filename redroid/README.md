# Redroid Android (RK3588)

在 Home Assistant OS（Rock 5B / RK3588）中运行 Android 的加载项，基于
[CNflysky/redroid-rk3588](https://github.com/CNflysky/redroid-rk3588)。

默认镜像为 `cnflysky/redroid-rk3588:lineage-24`（LineageOS 24 / Android 17，arm64），
内置 GApps、Magisk 支持、虚假 WiFi、GPU 硬件加速等特性。

## 重要：HAOS-CN 内核前提

该镜像不是通用 redroid 镜像，它依赖 RK3588 厂商内核特性，**没有软件渲染回退**。
在启动本加载项之前，需要在 HAOS-CN 内核中准备好以下内容：

### 1. Binder

```
CONFIG_ANDROID_BINDER_IPC=y
CONFIG_ANDROID_BINDERFS=y
```

`CONFIG_ANDROID_BINDERFS` 依赖 `CONFIG_ANDROID_BINDER_IPC`。
`CONFIG_ANDROID_BINDER_DEVICES` 使用默认值即可，binder 设备由 Android init 在
`/dev/binderfs` 中动态创建。

HAOS-CN `rock5b-dev-19` 当前 `kernel.config` 已包含这两项；若自行维护内核请确认
`/proc/filesystems` 中有 `binder`。启动后可用以下命令确认：

```sh
grep binder /proc/filesystems
# 期望输出类似：nodev   binder
```

### 2. PSI

```
CONFIG_PSI=y
```

HAOS 通用内核配置中已经包含。容器内会检查 `/proc/pressure/memory`。

### 3. DMA-BUF heaps

```
CONFIG_DMABUF_HEAPS=y
CONFIG_DMABUF_HEAPS_SYSTEM=y
CONFIG_DMABUF_HEAPS_SYSTEM_UNCACHED=y
CONFIG_DMABUF_HEAPS_CMA=y
```

HAOS-CN 19.1+ 当前配置已经包含（`SYSTEM_UNCACHED` 由 `rock5b-0006` 补丁提供）。
容器内需要能看到 `/dev/dma_heap/`，Android 图形分配器会使用
`/dev/dma_heap/system-uncached`。

### 4. Mali CSF GPU 驱动与固件

该镜像使用 RK3588 厂商 Mali CSF kbase 驱动（Mali-G610），需要：

```
CONFIG_MALI_VALHALL=y
# 或
CONFIG_MALI_BIFROST=y
```

以及：

- 设备节点 `/dev/mali0`（设备树中 GPU 节点必须启用）
- CSF 固件：HAOS-CN 的 `valhall_kbase` 已内嵌固件（提交 `874faa7`），无需单独的
  `/lib/firmware/mali_csffw.bin`；其他内核需要提供该固件文件或启用
  `CONFIG_MALI_CSF_INCLUDE_FW=y`

**主线 Panthor 驱动（`CONFIG_DRM_PANTHOR`，`/dev/dri/renderD128`）不被该镜像使用。**
HAOS-CN 已改用厂商 Mali CSF kbase 驱动（`CONFIG_MALI_VALHALL=m`）。

> 实机状态：HAOS-CN 已修复 `valhall_kbase` 的供电域时序（提交 `4dd90d1`）并内嵌 CSF
> 固件（提交 `874faa7`），Rock 5B 在 `19.1.dev530226738210001` 及更新镜像下默认
> `gpu_mode: host` 可用 Mali-G610 硬件渲染正常启动到桌面（已验证 `sys.boot_completed=1`、
> ADB 可连接、Settings 可打开）。
> `gpu_mode: guest` 仅用于排查或无 Mali kbase 的环境（软件渲染，不暴露 `/dev/mali0`）；
> 该镜像（LineageOS 24 / Android 17）的 `surfaceflinger` 依赖 Vulkan/EGL RenderEngine，
> 在 guest 模式下会报 `Could not initialize Vulkan RenderEngine!` 或
> `no suitable EGLConfig found` 并循环重启，无法达到 `sys.boot_completed`。

### 5. 其他建议

- `CONFIG_ARM64_VA_BITS=39`：CNflysky 推荐值；当前 HAOS-CN 为 48，部分 App 可能崩溃
  （仅警告，不阻止启动）。
- 足够的 CMA：Android 的 GPU/图形缓冲依赖 CMA，若出现 OOM 或图形异常，可检查
  `/proc/meminfo` 的 `CmaTotal` 并增大设备树 reserved-memory / `cma=` 参数。
- 如果以上驱动编译为模块（`=m`），请确保 HAOS-CN 在启动加载项前已加载它们
  （推荐直接编译为 `=y`）。

在 HAOS 主机上可做快速检查：

```sh
grep binder /proc/filesystems
ls -l /proc/pressure/memory
ls -l /dev/mali0
ls -l /dev/dma_heap/
```

## 安装

### 方式一：作为加载项仓库

把本仓库推送到 GitHub 后，在 Home Assistant 中：

1. 设置 → 加载项 → 加载项商店
2. 右上角三个点 → 仓库
3. 添加本仓库 URL
4. 刷新后在商店中找到 **Redroid Android (RK3588)** 并安装

首次构建会从 Docker Hub 拉取
`cnflysky/redroid-rk3588:lineage-24`（约 1 GB），需要一定时间。

### 方式二：本地加载项

将 `redroid/` 目录复制到 HAOS 的 `/addons/redroid/`，重新加载本地加载项后安装。
本地加载项同样会根据 `Dockerfile` 构建镜像。

## 启动前必须关闭保护模式

本加载项需要访问宿主机的 GPU、DMA-BUF、binder 等设备，因此配置了
`full_access: true`。Supervisor 只有在**关闭保护模式**后才会授予全部设备权限：

1. 打开加载项页面 → **信息**（Info）标签
2. 关闭 **保护模式**（Protection mode）
3. 再启动加载项

如果保护模式保持开启，容器内打开 `/dev/mali0`、`/dev/dma_heap/*` 等设备会被
设备 cgroup 拒绝，Android 无法正常启动。

## 配置项

| 配置项 | 默认值 | 对应启动参数 | 说明 |
| --- | --- | --- | --- |
| `width` | `1080` | `androidboot.redroid_width` | 屏幕宽度 |
| `height` | `1920` | `androidboot.redroid_height` | 屏幕高度 |
| `fps` | `60` | `androidboot.redroid_fps` | 刷新率，1–120 |
| `dpi` | `320` | `androidboot.redroid_dpi` | 屏幕 DPI |
| `magisk` | `true` | `androidboot.redroid_magisk=1` | 启用内置 Magisk |
| `fake_wifi` | `true` | `androidboot.redroid_fake_wifi=1` | 启用虚假 WiFi |
| `fake_wifi_ssid` | `FakeWiFi` | `androidboot.redroid_fake_wifi_ssid` | 虚假 WiFi SSID，避免空格 |
| `fake_wifi_bssid` | `66:55:44:33:22:11` | `androidboot.redroid_fake_wifi_bssid` | 虚假 WiFi BSSID |
| `fake_wifi_mac` | `11:22:33:44:55:66` | `androidboot.redroid_fake_wifi_mac` | 虚假 WiFi MAC |
| `fake_wifi_speed` | `866` | `androidboot.redroid_fake_wifi_speed` | 虚假 WiFi 速率（Mbps） |
| `adb_secure` | `true` | `ro.adb.secure` | 是否启用 ADB 调试授权认证 |
| `create_secure_display` | `true` | `androidboot.redroid_create_secure_display` | 是否创建安全显示器 |
| `enable_input_subsys` | `true` | `androidboot.redroid_enable_input_subsys` | 启用 input 子系统（scrcpy 物理键鼠） |
| `power` | `true` | `androidboot.redroid_power` | 充电状态（仅 lineage-24） |
| `battery_level` | `100` | `androidboot.redroid_battery_level` | 电池电量（仅 lineage-24） |
| `gles` | `false` | `androidboot.redroid_gles` | 使用 GLES 渲染后端（仅 lineage-24） |
| `gpu_mode` | `host` | `androidboot.redroid_gpu_mode` | `host` 使用 Mali kbase 硬件加速（默认，需 HAOS-CN 已修复内核）；`guest` 软件渲染，仅用于无 Mali kbase 的环境，无法完成启动 |
| `characteristics` | `tablet` | `ro.build.characteristics` | 设备形态：`tablet`（平板，无 SIM/IMEI）、`default`（手机）、`tv` |
| `product_model` | `Pixel 7` | `ro.product.model` | 设备型号，App 读取识别为具体手机 |
| `product_manufacturer` | `Google` | `ro.product.manufacturer` | 设备制造商 |
| `product_brand` | `Google` | `ro.product.brand` | 设备品牌 |
| `serialno` | `redroid001` | `ro.serialno` | 设备序列号，用于设备指纹 |
| `sim_imei` | `358240051111110` | `gsm.sim.imei` | 模拟 SIM 卡 IMEI，App 读取识别为真实手机；`characteristics=tablet` 时不下发 |
| `accel_x` | `0` | `androidboot.redroid.accel_x` | 加速度计 X 轴（m/s²） |
| `accel_y` | `0` | `androidboot.redroid.accel_y` | 加速度计 Y 轴（m/s²） |
| `accel_z` | `9.81` | `androidboot.redroid.accel_z` | 加速度计 Z 轴（m/s²，默认重力） |
| `gyro_x` | `0` | `androidboot.redroid.gyro_x` | 陀螺仪 X 轴（rad/s） |
| `gyro_y` | `0` | `androidboot.redroid.gyro_y` | 陀螺仪 Y 轴（rad/s） |
| `gyro_z` | `0` | `androidboot.redroid.gyro_z` | 陀螺仪 Z 轴（rad/s） |

默认 `boot: manual`（不随 HAOS 自动启动）。确认工作正常后，可在加载项页面打开
“随系统启动”，或将 `config.yaml` 中的 `boot` 改为 `auto`。

## 连接 Android

ADB 端口映射为宿主机的 `5555/tcp`（可在加载项网络设置中修改宿主机端口）。

```sh
adb connect <HAOS_IP>:5555
adb devices
```

查看画面 / 控制（scrcpy）：

```sh
scrcpy -s <HAOS_IP>:5555
# 或
scrcpy --tcpip=<HAOS_IP>:5555
```

### ADB 授权

默认 `adb_secure: true`。首次连接时如果 `adb devices` 显示 `unauthorized`，
有两种处理方式：

1. **推荐**：在 HAOS 主机上把本机公钥复制到加载项数据目录的
   `misc/adb/adb_keys`，然后重启加载项。加载项 `/data` 在 HAOS 主机上通常位于：

   ```sh
   # 新版 Supervisor
   /mnt/data/supervisor/apps/data/redroid/misc/adb/adb_keys
   # 旧版路径可能是
   /mnt/data/supervisor/addons/data/redroid/misc/adb/adb_keys
   ```

   即：

   ```sh
   mkdir -p <数据目录>/misc/adb
   cat ~/.android/adbkey.pub > <数据目录>/misc/adb/adb_keys
   ```

2. **临时方式（仅可信局域网）**：把配置里的 `adb_secure` 改为 `false`，重启加载项后
   连接；连接成功后再按 CNflysky wiki 配置公钥并改回 `true`。

> 安全提示：ADB 5555 端口不要暴露到公网。关闭 ADB 授权时，任何能访问 5555 的
> 设备都可以控制这个特权 Android 容器，甚至影响宿主机。

### scrcpy 物理键鼠模拟

需要 HAOS 主机内核支持 `uhid`，并在加载项中开启 `enable_input_subsys: true`：

```sh
scrcpy --tcpip=<HAOS_IP>:5555 -KM
```

该模式会与宿主机共享输入设备，可能影响主机输入，建议只在无头服务器上使用。

## 数据与备份

- 加载项数据目录挂载到容器 `/data`，Android 用户数据会持久保存。
- 加载项使用 `backup: cold`，备份时会先停止容器再打包 `/data`，避免数据损坏。
- 切换 Android 版本（如 `lineage-20` → `lineage-24`）前务必备份数据，不同版本
  的 `/data` 通常不兼容。

## 切换镜像版本

默认使用 `lineage-24`（Android 17）。如需回退到 `lineage-20`（Android 13），编辑
`redroid/Dockerfile`：

```dockerfile
ARG REDROID_TAG=lineage-20
```

然后重新构建/更新加载项。**切换前请先备份 `/data`**，并注意：

- `lineage-24` 支持 `power`、`battery_level`、`gles` 选项；
- `lineage-20` 会忽略这些参数。

## 工作原理说明

Supervisor 启动加载项时会把宿主机 `/dev` 以**只读** bind mount 挂到容器 `/dev`，
而 redroid 的 Android init 需要在 `/dev` 下创建 `/dev/binderfs`、`/dev/__properties__`
等目录并挂载 binderfs。因此本加载项在 `Dockerfile` 中把 entrypoint 设为
`/system/bin/sh /redroid-run.sh`，并预填 `/apex/com.android.runtime`（Android init
挂载真实 apex 前 `/system/bin/sh` 与 toybox 才能执行），启动脚本会：

0. 构建期修补三个 Android 17 库（`libalarm_jni.so`、`libinputflinger.so`、`libmeminfo.so`），
   绕过加载项无法获得的 `CAP_BLOCK_SUSPEND`/`CAP_WAKE_ALARM` 与缺失的 gpuMem BPF map；
   启动时把容器 PID 命名空间的 `kernel.pid_max` 降到 65535，避免 32 位进程崩溃循环；
1. 检查 binderfs、PSI 等内核前提；
2. 将宿主机 `/dev` 只读挂到一个临时目录，在容器内挂载私有 tmpfs 到 `/dev`，
   再把宿主机设备节点（`/dev/mali0`、`/dev/dri`、`/dev/dma_heap`、`/dev/input` 等）
   复制到 tmpfs 中（不修改宿主机 `/dev`；tmpfs 失败时回退为直接 remount `/dev` 可写）；
3. 检查 `/dev/mali0`、`/dev/dma_heap`；
4. 读取 `/data/options.json`，拼接 `androidboot.redroid_*` 参数；
5. `exec /init ...` 启动 Android（`init: false`，让 Android init 作为容器 PID 1）。

## 故障排查

- **日志出现 `binderfs not found`**
  内核未启用 `CONFIG_ANDROID_BINDER_IPC=y` / `CONFIG_ANDROID_BINDERFS=y`。

- **日志出现 `/dev/mali0 not found`**
  没有 Rockchip Mali CSF kbase 驱动，或驱动 probe 失败（固件缺失/设备树未启用 GPU）。
  主线 Panthor 不能用于该镜像。

- **日志出现 `Unable to prepare a writable /dev`**
  确认已关闭加载项保护模式，并确认 `SYS_ADMIN` 已授予。

- **提示 `/dev/dma_heap/system-uncached` 缺失**
  Android 图形分配器需要该堆；请升级到包含 `rock5b-0006` 补丁的 HAOS-CN 内核。

- **容器启动后立即退出**
  查看加载项日志和 HAOS 主机 `dmesg`；检查 Mali 固件、设备树、CMA 大小以及是否
  关闭保护模式。

- **ADB 显示 `unauthorized`**
  参考上面的“ADB 授权”部分配置 `adb_keys`，或临时设置 `adb_secure: false`。

- **有画面但黑屏/应用崩溃**
  检查 GPU 驱动/固件；尝试 `CONFIG_ARM64_VA_BITS=39`。
