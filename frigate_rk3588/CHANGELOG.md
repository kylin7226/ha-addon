# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致，并对应上游镜像的 tag。
The version must match `version` in `config.yaml` and the upstream image tag.

## 0.18.4-rk.11

- 开放 Frigate 内置 go2rtc 的标准端口：`1984`（Web/API）、`8554`（RTSP 转发）、`8555/tcp` 与 `8555/udp`（WebRTC）均映射到宿主同名端口，替代独立 `go2rtc_rockchip` 应用；Frigate 自带的 go2rtc 版本为 1.9.14（`b5948cf`），RKMPP 硬解探测 `h264_rkmpp`/`hevc_rkmpp`/`mjpeg_rkmpp` 均可用。
- 注意：这些标准端口会与独立 `go2rtc_rockchip`（`host_network` 占用 1984/8554/8555）冲突，两者不要同时运行；内置 go2rtc 的流配置应写在 Frigate `config.yml` 的 `go2rtc:` 段，直接通过 go2rtc Web UI 的修改可能不会持久化。

### English

- Expose Frigate's built-in go2rtc on standard host ports: `1984` (Web/API), `8554` (RTSP restream), and `8555/tcp` + `8555/udp` (WebRTC), replacing the standalone `go2rtc_rockchip` app. Frigate bundles go2rtc 1.9.14 (`b5948cf`) with working RKMPP probes for `h264_rkmpp` / `hevc_rkmpp` / `mjpeg_rkmpp`.
- Note: these standard ports conflict with the standalone `go2rtc_rockchip` app (`host_network` uses 1984/8554/8555); do not run both. Configure streams under the `go2rtc:` section of Frigate's `config.yml`; changes made directly in the go2rtc Web UI may not persist.

## 0.18.4-rk.10

- 修正 `0.18.4-rk.9` 的端口映射方向：Supervisor 的 `ports` 键是容器端口、值是宿主端口，因此改为 `8555/tcp: 8556`、`8555/udp: 8556`（容器 8555 → 宿主 8556），避开 go2rtc 占用的宿主 8555。

### English

- Fixed the port mapping direction in `0.18.4-rk.9`: Supervisor's `ports` keys are container ports and values are host ports, so use `8555/tcp: 8556` and `8555/udp: 8556` (container 8555 → host 8556) to avoid go2rtc's host 8555.

## 0.18.4-rk.9

- 宿主 WebRTC 端口从 8555 改为 8556（容器内部仍是 8555），避免与 `go2rtc_rockchip`（`host_network` 占用 8555）冲突，使三个应用可同时安装运行。

### English

- Move host WebRTC ports from 8555 to 8556 (container still listens on 8555) to avoid conflicting with `go2rtc_rockchip` (`host_network` uses 8555), allowing all three apps to run together.

## 0.18.4-rk.8

- 修复 `0.18.4-rk.7` 中 `mknod /dev/dri/renderD129` 因 Supervisor 只读绑定 `/dev` 而报 `EROFS` 的问题：在 `/dev/dri` 上覆盖私有 tmpfs 并复制原有节点后再创建别名。

### English

- Fixed `mknod /dev/dri/renderD129` failing with `EROFS` in `0.18.4-rk.7` because Supervisor bind-mounts `/dev` read-only: mount a private tmpfs on `/dev/dri`, copy the existing nodes, then create the alias.

## 0.18.4-rk.7

- 修复 HAOS-CN 主线内核下 RKNN 检测初始化失败：rknnlite 硬编码检查 `/dev/dri/renderD129`，而主线 rknpu 驱动把 NPU 暴露为 `renderD128`。`01-rknn-device-nodes.sh` 现在按 NPU 的 `/sys/class/drm/renderD*/dev` 主次设备号额外创建 `/dev/dri/renderD129` 别名节点，无需修改 rknnlite 运行库。

### English

- Fixed RKNN detector initialization on HAOS-CN's mainline kernel: rknnlite hardcodes a check for `/dev/dri/renderD129`, while the mainline rknpu driver exposes the NPU as `renderD128`. `01-rknn-device-nodes.sh` now creates a `/dev/dri/renderD129` alias with the NPU render node's major/minor from `/sys/class/drm/renderD*/dev`.

## 0.18.4-rk

- 自动跟进上游更新到 0.18.4-rk。

### English

- Auto-synced upstream to 0.18.4-rk.

## 0.18.4-rk.6

