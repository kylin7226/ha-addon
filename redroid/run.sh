#!/system/bin/sh

OPTIONS=/data/options.json

log() {
    echo "[redroid] $*"
}

die() {
    echo "[redroid] ERROR: $*" >&2
    exit 1
}

json_raw() {
    [ -f "$OPTIONS" ] || return 0
    sed -n 's/^[[:space:]]*"'"$1"'"[[:space:]]*:[[:space:]]*\(.*\)$/\1/p' "$OPTIONS" \
        | head -n 1 \
        | sed 's/,[[:space:]]*$//'
}

opt_bool() {
    value=$(json_raw "$1")
    case "$value" in
        true) echo 1 ;;
        false) echo 0 ;;
        *) echo "$2" ;;
    esac
}

opt_int() {
    value=$(json_raw "$1")
    case "$value" in
        ''|*[!0-9]*) echo "$2" ;;
        *) echo "$value" ;;
    esac
}

opt_float() {
    value=$(json_raw "$1")
    case "$value" in
        ''|*[!0-9.]*) echo "$2" ;;
        *) echo "$value" ;;
    esac
}

opt_str() {
    value=$(json_raw "$1")
    case "$value" in
        \"*\")
            value=${value#\"}
            value=${value%\"}
            printf '%s' "$value" | sed 's/\\"/"/g; s/\\\\/\\/g'
            ;;
        *)
            printf '%s' "$2"
            ;;
    esac
}

GPU_MODE=$(opt_str gpu_mode host)

setup_dev() {
    # Supervisor bind-mounts the host /dev read-only. Replace it with a
    # container-private tmpfs and copy the host device nodes into it so Android
    # can create /dev/binderfs and /dev/__properties__ without touching host /dev.
    if mkdir -p /tmp/redroid-host-dev 2>/dev/null \
        && { mount -o bind /dev /tmp/redroid-host-dev 2>/dev/null \
            || mount -o rbind /dev /tmp/redroid-host-dev 2>/dev/null; }; then
        if mount -t tmpfs -o mode=0755,size=64m tmpfs /dev 2>/dev/null; then
            mkdir -p /dev/shm /dev/mqueue 2>/dev/null
            mount -t tmpfs -o mode=1777,size=64m tmpfs /dev/shm 2>/dev/null
            mount -t mqueue mqueue /dev/mqueue 2>/dev/null

            for path in /tmp/redroid-host-dev/*; do
                [ -e "$path" ] || continue
                [ -L "$path" ] && continue
                name=${path##*/}
                case "$name" in
                    pts|shm|mqueue|hugepages|binderfs|binder|hwbinder|vndbinder|watchdog*)
                        continue
                        ;;
                esac
                if [ "$GPU_MODE" != "host" ] && [ "$name" = "mali0" ]; then
                    continue
                fi
                if [ -d "$path" ]; then
                    mkdir -p "/dev/$name" 2>/dev/null
                    cp -a "$path"/. "/dev/$name/" 2>/dev/null
                else
                    cp -a "$path" "/dev/$name" 2>/dev/null || rm -f "/dev/$name"
                fi
            done

            ln -sf /proc/self/fd /dev/fd 2>/dev/null
            ln -sf /proc/self/fd/0 /dev/stdin 2>/dev/null
            ln -sf /proc/self/fd/1 /dev/stdout 2>/dev/null
            ln -sf /proc/self/fd/2 /dev/stderr 2>/dev/null
            return 0
        fi
    fi

    log "tmpfs /dev setup failed, remounting /dev read-write"
    if mount -o remount,rw /dev 2>/dev/null \
        && : > /dev/.redroid-rw-test 2>/dev/null; then
        rm -f /dev/.redroid-rw-test
        return 0
    fi

    return 1
}

if ! grep -q binder /proc/filesystems; then
    die "binderfs not found in /proc/filesystems. Enable CONFIG_ANDROID_BINDER_IPC=y and CONFIG_ANDROID_BINDERFS=y in the host kernel."
fi

if [ ! -r /proc/pressure/memory ]; then
    log "WARN: /proc/pressure/memory not readable (CONFIG_PSI=y is required by Android)"
fi

if ! setup_dev; then
    die "Unable to prepare a writable /dev; Android init needs to create /dev/binderfs. Check that SYS_ADMIN is granted and protection mode is disabled."
fi

if [ "$GPU_MODE" = "host" ]; then
    if [ ! -c /dev/mali0 ]; then
        die "Mali GPU device /dev/mali0 not found. This image needs the Rockchip Mali CSF kbase driver (CONFIG_MALI_VALHALL/CONFIG_MALI_BIFROST), not mainline Panthor."
    fi
else
    log "GPU mode=$GPU_MODE (software rendering); /dev/mali0 is not exposed to Android"
fi

