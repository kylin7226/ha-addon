# https://contributors.home-assistant.io/apps/guides/dockerfile/
#
# BUILD_FROM is injected by the Supervisor/builder with the architecture
# specific base image (e.g. ghcr.io/home-assistant/amd64-base:3.23).
# The default below is only a fallback for a plain `docker build`.
ARG BUILD_FROM=ghcr.io/home-assistant/base:3.23
FROM ${BUILD_FROM}

# ------------------------------------------------------------------------------
# Install what your app needs. nginx is only here to serve the demo web UI.
# Replace it with your own packages.
# ------------------------------------------------------------------------------
RUN apk add --no-cache nginx

# Copy the root filesystem: nginx config + s6-overlay service definition.
COPY rootfs /

LABEL \
    org.opencontainers.image.title="Home Assistant App: Example App" \
    org.opencontainers.image.description="Minimal starting point for a Home Assistant app." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
