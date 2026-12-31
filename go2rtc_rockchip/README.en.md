[简体中文](README.md) | English

# Home Assistant App: go2rtc (RK3588)

go2rtc on RK3588, derived from the upstream Rockchip image `alexxit/go2rtc:1.11.0-rockchip`.

There are two meaningful differences from the upstream add-on: **Rockchip device
permissions are granted** (`/dev/mpp_service`, `/dev/rga`, `/dev/dma_heap`), and
**the dangling device-tree path inside the container is fixed** (Docker masks
`/sys/firmware`, which makes `hevc_rkmpp` init fail). The upstream add-on only
sets `video`/`audio`, so go2rtc's startup hardware probe fails and the hardware
list stays empty. This version grants the devices via `full_access` and mounts
`/device-tree` onto `/sys/firmware/devicetree/base` in the startup wrapper, so
`h264_rkmpp` / `hevc_rkmpp` / `mjpeg_rkmpp` actually work.

- "Protection mode" must be turned off, or it will not start
- Config file: `<HA config directory>/go2rtc.yaml`
- Hardware transcoding syntax: `ffmpeg:rtsp://...#video=h264#hardware=rkmpp`

See [DOCS.md](DOCS.md) for usage and verification.
