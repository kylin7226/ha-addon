[简体中文](README.md) | English

# Home Assistant App: go2rtc (RK3588)

go2rtc on RK3588, reusing the upstream Rockchip image `alexxit/go2rtc:1.10.0-rockchip`.

The one meaningful difference from the upstream add-on: **Rockchip device
permissions are granted** (`/dev/mpp_service`, `/dev/rga`, `/dev/dma_heap`). The
upstream add-on only sets `video`/`audio`, so go2rtc's startup hardware probe
fails and the hardware list stays empty. This version grants the devices via
`full_access`, so `h264_rkmpp` / `hevc_rkmpp` / `mjpeg_rkmpp` actually work.

- "Protection mode" must be turned off, or it will not start
- Config file: `<HA config directory>/go2rtc.yaml`
- Hardware transcoding syntax: `ffmpeg:rtsp://...#video=h264#hardware=rkmpp`

See [DOCS.md](DOCS.md) for usage and verification.
