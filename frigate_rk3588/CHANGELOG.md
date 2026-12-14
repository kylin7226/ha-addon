# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致，并对应上游镜像的 tag。
The version must match `version` in `config.yaml` and the upstream image tag.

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