if [ ! -d /dev/dma_heap ]; then
    die "DMA-BUF heap directory /dev/dma_heap not found. Enable CONFIG_DMABUF_HEAPS=y, CONFIG_DMABUF_HEAPS_SYSTEM=y and CONFIG_DMABUF_HEAPS_CMA=y."
fi

if [ ! -c /dev/dma_heap/system-uncached ]; then
    log "WARN: /dev/dma_heap/system-uncached not found. Android graphics allocation needs this heap; update the HAOS-CN kernel (rock5b-0006) if startup fails."
fi

mount -o remount,rw /sys 2>/dev/null
mount -o remount,rw /sys/fs/cgroup 2>/dev/null
mount -o remount,rw /proc/sys 2>/dev/null

# Android's 32-bit bionic only supports pids <= 65535 (pthread_mutex_t stores
# 16-bit TIDs). systemd raises the host kernel.pid_max to 4194304, Docker's
# private PID namespace inherits it, and 32-bit processes (crash_dump32,
# webview_zygote, ...) then abort and respawn crash_dump32 until pids.max/OOM.
# pid_max is per PID namespace, so lowering it here keeps new pids in range
# without touching the host.
if echo 65535 > /proc/sys/kernel/pid_max 2>/dev/null; then
    log "pid_max=$(cat /proc/sys/kernel/pid_max)"
else
    log "WARN: failed to lower /proc/sys/kernel/pid_max; 32-bit Android processes may crash"
fi

# Android init sets up /sys/fs/cgroup/system/uid_* and enables controllers on
# the cgroup v2 root. Under Docker's private cgroup namespace that root is
# initially empty and cannot enable controllers while PID 1 lives in it, which
# makes ueventd/apexd-bootstrap fail with ENOENT and triggers an Android reboot
# (reaching the host via sysrq). Move into a child cgroup first so the root has
# no processes and controllers can be enabled.
if [ -w /sys/fs/cgroup/cgroup.subtree_control ]; then
    mkdir -p /sys/fs/cgroup/redroid 2>/dev/null
    if echo $$ > /sys/fs/cgroup/redroid/cgroup.procs 2>/dev/null; then
        for ctrl in cpuset cpu io memory pids; do
            echo "+$ctrl" > /sys/fs/cgroup/cgroup.subtree_control 2>/dev/null
        done
    fi
fi

rewrite_rc() {
    f=$1
    shift
    [ -f "$f" ] || return 0
    sed "$@" "$f" > /tmp/rc.new || return 0
    cat /tmp/rc.new > "$f"
    rm -f /tmp/rc.new
}