- 修复中文界面加载失败：Frigate 只带 `zh-CN` / `zh-Hant` 语言包，浏览器上报的语言码是 `zh`，前端请求 `/locales/zh/*.json` 全部 404，界面回落英文。镜像里补了 `zh -> zh-CN`、`zh-TW -> zh-Hant`、`zh-HK -> zh-Hant` 三个别名链接。
- cont-init 提前创建 `/tmp/cache`，消除 `run.user: line 63: /tmp/cache/homekit_config.json: No such file or directory` 和随后的 `Failed to convert HomeKit config to JSON` 两条报错。
- 文档新增「日志里的正常噪音」一节，说明 onnxruntime GPU 探测、nginx 启动期 502、无摄像头时的 preview 404 都是无害的。

### English

- Fixed Chinese UI failing to load: Frigate ships only `zh-CN` / `zh-Hant` locale folders while browsers report `zh`, so `/locales/zh/*.json` 404s and the UI falls back to English. The image now adds `zh -> zh-CN`, `zh-TW -> zh-Hant` and `zh-HK -> zh-Hant` alias symlinks.
- cont-init now creates `/tmp/cache` early, removing the `run.user: line 63: /tmp/cache/homekit_config.json: No such file or directory` error and the following `Failed to convert HomeKit config to JSON` warning.
- Docs gained a "benign log noise" section covering the onnxruntime GPU probe, the nginx 502 during boot and the preview 404 when no cameras exist.

## 0.18.4-rk.5

- 修复 RKNN 运行时初始化失败：`Failed to initialize RKNN runtime`，日志里带 `It is detected that some necessary files are missing in the container`。
- 根因：补丁只解决了 Frigate 自己的 SoC 探测，rknnlite 初始化时还会检查 `/dev/dri/renderD129` 和 `/proc/device-tree/compatible` 是否存在。前者因为 Supervisor 不用 `--device` 而缺失，后者因为 Docker 屏蔽 `/sys/firmware` 而是断链。
- 新增 cont-init 脚本 `01-rknn-device-nodes.sh`：按 `/sys/class/drm/renderD*/dev` 的主次设备号 mknod 出节点；在 `/sys/firmware` 上盖 tmpfs 并把 `/device-tree` bind 到 `/sys/firmware/devicetree/base`，让 `/proc/device-tree/compatible` 可读。
- `privileged` 增加 `SYS_ADMIN`、`MKNOD`。

### English

- Fixed RKNN runtime initialisation: `Failed to initialize RKNN runtime`, accompanied by `It is detected that some necessary files are missing in the container`.
- Root cause: the patch only fixed Frigate's own SoC probe. rknnlite additionally checks that `/dev/dri/renderD129` and `/proc/device-tree/compatible` exist. The former is absent because the Supervisor never passes `--device`; the latter is a dangling symlink because Docker masks `/sys/firmware`.
- New cont-init script `01-rknn-device-nodes.sh`: creates device nodes from the major:minor in `/sys/class/drm/renderD*/dev`; mounts a tmpfs over `/sys/firmware` and bind-mounts `/device-tree` onto `/sys/firmware/devicetree/base` so `/proc/device-tree/compatible` resolves.
- `privileged` gains `SYS_ADMIN` and `MKNOD`.

## 0.18.4-rk.4

- 改回**拉取预构建镜像**：`image: ghcr.io/kylin7226/ha-addon-frigate-rk3588`，安装时不再在设备上构建。
- CI 新增 `frigate_rk3588` 构建组：基于 `ghcr.io/blakeblackshear/frigate:0.18.4-rk` 派生，构建后推送到 ghcr。
- 派生的两样东西不变：rknn 的 device-tree 补丁、首启配置模板。
- 为什么不直接用官方镜像：官方 `rknn.py` 硬编码读 `/proc/device-tree/compatible`，而 HA app 拿不到 `systempaths=unconfined`，不补丁 NPU 检测起不来；而 Supervisor 不认 app 目录的 `rootfs/`，只能通过 Dockerfile 的 `COPY` 加文件。

### English

- Back to **pulling a prebuilt image**: `image: ghcr.io/kylin7226/ha-addon-frigate-rk3588`; nothing is built on device at install time.
- CI gained a `frigate_rk3588` job group: derives from `ghcr.io/blakeblackshear/frigate:0.18.4-rk` and pushes to ghcr.
- The two additions are unchanged: the rknn device-tree patch and the first-boot config template.
- Why not the upstream image directly: upstream `rknn.py` hardcodes `/proc/device-tree/compatible`, and HA apps cannot get `systempaths=unconfined`, so without the patch NPU detection fails; and the Supervisor ignores an app's `rootfs/`, so files can only be added via `COPY` in a Dockerfile.

