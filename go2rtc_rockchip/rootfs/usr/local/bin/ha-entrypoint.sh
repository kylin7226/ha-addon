#!/bin/sh
# 让 /proc/device-tree/compatible 在容器内可读。
#
# Docker 默认用只读 tmpfs 屏蔽 /sys/firmware，而 /proc/device-tree 是指向
# /sys/firmware/devicetree/base 的符号链接，于是成了断链。MPP 初始化
# hevc_rkmpp 时需要读 compatible 判断 SoC，读不到就报
# "Failed to init MPP context: -1"。
#
# 与 frigate_rk3588 的做法一致：用 Supervisor 挂进来的 /device-tree
# （config.yaml 的 devicetree: true）覆盖 /sys/firmware/devicetree/base。
# 需要 config.yaml 里的 privileged: [SYS_ADMIN] 和 apparmor: false。
#
# Make /proc/device-tree/compatible readable inside the container.
# Docker masks /sys/firmware with a read-only tmpfs, leaving the
# /proc/device-tree symlink dangling; MPP's hevc_rkmpp init needs the
# compatible string and fails with "Failed to init MPP context: -1".
# Same approach as frigate_rk3588: bind the Supervisor-provided /device-tree
# (from `devicetree: true` in config.yaml) over /sys/firmware/devicetree/base.
# Requires `privileged: [SYS_ADMIN]` and `apparmor: false` in config.yaml.
set -e

if [ ! -e /proc/device-tree/compatible ]; then
    if [ ! -d /device-tree ]; then
        echo "[go2rtc_rockchip] WARNING: /device-tree missing, is devicetree: true set in config.yaml?" >&2
    elif mount -t tmpfs -o size=64k tmpfs /sys/firmware 2>/dev/null; then
        mkdir -p /sys/firmware/devicetree/base
        if mount --bind /device-tree /sys/firmware/devicetree/base 2>/dev/null; then
            if [ -e /proc/device-tree/compatible ]; then
                echo "[go2rtc_rockchip] /proc/device-tree/compatible is now available"
            else
                echo "[go2rtc_rockchip] WARNING: bind mount done but /proc/device-tree still missing" >&2
            fi
        else
            echo "[go2rtc_rockchip] WARNING: bind mount /device-tree failed" >&2
        fi
    else
        echo "[go2rtc_rockchip] WARNING: cannot mount tmpfs on /sys/firmware, need SYS_ADMIN capability" >&2
    fi
fi

exec "$@"
