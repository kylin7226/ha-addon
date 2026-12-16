#!/bin/sh
# ==============================================================================
# 让 RKNN 运行时（rknnlite）的容器检查通过。
#
# rknnlite 初始化时会检查三个路径，缺任何一个就拒绝启动：
#   /dev/dri/renderD129
#   /proc/device-tree/compatible
#   /usr/lib/librknnrt.so        （镜像里自带，不用管）
#
# 前两个在 Home Assistant 的 app 容器里默认都不存在：
#   1. Supervisor 只给 cgroup 权限，不会用 --device 创建设备节点；
#   2. Docker 默认屏蔽 /sys/firmware，而 /proc/device-tree 是指向
#      /sys/firmware/devicetree/base 的符号链接，于是成了断链。
#
# 本脚本在服务启动前把这两个路径补齐：
#   1. 按 /sys/class/drm/renderD*/dev 里的主次设备号 mknod 出节点；
#   2. 在 /sys/firmware 上盖一个 tmpfs，把 Supervisor 挂进来的 /device-tree
#      （config.yaml 里的 devicetree: true）bind 到 /sys/firmware/devicetree/base，
#      这样 /proc/device-tree/compatible 就能解析到真正的 compatible 文件。
#
# 需要 config.yaml 里的 privileged: [SYS_ADMIN, MKNOD]，否则 mknod / mount 会被拒。
# ==============================================================================

log() {
    echo "[frigate_rk3588] $*"
}

# ------------------------------------------------------------------------------
# 1) /dev/dri/renderD* 设备节点
# ------------------------------------------------------------------------------
for sys_node in /sys/class/drm/renderD*; do
    [ -r "${sys_node}/dev" ] || continue

    name=$(basename "${sys_node}")
    node="/dev/dri/${name}"

    if [ -e "${node}" ]; then
        continue
    fi

    dev=$(cat "${sys_node}/dev")
    major=${dev%%:*}
    minor=${dev##*:}

    mkdir -p /dev/dri
    if mknod "${node}" c "${major}" "${minor}" 2>/dev/null; then
        chmod 666 "${node}"
        log "created ${node} (${major}:${minor})"
    else
        log "WARNING: mknod ${node} (${major}:${minor}) failed, need MKNOD capability"
    fi
done

# ------------------------------------------------------------------------------
# 2) /proc/device-tree/compatible
# ------------------------------------------------------------------------------
if [ -e /proc/device-tree/compatible ]; then
    log "/proc/device-tree/compatible already present"
elif [ ! -d /device-tree ]; then
    log "WARNING: /device-tree missing, is devicetree: true set in config.yaml?"
else
    # /sys/firmware 是 Docker 盖的只读空 tmpfs，先换成可写的
    if mount -t tmpfs -o size=64k tmpfs /sys/firmware 2>/dev/null; then
        mkdir -p /sys/firmware/devicetree/base
        if mount --bind /device-tree /sys/firmware/devicetree/base 2>/dev/null; then
            if [ -e /proc/device-tree/compatible ]; then
                log "/proc/device-tree/compatible is now available"
            else
                log "WARNING: bind mount done but /proc/device-tree still missing"
            fi
        else
            log "WARNING: bind mount /device-tree failed"
        fi
    else
        log "WARNING: cannot mount tmpfs on /sys/firmware, need SYS_ADMIN capability"
    fi
fi