## 0.18.4-rk.3

- 修复启用 `rknn` 后启动失败：`Exception: Make sure to run docker in privileged mode.`，随后被 watchdog 判定 `Detection appears to have stopped` 并退出。
- 根因不是权限不足：`rknn.get_soc()` 硬编码读 `/proc/device-tree/compatible`，而 Docker 默认屏蔽 `/sys/firmware`，容器里该符号链接是断的，`open()` 抛 `FileNotFoundError`。
- 解决：`config.yaml` 增加 `devicetree: true`（把宿主机设备树挂到 `/device-tree`），镜像内加一个精确匹配的补丁，让 `get_soc()` 在原路径不可用时回落到 `/device-tree/compatible`。
- 补丁带断言：上游代码一旦改动，构建会失败而不是静默失效。
- 注意：`0.18.4-rk` / `.1` / `.2` 在启用 rknn 后都会踩到这个，只有用默认 CPU 检测器时才不报。

### English

- Fixed the startup failure when `rknn` is enabled: `Exception: Make sure to run docker in privileged mode.`, followed by the watchdog reporting `Detection appears to have stopped` and exiting.
- The root cause is not missing privileges: `rknn.get_soc()` hardcodes `/proc/device-tree/compatible`, but Docker masks `/sys/firmware`, so that symlink dangles inside the container and `open()` raises `FileNotFoundError`.
- Fix: `devicetree: true` in `config.yaml` mounts the host device tree at `/device-tree`, plus an exact-match patch in the image so `get_soc()` falls back to `/device-tree/compatible`.
- The patch asserts its anchor: if upstream changes that code, the build fails instead of silently doing nothing.
- Note: `0.18.4-rk`, `.1` and `.2` all hit this once rknn is enabled; it only stayed hidden with the default CPU detector.

## 0.18.4-rk.2

- 首启模板补上全局 `ffmpeg.hwaccel_args: preset-rkmpp`，新增摄像头时自动继承硬解配置，不必每个摄像头单独写。
- 文档的最小配置示例同步改成全局 ffmpeg 写法。

### English

- The first-boot template now sets a global `ffmpeg.hwaccel_args: preset-rkmpp`, so every camera added later inherits hardware decode without repeating it.
- The minimal config example in the docs uses the global ffmpeg form too.

## 0.18.4-rk.1

- 改为派生镜像：`Dockerfile` 基于 `ghcr.io/blakeblackshear/frigate:0.18.4-rk`，由 Supervisor 在设备上构建。
- 新增 `cont-init` 脚本：首次启动自动写入带 `rknn` 检测器的配置模板，不必先跑一轮 CPU 检测再手改。
- 模板只在 `config.yml` 不存在时写入，不覆盖已有配置。
- 背景：Supervisor 不会把 app 目录下的 `rootfs/` 拷进容器，纯镜像型 app 无法追加文件，因此必须派生一层。

### English

- Now a derived image: the `Dockerfile` builds on `ghcr.io/blakeblackshear/frigate:0.18.4-rk` and is built on device by the Supervisor.
- Added a `cont-init` script that seeds a config template using the `rknn` detector on first start, so the first run no longer falls back to CPU detection.
- The template is only written when `config.yml` is missing; existing configs are never overwritten.
- Why: the Supervisor never copies an app's `rootfs/` into the container, so an image-only app cannot add files; a derived layer is required.

## 0.18.4-rk

- 首个版本，对应 Frigate 0.18.4 的 Rockchip 构建。
- 使用 `ghcr.io/blakeblackshear/frigate:0.18.4-rk`，不在设备上构建。
- `full_access` + `apparmor: false`，让 RKNPU 检测与 RKMPP 硬解可用。
- 仅支持 aarch64。
- 双语文档，含 rknn 检测器与 `preset-rkmpp` 配置示例。

### English

- Initial release, tracking the Rockchip build of Frigate 0.18.4.
- Uses `ghcr.io/blakeblackshear/frigate:0.18.4-rk`; nothing is built on device.
- `full_access` + `apparmor: false` so RKNPU detection and RKMPP decode work.
- aarch64 only.
- Bilingual docs with rknn detector and `preset-rkmpp` examples.
