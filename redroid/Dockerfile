ARG REDROID_TAG=lineage-24
FROM cnflysky/redroid-rk3588:${REDROID_TAG}
COPY run.sh /redroid-run.sh
ENTRYPOINT ["/system/bin/sh", "/redroid-run.sh"]

LABEL \
    org.opencontainers.image.title="Home Assistant App: Redroid Android (RK3588)" \
    org.opencontainers.image.description="Android (redroid-rk3588) on Rock 5B / RK3588 with Mali GPU and ADB." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
