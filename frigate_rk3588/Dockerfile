# 以官方 Rockchip 镜像为基底，只追加「首次启动写入配置模板」这一个能力。
# Derive from the upstream Rockchip image and add only the first-boot seed.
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

LABEL \
    org.opencontainers.image.title="Home Assistant App: Frigate (RK3588)" \
    org.opencontainers.image.description="Frigate for RK3588 with RKNPU detection, plus a first-boot RKNN config template." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
