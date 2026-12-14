# https://contributors.home-assistant.io/apps/guides/dockerfile/
#
# BUILD_FROM 由 Supervisor / builder 按架构注入（例如
# ghcr.io/home-assistant/amd64-base:3.24）。下面的默认值只用于本地 docker build。
# BUILD_FROM is injected per architecture by the Supervisor/builder; the default
# below is only a fallback for a plain `docker build`.
ARG BUILD_FROM=ghcr.io/home-assistant/base:3.24
FROM ${BUILD_FROM}

# ------------------------------------------------------------------------------
# 安装应用需要的软件包。nginx 只用于演示 Web 界面，换成你自己的即可。
# Install what your app needs. nginx only serves the demo web UI.
# ------------------------------------------------------------------------------
RUN apk add --no-cache nginx

# 复制根文件系统：nginx 配置 + s6-overlay 服务定义。
# Copy the root filesystem: nginx config + s6-overlay service definition.
COPY rootfs /

LABEL \
    org.opencontainers.image.title="Home Assistant App: Example App" \
    org.opencontainers.image.description="Minimal bilingual starting point for a Home Assistant app." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
