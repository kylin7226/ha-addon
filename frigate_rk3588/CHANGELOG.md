# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致，并对应上游镜像的 tag。
The version must match `version` in `config.yaml` and the upstream image tag.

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
