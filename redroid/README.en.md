# Redroid Android (RK3588)

[中文](README.md) | English

Runs Android on Home Assistant OS for Rock 5B / RK3588 using the upstream
[CNflysky/redroid-rk3588](https://github.com/CNflysky/redroid-rk3588) image
(LineageOS 24 / Android 17, arm64), with built-in GApps, Magisk support, fake Wi-Fi and
Mali-G610 GPU hardware acceleration.

## Kernel prerequisites

The image relies on RK3588 vendor kernel features with no software-rendering fallback. The HAOS-CN
kernel needs: binder IPC + binderfs, PSI, DMA-BUF heaps (system, system-uncached and CMA), and the
Rockchip Mali CSF kbase driver (`/dev/mali0` + `mali_csffw.bin`). Mainline Panthor is not supported.

## Install

Add this repository in **Settings → Add-ons → Add-on store → Repositories**, then install
**Redroid Android (RK3588)**. Turn off **Protection mode** on the app page, then start it.

## Connecting

```sh
adb connect <HAOS_IP>:5555
scrcpy --tcpip=<HAOS_IP>:5555
```

See [DOCS.md](DOCS.md) for the full options table, ADB authorization and troubleshooting.
