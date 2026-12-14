# 更新日志 / Changelog

本应用的版本号必须与 `config.yaml` 里的 `version` 一致。
The version here must match `version` in `config.yaml`.

## 1.1.0

- 对齐 Home Assistant 2026.12：新增 `homeassistant: "2026.12.0"` 最低版本要求。
- 基础镜像升级到 Alpine 3.24，与当前 `home-assistant/docker-base` 一致。
- 服务脚本 shebang 改为 `#!/command/with-contenv bashio`（官方新路径）。
- 文档与界面改为中英双语，中文为默认；新增 `translations/zh-Hans.yaml`。
- 默认 `message` 改为中文。

### English

- Aligned with Home Assistant 2026.12 by declaring `homeassistant: "2026.12.0"`.
- Base image bumped to Alpine 3.24, matching current `home-assistant/docker-base`.
- Service shebang switched to `#!/command/with-contenv bashio` (the current official path).
- Documentation and UI are now bilingual, Chinese first. Added `translations/zh-Hans.yaml`.
- Default `message` is now Chinese.

## 1.0.0

- 首个版本。
- 由 nginx 在 8099 端口提供 Web 界面，支持 ingress。
- `message` 与 `show_system_info` 两个选项。
- amd64 / aarch64 多架构构建工作流。

### English

- Initial release.
- Web UI served by nginx on port 8099, available through ingress.
- `message` and `show_system_info` options.
- Multi-arch build workflow for `amd64` and `aarch64`.
