[简体中文](README.md) | English

# Home Assistant App: Frigate (RK3588)

Frigate on RK3588, using the upstream `-rk` image built for Rockchip. Object
detection runs on the **RKNPU** and video decoding uses **RKMPP**, so the CPU
stays idle.

The only differences from the official Frigate app: the `-rk` image, aarch64
only, and broader privileges so the NPU and hardware decode actually work.

- Requires a Rockchip BSP kernel (5.10 / 6.1) and rknpu driver v0.9.2 or newer
- Requires "Protection mode" to be turned off, or it will not start
- First start seeds a config template that already uses the `rknn` detector
- Built-in go2rtc is exposed on host `1984` (Web/API), `8554` (RTSP) and `8555` (WebRTC); do not run it alongside the standalone `go2rtc_rockchip` app
- Config lives at `/app_configs/frigate_rk3588/config.yml`

Detectors, hardware decode and troubleshooting are covered in [DOCS.md](DOCS.md).
