# 更新日志 / Changelog

版本号必须与 `config.yaml` 的 `version` 一致，并对应上游镜像的 tag。
The version must match `version` in `config.yaml` and the upstream image tag.

## 1.11.0-rockchip

- 升级到上游 `alexxit/go2rtc:1.11.0-rockchip`（从 1.10.0 升级）。
- 配置不变：`full_access`、`host_network`、ingress 1984、`config:rw`。

### English

- Upgraded to upstream `alexxit/go2rtc:1.11.0-rockchip` (from 1.10.0).
- Configuration unchanged: `full_access`, `host_network`, ingress on 1984, `config:rw`.

## 1.10.0-rockchip

- 首个版本，基于上游 `alexxit/go2rtc:1.10.0-rockchip`（上游 addon 仍停在 1.9.14）。
- 新增 `full_access: true`，放开 `/dev/mpp_service`、`/dev/rga`、`/dev/dma_heap`，让 go2rtc 的硬件探测能通过，`h264_rkmpp` / `hevc_rkmpp` / `mjpeg_rkmpp` 可用。
- 其余配置沿用上游：`host_network`、ingress 1984、`config:rw`（`go2rtc.yaml` 在 HA 配置目录）。
- 双语文档，含 `#hardware=rkmpp` 写法与验证方法。

### English

- Initial release, based on upstream `alexxit/go2rtc:1.10.0-rockchip` (the upstream add-on still pins 1.9.14).
- Added `full_access: true` to expose `/dev/mpp_service`, `/dev/rga` and `/dev/dma_heap`, so go2rtc's hardware probe passes and `h264_rkmpp` / `hevc_rkmpp` / `mjpeg_rkmpp` become usable.
- Everything else follows upstream: `host_network`, ingress on 1984, `config:rw` (`go2rtc.yaml` in the HA config directory).
- Bilingual docs with `#hardware=rkmpp` syntax and verification steps.
