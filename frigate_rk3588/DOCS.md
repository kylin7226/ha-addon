# Frigate (RK3588)

![Supports aarch64 Architecture][aarch64-shield]

[中文](#zh) | [English](#en)

<a id="zh"></a>

## 中文

在 RK3588 上运行的 Frigate。它直接使用上游为 Rockchip 构建的 `-rk` 镜像，用板载 **RKNPU** 做目标检测，用 **RKMPP** 做视频硬解，不占用 CPU。

本应用只做三件事：把镜像拉下来、把 Rockchip 的设备权限开够、把 Frigate 需要的目录挂进去。Frigate 本身的配置仍然写在它自己的 `config.yml` 里。

### 和官方 Frigate 应用的差别

| 项 | 官方 Frigate | 本应用 |
| --- | --- | --- |
| 镜像 | `frigate:0.18.4` | `frigate:0.18.4-rk` |
| 架构 | amd64 + aarch64 | 仅 aarch64 |
| 权限 | 按设备白名单 | `full_access`（等同 `--privileged`） |
| 用途 | 通用 / Coral / Hailo | RK3588 的 NPU + 硬解 |

### 前置条件

宿主机必须是带 Rockchip BSP 内核的 arm64 系统（Home Assistant OS on RK3588，或 Armbian 等）。容器里做不了这些，必须先在内核层就绪：

```bash
# 1. 内核必须带 -rockchip 后缀，5.10 或 6.1
uname -r
# 5.10.xxx-rockchip

# 2. 必须同时有 VPU 和 NPU 两个渲染节点
ls /dev/dri
# card0  card1  renderD128  renderD129
#                ^VPU       ^NPU

# 3. NPU 驱动版本，需要 v0.9.2 或更新
sudo cat /sys/kernel/debug/rknpu/version
# RKNPU driver: v0.9.2
```

三条缺任何一条，应用能装能启动，但检测会退回 CPU 或直接报错。

### 安装

1. **设置** → **应用** → **应用商店** → 右上角菜单 → **仓库**，添加 `https://github.com/kylin7226/ha-addon`。
2. 找到 **Frigate (RK3588)**，点击 **安装**。直接拉取预构建镜像（约 1–2 GB），不在设备上构建。
3. 安装完成后，在应用页面**关闭「保护模式」**。本应用需要 `full_access`，不关保护模式起不来。
4. 启动应用，点 **打开 Web UI**（走 ingress，不需要开端口）。

### 配置文件在哪

Frigate 的配置在宿主机的：

```text
/app_configs/frigate_rk3588/config.yml
```

用 Samba、SSH 或文件编辑器应用打开即可。

**首次启动会自动写入一份带 `rknn` 检测器的模板**，所以第一次跑起来就是 NPU 检测，不会先回落到 CPU。模板里没有摄像头，需要你自己取消注释并填 RTSP 地址。改完保存，在应用页面点 **重启**。

> 这个模板只在文件不存在时写入，不会覆盖你已有的配置。想恢复模板内容，删掉 `config.yml` 再重启即可。

> 录像默认落在 `/media/frigate`，对应宿主机的 `media` 目录，已经自动挂载。

### 最小可用配置

```yaml
mqtt:
  enabled: false          # 有 broker 就改成 host/user/password

detectors:
  rknn:
    type: rknn            # 用 RKNPU，默认模型首次启动时自动下载

ffmpeg:
  hwaccel_args: preset-rkmpp    # Rockchip 硬解，全局生效，所有摄像头继承

cameras:
  front:
    ffmpeg:
      inputs:
        - path: rtsp://user:pass@192.168.1.50:554/stream1
          roles:
            - detect
            - record
    detect:
      width: 1280
      height: 720
      fps: 5
```

改完重启，日志里应该出现 `rknn` 检测器初始化成功的记录。

### 检测器

RK3588 有 3 个 NPU 核心。摄像头多的时候可以拆成多个检测器，把核心分给不同摄像头：

```yaml
detectors:
  rknn_0:
    type: rknn
    num_cores: 0
  rknn_1:
    type: rknn
    num_cores: 0
```

模型缓存在 `config/model_cache/rknn_cache`。升级 Frigate 后建议清空这个目录，让新版本重新下载匹配的模型。

自定义 `.rknn` 模型**不要**放进 `rknn_cache`，直接放 `model_cache` 或它的子目录。

### 硬件解码

`hwaccel_args: preset-rkmpp` 是 Rockchip 专用预设，展开后走 `rkmpp` 解码器。它要求容器能访问 `/dev/mpp_service`、`/dev/dma_heap`、`/dev/rga`，这也是本应用要 `full_access` 的原因。

如果你的摄像头是 H.265，仍然用同一个预设，Frigate 会按流的编码自动选择解码器。

### 内置 go2rtc

本应用开放 Frigate 内置的 go2rtc（版本 1.9.14 / `b5948cf`）：

| 宿主端口 | 用途 |
| --- | --- |
| `1984/tcp` | go2rtc Web 界面与 HTTP API |
| `8554/tcp` | RTSP 转发 |
| `8555/tcp`、`8555/udp` | WebRTC（candidate 由 Supervisor 端口映射自动生成） |

内置 go2rtc 与 Frigate 共用容器和 RKMPP 硬解，`h264_rkmpp`、`hevc_rkmpp`、`mjpeg_rkmpp` 探测均可用，可替代独立 `go2rtc_rockchip` 应用。流配置写在 Frigate `config.yml` 的 `go2rtc: streams:` 段并重启应用；直接通过 1984 Web 界面添加的流重启后可能被 Frigate 生成的 `/dev/shm/go2rtc.yaml` 覆盖。

注意：

- 这些标准端口会与独立 `go2rtc_rockchip` 应用冲突，不要同时运行。
- go2rtc API 默认无鉴权（`api.origin: '*'`），不要暴露到公网；`go2rtc_allow_arbitrary_exec` 默认关闭，非必要不要开启。
- 验证：`curl http://<HA_IP>:1984/api/ffmpeg/hardware` 应看到 `h264_rkmpp`、`h265_rkmpp`、`mjpeg_rkmpp` 为 `OK`。

### 日志里的正常噪音

下面这些每次启动都会出现，不影响功能，可以忽略：

| 日志 | 说明 |
| --- | --- |
| `[W:onnxruntime ...] Failed to detect devices under "/sys/class/drm/cardX"` | onnxruntime 在枚举 GPU；Rockchip 的 DRM 设备没有 `device/vendor` 文件，读不到就跳过。Frigate 的 embedding 进程用它，所以会反复打印 |
| `connect() failed ... upstream: "http://127.0.0.1:5001/auth"` / `auth request unexpected status: 502` | 启动瞬间 nginx 比 Frigate API 先起来，请求打到了还没监听的 5001，API 就绪后消失 |
| `GET /api/preview/... 404` | 还没有摄像头和录像，预览接口自然是 404 |
| `127.0.0.1 - - "" 400 0` | 健康检查探测，正常 |

### 常见问题

**应用启动后立刻退出 / 日志报权限错误**
没关「保护模式」。到应用页面把它关掉再启动。

**日志里没有 rknn，检测走 CPU**
按上面「前置条件」三条逐一确认。`renderD129` 不存在说明 NPU 驱动没起来。

**启动报 `Exception: Make sure to run docker in privileged mode.`，随后 Frigate 自动退出**
这不是权限问题。`rknn` 硬编码读 `/proc/device-tree/compatible`，而 Docker 默认屏蔽 `/sys/firmware`，容器里这个符号链接是断的。`0.18.4-rk.3` 起已修复（`devicetree: true` 挂载 + 镜像内回落路径），升级到 rk.3 或更新即可。

**日志报 `Failed to initialize RKNN runtime`，前面有 `It is detected that some necessary files are missing in the container`**
`0.18.4-rk.5` 之前会这样。rknnlite 初始化时还会检查 `/dev/dri/renderD129` 和 `/proc/device-tree/compatible` 是否存在；rk.5 用 cont-init 脚本补齐了这两个路径，并在 `privileged` 里加了 `SYS_ADMIN`、`MKNOD`。升级即可。

**之前已经生成过默认配置，模板没生效**
模板只在文件缺失时写入。删掉 `/app_configs/frigate_rk3588/config.yml` 再重启，或手动把 `detectors: rknn` 那段加进去。

**`/sys/kernel/debug/rknpu/load` 读不到**
Home Assistant 的应用无法挂载宿主机的 `/sys`，所以界面里的 NPU 负载可能显示不出来。这只影响统计显示，不影响检测。

**检测很慢**
确认 `hwaccel_args` 写的是 `preset-rkmpp`；确认摄像头子码流分辨率不要太高（1280×720 足够）；确认没有多个检测器抢同一批核心。

**录像占满磁盘**
在 Frigate 界面里设置保留天数，或把 `/media/frigate` 指到更大的磁盘。

---

<a id="en"></a>

## English

Frigate running on RK3588. It uses the upstream `-rk` image built for Rockchip, so object detection runs on the on-board **RKNPU** and video decoding uses **RKMPP** instead of the CPU.

This app does only three things: pull the image, grant the Rockchip device access, and mount the folders Frigate needs. Frigate itself is still configured in its own `config.yml`.

### Differences from the official Frigate app

| Item | Official Frigate | This app |
| --- | --- | --- |
| Image | `frigate:0.18.4` | `frigate:0.18.4-rk` |
| Architectures | amd64 + aarch64 | aarch64 only |
| Privileges | device allowlist | `full_access` (same as `--privileged`) |
| Target | general / Coral / Hailo | RK3588 NPU + hardware decode |

### Prerequisites

The host must be arm64 with a Rockchip BSP kernel (Home Assistant OS on RK3588, Armbian, and similar). None of this can be done from inside the container:

```bash
# 1. Kernel must have the -rockchip suffix, 5.10 or 6.1
uname -r
# 5.10.xxx-rockchip

# 2. Both the VPU and the NPU render nodes must exist
ls /dev/dri
# card0  card1  renderD128  renderD129
#                ^VPU       ^NPU

# 3. NPU driver version, v0.9.2 or newer
sudo cat /sys/kernel/debug/rknpu/version
# RKNPU driver: v0.9.2
```

If any of the three is missing, the app still installs and starts, but detection falls back to the CPU or fails outright.

### Installation

1. **Settings** → **Apps** → **App store** → menu (top right) → **Repositories**, add `https://github.com/kylin7226/ha-addon`.
2. Find **Frigate (RK3588)** and click **Install**. It pulls the prebuilt image (~1–2 GB); nothing is built on device.
3. When it finishes, **turn off "Protection mode"** on the app page. This app needs `full_access` and will not start with protection mode on.
4. Start the app and click **Open web UI** (through ingress, no port needed).

### Where the config lives

Frigate's config is on the host at:

```text
/app_configs/frigate_rk3588/config.yml
```

Open it over Samba, SSH, or a file editor app.

**On first start the app writes a template that already uses the `rknn` detector**, so the very first run uses the NPU instead of falling back to the CPU. The template has no camera; uncomment and fill in your RTSP URL yourself. Save, then hit **Restart** on the app page.

> The template is only written when the file does not exist, so it never overwrites your config. To get the template back, delete `config.yml` and restart.

> Recordings go to `/media/frigate`, which is the host `media` folder and is already mounted.

### Minimal working config

```yaml
mqtt:
  enabled: false          # or host/user/password if you have a broker

detectors:
  rknn:
    type: rknn            # RKNPU; the default model is downloaded on first start

ffmpeg:
  hwaccel_args: preset-rkmpp    # Rockchip hardware decode, global, inherited by every camera

cameras:
  front:
    ffmpeg:
      inputs:
        - path: rtsp://user:pass@192.168.1.50:554/stream1
          roles:
            - detect
            - record
    detect:
      width: 1280
      height: 720
      fps: 5
```

After a restart the log should show the `rknn` detector starting up.

### Detectors

The RK3588 has three NPU cores. With many cameras, split them across several detectors:

```yaml
detectors:
  rknn_0:
    type: rknn
    num_cores: 0
  rknn_1:
    type: rknn
    num_cores: 0
```

Models are cached in `config/model_cache/rknn_cache`. After upgrading Frigate, clear that folder so the new version downloads matching models.

Custom `.rknn` models must **not** go into `rknn_cache`; put them in `model_cache` or a subfolder of it.

### Hardware decoding

`hwaccel_args: preset-rkmpp` is the Rockchip preset and expands to the `rkmpp` decoder. It needs `/dev/mpp_service`, `/dev/dma_heap` and `/dev/rga` inside the container, which is exactly why this app uses `full_access`.

H.265 cameras use the same preset; Frigate picks the decoder based on the stream's codec.

### Built-in go2rtc

This app exposes Frigate's built-in go2rtc (version 1.9.14 / `b5948cf`):

| Host port | Purpose |
| --- | --- |
| `1984/tcp` | go2rtc Web UI and HTTP API |
| `8554/tcp` | RTSP restream |
| `8555/tcp`, `8555/udp` | WebRTC (candidate generated from the Supervisor port mapping) |

The built-in go2rtc shares Frigate's container and RKMPP hardware acceleration; `h264_rkmpp`, `hevc_rkmpp` and `mjpeg_rkmpp` probes pass, so it can replace the standalone `go2rtc_rockchip` app. Put streams under `go2rtc: streams:` in Frigate's `config.yml` and restart the app; streams added directly in the 1984 Web UI may be overwritten by Frigate's generated `/dev/shm/go2rtc.yaml` on restart.

Notes:

- These standard ports conflict with the standalone `go2rtc_rockchip` app; do not run both.
- The go2rtc API is unauthenticated by default (`api.origin: '*'`); do not expose it to the internet. `go2rtc_allow_arbitrary_exec` is off by default; keep it off unless required.
- Verify with `curl http://<HA_IP>:1984/api/ffmpeg/hardware`; `h264_rkmpp`, `h265_rkmpp` and `mjpeg_rkmpp` should report `OK`.

### Benign log noise

These show up on every start and do not affect anything:

| Log line | Meaning |
| --- | --- |
| `[W:onnxruntime ...] Failed to detect devices under "/sys/class/drm/cardX"` | onnxruntime enumerating GPUs; Rockchip DRM devices have no `device/vendor` file so it skips them. Frigate's embedding process uses onnxruntime, hence the repeats |
| `connect() failed ... upstream: "http://127.0.0.1:5001/auth"` / `auth request unexpected status: 502` | nginx comes up before Frigate's API during boot, so the request hits a port that is not listening yet. Gone once the API is ready |
| `GET /api/preview/... 404` | No cameras or recordings yet, so the preview endpoint has nothing to return |
| `127.0.0.1 - - "" 400 0` | Health check probe, normal |

### Troubleshooting

**App exits immediately / permission errors in the log**
Protection mode is still on. Turn it off on the app page and start again.

**No rknn in the log, detection runs on CPU**
Re-check the three prerequisites above. A missing `renderD129` means the NPU driver is not up.

**Startup fails with `Exception: Make sure to run docker in privileged mode.`, then Frigate exits**
This is not a privilege problem. `rknn` hardcodes `/proc/device-tree/compatible`, but Docker masks `/sys/firmware`, so that symlink dangles inside the container. Fixed in `0.18.4-rk.3` (`devicetree: true` plus a fallback path in the image); upgrade to rk.3 or newer.

**Log shows `Failed to initialize RKNN runtime`, preceded by `It is detected that some necessary files are missing in the container`**
Seen before `0.18.4-rk.5`. rknnlite also checks that `/dev/dri/renderD129` and `/proc/device-tree/compatible` exist. rk.5 creates both from a cont-init script and adds `SYS_ADMIN` / `MKNOD` to `privileged`. Upgrade.

**The template did not apply because a config already existed**
The template is only written when the file is missing. Delete `/app_configs/frigate_rk3588/config.yml` and restart, or add the `detectors: rknn` block by hand.

**Cannot read `/sys/kernel/debug/rknpu/load`**
Home Assistant apps cannot mount the host `/sys`, so NPU load may not show in the UI. This only affects the stats display, not detection.

**Detection is slow**
Confirm `hwaccel_args` is `preset-rkmpp`, keep the detect substream at 1280×720 or lower, and make sure several detectors are not fighting over the same cores.

**Recordings fill the disk**
Set retention in the Frigate UI, or point `/media/frigate` at a larger disk.

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
