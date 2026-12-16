# 以官方 Rockchip 镜像为基底，只追加两样东西：
#   1. 首启写入 rknn 配置模板的 cont-init 脚本
#   2. rknn 的 device-tree 路径补丁（见 build/patch-rknn.py）
# 本镜像由 CI 构建并推送到 ghcr.io/kylin7226/ha-addon-frigate-rk3588，
# addon 通过 config.yaml 的 image: 直接拉取，不在设备上构建。
# Derive from the upstream Rockchip image and add only two things:
#   1. the cont-init script that seeds the rknn config template
#   2. the rknn device-tree path patch (see build/patch-rknn.py)
# CI builds this and pushes it to ghcr.io/kylin7226/ha-addon-frigate-rk3588;
# the addon pulls it via `image:` in config.yaml instead of building on device.
#
# 为什么需要这一层：Supervisor 不会把 app 目录下的 rootfs/ 拷进容器，
# 只有 Dockerfile 的 COPY 才生效。所以要往镜像里加文件，就必须派生一层。
# Why this layer exists: the Supervisor never copies an app's rootfs/ into the
# container; only `COPY` in a Dockerfile does. Adding files to an upstream image
# therefore requires a derived image.
#
# 不使用 ARG BUILD_FROM：那会被 HA builder 注入成 home-assistant/*-base，
# 覆盖掉我们要的 Frigate 基底。
# Deliberately no ARG BUILD_FROM: the HA builder injects home-assistant/*-base
# there, which would replace the Frigate base we need.
FROM ghcr.io/blakeblackshear/frigate:0.18.4-rk

COPY rootfs /

# 给 rknn 的 SoC 探测加一条回落路径，原因见 build/patch-rknn.py 的说明。
# Add a fallback path to rknn's SoC detection; see build/patch-rknn.py.
COPY build/patch-rknn.py /tmp/patch-rknn.py
RUN python3 /tmp/patch-rknn.py && rm -f /tmp/patch-rknn.py

# 中文界面：Frigate 前端只带了 zh-CN / zh-Hant 两个语言包，但浏览器上报的
# 语言码是 zh，前端会去请求 /locales/zh/*.json，全部 404，界面回落成英文。
# 补几个别名符号链接，让中文能正常加载。
# Chinese UI: Frigate ships zh-CN / zh-Hant only, while browsers report `zh`,
# so the frontend requests /locales/zh/*.json, gets 404 and falls back to
# English. Add alias symlinks so Chinese loads properly.
RUN cd /opt/frigate/web/locales \
    && if [ -d zh-CN ] && [ ! -e zh ]; then ln -s zh-CN zh; fi \
    && if [ -d zh-Hant ] && [ ! -e zh-TW ]; then ln -s zh-Hant zh-TW; fi \
    && if [ -d zh-Hant ] && [ ! -e zh-HK ]; then ln -s zh-Hant zh-HK; fi

LABEL \
    org.opencontainers.image.title="Home Assistant App: Frigate (RK3588)" \
    org.opencontainers.image.description="Frigate for RK3588 with RKNPU detection, plus a first-boot RKNN config template." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
