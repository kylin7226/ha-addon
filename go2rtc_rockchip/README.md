简体中文 | [English](README.en.md)

# Home Assistant 应用：go2rtc (RK3588)

在 RK3588 上跑的 go2rtc，复用上游 Rockchip 镜像 `alexxit/go2rtc:1.10.0-rockchip`。

和上游 addon 的实质区别只有一个：**补上了 Rockchip 设备权限**（`/dev/mpp_service`、`/dev/rga`、`/dev/dma_heap`）。原版只有 `video`/`audio`，go2rtc 启动时的硬件探测会失败，硬件加速列表是空的；这个版本用 `full_access` 放开设备，`h264_rkmpp` / `hevc_rkmpp` / `mjpeg_rkmpp` 才能真正可用。

- 需要关闭「保护模式」，否则无法启动
- 配置文件：`<HA 配置目录>/go2rtc.yaml`
- 硬解写法：`ffmpeg:rtsp://...#video=h264#hardware=rkmpp`

详细用法、验证方法见 [DOCS.md](DOCS.md)。
