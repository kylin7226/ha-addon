# go2rtc (RK3588)

![Supports aarch64 Architecture][aarch64-shield]

[中文](#zh) | [English](#en)

<a id="zh"></a>

## 中文

在 RK3588 上运行的 go2rtc，基于上游 Rockchip 镜像 `alexxit/go2rtc:1.11.0-rockchip` 派生。它和官方/上游 addon 的区别是**补上了 Rockchip 设备权限**，并**修复了容器内设备树断链导致的 `hevc_rkmpp` 初始化失败**，让硬件转码真正可用。

### 为什么原版不支持硬件加速

go2rtc 启动时会调用 ffmpeg 探测可用的硬件编码器（`h264_rkmpp`、`hevc_rkmpp`、`mjpeg_rkmpp`）。Rockchip 的硬编硬解走 `/dev/mpp_service`，还需要 `/dev/rga`、`/dev/dma_heap`。上游 addon 只声明了 `video: true`、`audio: true`，这些节点进不了容器，探测全部失败，硬件列表就是空的。

本应用用 `full_access` 把设备放开，探测才能通过。镜像本身没问题——`1.11.0-rockchip` 里已经带了 MarcA711 的 rkmpp 版 ffmpeg。

另外，Docker 默认用只读 tmpfs 屏蔽 `/sys/firmware`，容器里的 `/proc/device-tree` 是指向 `/sys/firmware/devicetree/base` 的断链。MPP 初始化 `hevc_rkmpp` 时要读 `/proc/device-tree/compatible` 判断 SoC，读不到就报 `Failed to init MPP context: -1`，所以只有 `h264_rkmpp` / `mjpeg_rkmpp` 能通过，`hevc_rkmpp` 是 `ERROR`。本应用在 `config.yaml` 中声明 `devicetree: true`、`privileged: [SYS_ADMIN]`、`apparmor: false`，由镜像的启动脚本在 go2rtc 启动前把 Supervisor 挂入的 `/device-tree` bind 到 `/sys/firmware/devicetree/base`，补齐 `/proc/device-tree/compatible`。

### 前置条件

- RK3588（或其它支持 rkmpp 的 Rockchip SoC），内核带 MPP 驱动
- 检查：`ls /dev/mpp_service` 能看到设备节点
- **必须关闭「保护模式」**，`full_access` 才能生效

### 安装

1. **设置** → **应用** → **应用商店** → 右上角菜单 → **仓库**，添加 `https://github.com/kylin7226/ha-addon`。
2. 找到 **go2rtc (RK3588)**，点击 **安装**（直接拉镜像，约 150 MB）。
3. 安装完成后，在应用页面**关闭「保护模式」**。
4. 启动应用，点击侧边栏里的 **go2rtc** 打开 Web 界面（走 ingress，端口 1984）。

### 配置文件

go2rtc 固定读 `/config/go2rtc.yaml`。本应用把 Home Assistant 的配置目录挂到了 `/config`，所以配置文件就在：

```text
<HA 配置目录>/go2rtc.yaml
```

和 `configuration.yaml` 放一起。没有这个文件时 go2rtc 也能启动，只是没有流；在 Web 界面里添加的流也会写回这里。

### 开启硬件转码

在流的地址后面加 `#video=h264#hardware=rkmpp`：

```yaml
streams:
  # 原样转发，不转码（最省 CPU）
  cam_rtsp: rtsp://user:pass@192.168.1.50:554/stream1

  # 转成 H.264 并用 RKMPP 硬件编码
  cam_h264: ffmpeg:rtsp://user:pass@192.168.1.50:554/stream1#video=h264#hardware=rkmpp

  # 不指定引擎，自动探测（有 rkmpp 就用 rkmpp）
  cam_auto: ffmpeg:rtsp://user:pass@192.168.1.50:554/stream1#video=h264#hardware
```

说明：

- `#video=h264` 表示把视频转成 H.264；要转 H.265 就写 `#video=h265`
- `#hardware=rkmpp` 强制用 RKMPP 引擎；只写 `#hardware` 会走自动探测
- **不加 `#hardware` 就是软件转码**（libx264），CPU 会飙高
- 只写 `ffmpeg:` 前缀加源地址、不带 `#video=` 时，go2rtc 按需触发，不做转码

### 验证硬件加速是否生效

**方法一**：打开 go2rtc Web 界面，硬件列表里应该能看到 `h264_rkmpp`、`hevc_rkmpp`、`mjpeg_rkmpp`。

**方法二**：直接访问探测接口：

```bash
curl http://<HA 地址>:1984/api/ffmpeg/hardware
```

返回里出现 `#video=h264#hardware=rkmpp` 这类条目就说明探测通过。

**方法三**：加一个带 `#hardware=rkmpp` 的流并打开，然后在 HA 的终端里看 go2rtc 日志——出现 `h264_rkmpp` 的 ffmpeg 命令，且 CPU 占用没有明显上升，就是硬编在工作。

### 端口

`host_network: true`，端口直接暴露在宿主机上：

| 端口 | 用途 |
| --- | --- |
| `1984/tcp` | Web 界面与 HTTP API |
| `8554/tcp` | RTSP 转发 |
| `8555/tcp`、`8555/udp` | WebRTC |

### 常见问题

**硬件列表是空的**
先确认「保护模式」已关闭；再确认宿主机有 `/dev/mpp_service`。两者都满足还不行，就看 go2rtc 日志里探测命令的报错。

**转码报 `Unknown encoder 'h264_rkmpp'`**
说明镜像不对——检查应用版本是不是 `1.11.0-rockchip.1`，以及 `config.yaml` 里 `image` 是否指向 `ghcr.io/kylin7226/ha-addon-go2rtc-rockchip`。

**`hevc_rkmpp` 探测是 `ERROR`，日志报 `Failed to init MPP context: -1`**
说明容器里 `/proc/device-tree/compatible` 不可读。确认应用版本至少为 `1.11.0-rockchip.1`，`config.yaml` 里有 `devicetree: true`、`privileged: [SYS_ADMIN]`、`apparmor: false`；启动日志里应出现 `/proc/device-tree/compatible is now available`。如果只有 `h264_rkmpp` / `mjpeg_rkmpp` 是 `OK`、`hevc_rkmpp` 是 `ERROR`，就是这个问题。

**改了 `go2rtc.yaml` 没生效**
go2rtc 会监听配置文件变化并自动重载，但部分改动（比如端口）需要重启应用。改完可以先看日志里有没有 reload 记录。

**和 AlexxIT 的 `go2rtc-rockchip` 能共存吗**
slug 不同（本应用是 `go2rtc_rockchip`），技术上可以同时装，但两者都占 1984/8554/8555 端口，`host_network` 下会冲突，建议只留一个。

---

<a id="en"></a>

## English

go2rtc on RK3588, derived from the upstream Rockchip image `alexxit/go2rtc:1.11.0-rockchip`. The differences from the upstream add-on are that **Rockchip device permissions are granted** and **the dangling device-tree path inside the container is fixed** (which otherwise makes `hevc_rkmpp` init fail), so hardware transcoding actually works.

### Why the upstream add-on has no hardware acceleration

At startup go2rtc runs ffmpeg to probe available hardware encoders (`h264_rkmpp`, `hevc_rkmpp`, `mjpeg_rkmpp`). Rockchip transcoding goes through `/dev/mpp_service`, and also needs `/dev/rga` and `/dev/dma_heap`. The upstream add-on only sets `video: true` and `audio: true`; those nodes never reach the container, every probe fails, and the hardware list stays empty.

This app grants the devices via `full_access`, so the probe succeeds. The image itself is fine — `1.11.0-rockchip` already ships the rkmpp-enabled ffmpeg from MarcA711.

In addition, Docker masks `/sys/firmware` with a read-only tmpfs by default, so `/proc/device-tree` inside the container is a dangling symlink to `/sys/firmware/devicetree/base`. MPP's `hevc_rkmpp` init reads `/proc/device-tree/compatible` to detect the SoC and fails with `Failed to init MPP context: -1` without it, leaving `h264_rkmpp` / `mjpeg_rkmpp` OK but `hevc_rkmpp` as `ERROR`. This app sets `devicetree: true`, `privileged: [SYS_ADMIN]` and `apparmor: false` in `config.yaml`, and the image's startup wrapper bind-mounts Supervisor's `/device-tree` onto `/sys/firmware/devicetree/base` before starting go2rtc, restoring `/proc/device-tree/compatible`.

### Prerequisites

- RK3588 (or another rkmpp-capable Rockchip SoC) with the MPP kernel driver
- Check: `ls /dev/mpp_service` shows the device node
- **"Protection mode" must be turned off** for `full_access` to apply

### Installation

1. **Settings** → **Apps** → **App store** → menu (top right) → **Repositories**, add `https://github.com/kylin7226/ha-addon`.
2. Find **go2rtc (RK3588)** and click **Install** (pulls the image, about 150 MB).
3. When it finishes, **turn off "Protection mode"** on the app page.
4. Start the app and click **go2rtc** in the sidebar to open the web UI (ingress, port 1984).

### Configuration file

go2rtc always reads `/config/go2rtc.yaml`. This app mounts the Home Assistant config directory at `/config`, so the file lives at:

```text
<HA config directory>/go2rtc.yaml
```

Next to `configuration.yaml`. go2rtc starts fine without the file (just no streams); streams added in the web UI are written back there.

### Enabling hardware transcoding

Append `#video=h264#hardware=rkmpp` to the stream URL:

```yaml
streams:
  # Pass-through, no transcoding (cheapest on CPU)
  cam_rtsp: rtsp://user:pass@192.168.1.50:554/stream1

  # Transcode to H.264 with RKMPP hardware encoding
  cam_h264: ffmpeg:rtsp://user:pass@192.168.1.50:554/stream1#video=h264#hardware=rkmpp

  # No engine given: auto-detect (picks rkmpp when available)
  cam_auto: ffmpeg:rtsp://user:pass@192.168.1.50:554/stream1#video=h264#hardware
```

Notes:

- `#video=h264` transcodes to H.264; use `#video=h265` for H.265
- `#hardware=rkmpp` forces the RKMPP engine; plain `#hardware` auto-detects
- **Without `#hardware` it is software transcoding** (libx264) and the CPU will spike
- A bare `ffmpeg:` source without `#video=` is on-demand and does not transcode

### Verifying hardware acceleration

**Option 1**: open the go2rtc web UI; the hardware list should show `h264_rkmpp`, `hevc_rkmpp` and `mjpeg_rkmpp`.

**Option 2**: call the probe endpoint directly:

```bash
curl http://<HA host>:1984/api/ffmpeg/hardware
```

Entries like `#video=h264#hardware=rkmpp` in the response mean the probe passed.

**Option 3**: add a stream with `#hardware=rkmpp`, open it, then check the go2rtc log for an ffmpeg command using `h264_rkmpp`. CPU usage staying flat confirms hardware encoding.

### Ports

`host_network: true`, so ports are exposed directly on the host:

| Port | Purpose |
| --- | --- |
| `1984/tcp` | Web UI and HTTP API |
| `8554/tcp` | RTSP restream |
| `8555/tcp`, `8555/udp` | WebRTC |

### Troubleshooting

**The hardware list is empty**
Make sure "Protection mode" is off, and that the host has `/dev/mpp_service`. If both hold, check the go2rtc log for the probe command's error.

**Transcoding fails with `Unknown encoder 'h264_rkmpp'`**
Wrong image — check the app version is `1.11.0-rockchip.1` and `image` in `config.yaml` points to `ghcr.io/kylin7226/ha-addon-go2rtc-rockchip`.

**`hevc_rkmpp` probe is `ERROR` with `Failed to init MPP context: -1`**
`/proc/device-tree/compatible` is not readable in the container. Make sure the app version is at least `1.11.0-rockchip.1` and `config.yaml` has `devicetree: true`, `privileged: [SYS_ADMIN]` and `apparmor: false`; the startup log should show `/proc/device-tree/compatible is now available`. If only `h264_rkmpp` / `mjpeg_rkmpp` are `OK` and `hevc_rkmpp` is `ERROR`, this is the cause.

**Editing `go2rtc.yaml` had no effect**
go2rtc watches the config file and reloads, but some changes (ports, for example) need an app restart. Check the log for a reload line first.

**Can it coexist with AlexxIT's `go2rtc-rockchip`?**
Different slugs (`go2rtc_rockchip` here), so technically yes, but both bind 1984/8554/8555 under `host_network` and will conflict. Keep only one.

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
