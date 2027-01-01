# Redroid Android (RK3588)

[中文](README.md) | English

Runs Android on Home Assistant OS for Rock 5B / RK3588 using the upstream
[CNflysky/redroid-rk3588](https://github.com/CNflysky/redroid-rk3588) image
(LineageOS 24 / Android 17, arm64), with built-in GApps, Magisk support, fake Wi-Fi and
Mali-G610 GPU hardware acceleration.

## Kernel prerequisites

The image relies on RK3588 vendor kernel features with no software-rendering fallback. The HAOS-CN
kernel needs: binder IPC + binderfs, PSI, DMA-BUF heaps (system, system-uncached and CMA), and the
Rockchip Mali CSF kbase driver (`/dev/mali0`; HAOS-CN embeds the CSF firmware in `valhall_kbase`).
Mainline Panthor is not supported.

`gpu_mode` defaults to `host` and requires HAOS-CN `19.1.dev530226738210001` or newer (fixes the
`valhall_kbase` power-domain sequence and embeds CSF firmware). `guest` is only a software-rendering
fallback for systems without Mali kbase; LineageOS 24 cannot finish booting in `guest` mode.

The image patches `libalarm_jni.so`, `libinputflinger.so` and `libmeminfo.so` at build time for the
capabilities and BPF map unavailable to Supervisor add-ons, and `run.sh` lowers the container PID
namespace `pid_max` to 65535 for 32-bit Android processes.

## Install

Add this repository in **Settings → Add-ons → Add-on store → Repositories**, then install
**Redroid Android (RK3588)**. Turn off **Protection mode** on the app page, then start it.

## Device identity

`device_type` selects the simulated device: `phone` = Pixel 7 (`panther`, with a generated Luhn-valid
IMEI) or `tablet` = Pixel Tablet (`tangorpro`, no SIM/IMEI, with `ro.vendor.api_level=202404` so
Android hides the IMEI/phone/SIM rows in Settings). Model, brand, manufacturer, device,
fingerprint, serial, fake Wi-Fi MAC/BSSID and IMEI are derived from the selected profile and a
per-installation seed stored in the add-on data directory (`.redroid-identity-seed`), so identity
stays stable across restarts and changes when switching `device_type`; delete the seed file to reset.

## Defaults and root

The default language on first boot is Simplified Chinese and the default timezone is Beijing;
later changes in Android Settings are preserved. The image bundles the Trime Chinese IME (with
the `pinyin_simp` schema) and installs, enables and selects it as the default IME on first boot.
With `magisk` enabled, `magiskd` runs as a long-lived init service so `su` stays available.

## Connecting

```sh
adb connect <HAOS_IP>:5555
scrcpy --tcpip=<HAOS_IP>:5555
```

See [DOCS.md](DOCS.md) for the full options table, ADB authorization and troubleshooting.
