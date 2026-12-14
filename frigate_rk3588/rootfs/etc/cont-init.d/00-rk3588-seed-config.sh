#!/bin/sh
# ==============================================================================
# 首次启动时写入带 RKNN 检测器的配置模板。
# Seed a config file that already uses the RKNN detector.
#
# 只在 /config/config.yml 不存在时生效，不会覆盖用户已有的配置。
# Only runs when /config/config.yml is missing; never touches an existing file.
# ==============================================================================

CONFIG_FILE="/config/config.yml"

if [ -f "${CONFIG_FILE}" ]; then
    exit 0
fi

echo "[frigate_rk3588] 未找到配置，写入 RKNN 模板 / no config found, seeding RKNN template"

mkdir -p /config

if ! cat > "${CONFIG_FILE}" <<'YAML'
# 由 frigate_rk3588 在首次启动时生成，可直接修改。
# Generated on first start by frigate_rk3588; edit freely.

mqtt:
  enabled: false

# RK3588 的 NPU 检测器。若启动时报 rknn 相关错误，先注释掉这一段回退到 CPU。
# RK3588 NPU detector. If rknn fails to start, comment this block out to fall
# back to the CPU detector.
detectors:
  rknn:
    type: rknn

# Rockchip 硬解，对所有摄像头生效（全局 ffmpeg 配置会被每个摄像头继承）。
# Rockchip hardware decode for every camera; the global block is inherited by
# each camera unless it overrides it.
ffmpeg:
  hwaccel_args: preset-rkmpp

# 目前没有摄像头。cameras 是必填字段，空对象表示「暂未配置」，Frigate 仍会正常启动。
# 添加摄像头时：删掉下面这行 cameras: {}，再取消注释文件末尾的 cameras 段。
# No cameras yet. `cameras` is required, so an empty object means "none
# configured" and Frigate still starts. To add one, delete the `cameras: {}`
# line below and uncomment the cameras block at the end of this file.
cameras: {}

# 取消注释并填入你的摄像头，然后重启应用。
# Uncomment, fill in your camera, then restart the app.
# cameras:
#   front:
#     ffmpeg:
#       inputs:
#         - path: rtsp://user:pass@192.168.1.50:554/stream1
#           roles: [detect, record]
#     detect:
#       width: 1280
#       height: 720
#       fps: 5
YAML
then
    echo "[frigate_rk3588] 写入失败 / failed to write ${CONFIG_FILE}" >&2
    exit 1
fi

echo "[frigate_rk3588] 模板已写入 / template written: ${CONFIG_FILE}"
