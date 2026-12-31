# 以官方 Rockchip 镜像为基底，只追加一个启动包装脚本。
# 上游镜像的 go2rtc 已经带 rkmpp 版 ffmpeg，但容器里缺少 /proc/device-tree，
# 导致 MPP 的 H.265 编码器初始化失败；包装脚本在启动前把 Supervisor 挂入的
# /device-tree（config.yaml 的 devicetree: true）bind 到 /sys/firmware/devicetree/base。
# 本镜像由 CI 构建并推送到 ghcr.io/kylin7226/ha-addon-go2rtc-rockchip。
# Derive from the upstream Rockchip image and add only a startup wrapper.
# The upstream image already ships the rkmpp ffmpeg, but containers lack
# /proc/device-tree, so MPP's H.265 encoder init fails. The wrapper bind-mounts
# /device-tree (from `devicetree: true` in config.yaml) onto
# /sys/firmware/devicetree/base before starting go2rtc.
# CI builds this and pushes it to ghcr.io/kylin7226/ha-addon-go2rtc-rockchip.
#
# 不使用 ARG BUILD_FROM：那会被 HA builder 注入成 home-assistant/*-base，
# 覆盖掉我们要的 go2rtc 基底。
# Deliberately no ARG BUILD_FROM: the HA builder injects home-assistant/*-base
# there, which would replace the go2rtc base we need.
FROM alexxit/go2rtc:1.11.0-rockchip

COPY rootfs /

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/ha-entrypoint.sh"]
CMD ["go2rtc", "-config", "/config/go2rtc.yaml"]

LABEL \
    org.opencontainers.image.title="Home Assistant App: go2rtc (RK3588)" \
    org.opencontainers.image.description="go2rtc for RK3588 with RKMPP hardware transcoding and device-tree access for MPP." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