# Supervisor's add-on capability whitelist excludes SYSLOG, BLOCK_SUSPEND and
# WAKE_ALARM; drop them from Android init services before starting init.
patch_init_rc() {
    rewrite_rc /system/etc/init/netbpfload.rc \
        -e 's|^    write /proc/sys/kernel/kptr_restrict 1$|    write /proc/sys/kernel/kptr_restrict 0|' \
        -e 's|^    exec_start bpfloader$|    exec_start redroid_bpfloader|'
    if grep -q '^    exec_start redroid_bpfloader$' /system/etc/init/netbpfload.rc \
        && ! grep -q '^service redroid_bpfloader ' /system/etc/init/netbpfload.rc; then
        printf '%s\n' '' \
            'service redroid_bpfloader /apex/com.android.tethering/bin/netbpfload' \
            '    disabled' \
            '    capabilities CHOWN SYS_ADMIN NET_ADMIN' \
            '    group root graphics network_stack net_admin net_bw_acct net_bw_stats net_raw system' \
            '    user root' \
            '    file /dev/kmsg w' \
            '    rlimit memlock 1073741824 1073741824' \
            '    oneshot' >> /system/etc/init/netbpfload.rc
    fi
    rewrite_rc /system/etc/init/android.system.suspend-service.rc \
        -e 's|^    capabilities BLOCK_SUSPEND$|    capabilities|'
    rewrite_rc /system/etc/init/audioserver.rc \
        -e 's|^    capabilities BLOCK_SUSPEND SYS_NICE WAKE_ALARM$|    capabilities SYS_NICE|'
    rewrite_rc /vendor/etc/init/health-redroid.rc \
        -e 's|^    capabilities WAKE_ALARM BLOCK_SUSPEND$|    capabilities|'
    rewrite_rc /vendor/etc/init/android.hardware.audio.service.rc \
        -e 's|^    capabilities BLOCK_SUSPEND SYS_NICE$|    capabilities SYS_NICE|'
    rewrite_rc /vendor/etc/init/rild.rc \
        -e 's|^    capabilities BLOCK_SUSPEND NET_ADMIN NET_RAW$|    capabilities NET_ADMIN NET_RAW|'
    for f in /init.rc /system/etc/init/*.rc /system/etc/init/hw/*.rc /vendor/etc/init/*.rc; do
        [ -f "$f" ] || continue
        rewrite_rc "$f" -e '/reboot_on_failure/d'
    done
}

patch_init_rc

WIDTH=$(opt_int width 1080)
HEIGHT=$(opt_int height 1920)
FPS=$(opt_int fps 60)
DPI=$(opt_int dpi 320)
MAGISK=$(opt_bool magisk 0)
FAKE_WIFI=$(opt_bool fake_wifi 0)
FAKE_WIFI_SSID=$(opt_str fake_wifi_ssid FakeWiFi)
FAKE_WIFI_BSSID=$(opt_str fake_wifi_bssid 66:55:44:33:22:11)
FAKE_WIFI_MAC=$(opt_str fake_wifi_mac 11:22:33:44:55:66)
FAKE_WIFI_SPEED=$(opt_int fake_wifi_speed 866)
ADB_SECURE=$(opt_bool adb_secure 1)
CREATE_SECURE_DISPLAY=$(opt_bool create_secure_display 1)
ENABLE_INPUT_SUBSYS=$(opt_bool enable_input_subsys 0)
POWER=$(opt_bool power 1)
BATTERY_LEVEL=$(opt_int battery_level 100)
GLES=$(opt_bool gles 0)
CHARACTERISTICS=$(opt_str characteristics tablet)
PRODUCT_MODEL=$(opt_str product_model "Pixel 7")
PRODUCT_MANUFACTURER=$(opt_str product_manufacturer Google)
PRODUCT_BRAND=$(opt_str product_brand Google)
SERIALNO=$(opt_str serialno redroid001)
SIM_IMEI=$(opt_str sim_imei 358240051111110)
ACCEL_X=$(opt_float accel_x 0)
ACCEL_Y=$(opt_float accel_y 0)
ACCEL_Z=$(opt_float accel_z 9.81)
GYRO_X=$(opt_float gyro_x 0)
GYRO_Y=$(opt_float gyro_y 0)
GYRO_Z=$(opt_float gyro_z 0)

set -- \
    androidboot.hardware=redroid \
    "androidboot.redroid_gpu_mode=$GPU_MODE" \
    "androidboot.redroid_width=$WIDTH" \
    "androidboot.redroid_height=$HEIGHT" \
    "androidboot.redroid_fps=$FPS" \
    "androidboot.redroid_dpi=$DPI" \
    "androidboot.redroid_create_secure_display=$CREATE_SECURE_DISPLAY" \
    "androidboot.redroid_enable_input_subsys=$ENABLE_INPUT_SUBSYS" \
    "ro.adb.secure=$ADB_SECURE" \
    "ro.build.characteristics=$CHARACTERISTICS" \
    "androidboot.redroid_power=$POWER" \
    "androidboot.redroid_battery_level=$BATTERY_LEVEL" \
    "androidboot.redroid_gles=$GLES" \
    "ro.product.model=$PRODUCT_MODEL" \
    "ro.product.manufacturer=$PRODUCT_MANUFACTURER" \
    "ro.product.brand=$PRODUCT_BRAND" \
    "ro.serialno=$SERIALNO" \
    "androidboot.redroid.accel_x=$ACCEL_X" \
    "androidboot.redroid.accel_y=$ACCEL_Y" \
    "androidboot.redroid.accel_z=$ACCEL_Z" \
    "androidboot.redroid.gyro_x=$GYRO_X" \
    "androidboot.redroid.gyro_y=$GYRO_Y" \
    "androidboot.redroid.gyro_z=$GYRO_Z"

# Tablets have no SIM slot, so apps that authenticate via IMEI should not see one.
# Only pass gsm.sim.imei for non-tablet form factors (e.g. default / tv).
case "$CHARACTERISTICS" in
    tablet) ;;
    *) set -- "$@" "gsm.sim.imei=$SIM_IMEI" ;;
esac

if [ "$MAGISK" = "1" ]; then
    set -- "$@" androidboot.redroid_magisk=1
fi

if [ "$FAKE_WIFI" = "1" ]; then
    set -- "$@" \
        androidboot.redroid_fake_wifi=1 \
        "androidboot.redroid_fake_wifi_ssid=$FAKE_WIFI_SSID" \
        "androidboot.redroid_fake_wifi_bssid=$FAKE_WIFI_BSSID" \
        "androidboot.redroid_fake_wifi_mac=$FAKE_WIFI_MAC" \
        "androidboot.redroid_fake_wifi_speed=$FAKE_WIFI_SPEED"
fi

log "Starting Android (${WIDTH}x${HEIGHT}@${FPS}, dpi=${DPI}, gpu=${GPU_MODE}, magisk=${MAGISK}, fake_wifi=${FAKE_WIFI}, adb_secure=${ADB_SECURE})"
exec /init "$@"
