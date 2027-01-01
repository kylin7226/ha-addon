简体中文 | [English](README.en.md)

# Home Assistant 应用：Frigate (RK3588)

在 RK3588 上跑的 Frigate。用上游为 Rockchip 构建的 `-rk` 镜像，目标检测走 **RKNPU**，视频解码走 **RKMPP**，不靠 CPU 硬扛。

和官方 Frigate 应用的区别只有一个：镜像换成 `-rk` 版、只支持 aarch64、权限开得更足，好让 NPU 和硬解能用。

- 需要 Rockchip BSP 内核（5.10 / 6.1）+ rknpu 驱动 ≥ v0.9.2
- 需要关闭「保护模式」，否则无法启动
- 首次启动会自动写入带 `rknn` 检测器的配置模板，不用先跑一轮 CPU 检测
- 内置 go2rtc 已开放到宿主 `1984`（Web/API）、`8554`（RTSP）、`8555`（WebRTC），不能与独立 `go2rtc_rockchip` 同时运行
- 配置写在 `/app_configs/frigate_rk3588/config.yml`

完整的检测器、硬解、排错说明见 [DOCS.md](DOCS.md)。
