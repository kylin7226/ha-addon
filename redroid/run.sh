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

hash_hex() {
    printf '%s' "$1" | sha256sum | cut -d' ' -f1
}

luhn_check_digit() {
    printf '%s' "$1" | awk '{
        n = length($0); sum = 0;
        for (i = n; i >= 1; i--) {
            d = substr($0, i, 1) + 0;
            if ((n - i) % 2 == 0) {
                d *= 2;
                if (d > 9) d -= 9;
            }
            sum += d;
        }
        printf "%d\n", (10 - (sum % 10)) % 10;
    }'
}

derive_mac() {
    oui=$1
    suffix=$(hash_hex "$2" | cut -c1-6)
    printf '%s%s' "$oui" "$suffix" | sed 's/../&:/g; s/:$//'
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

    # Magisk 的 post-fs-data 用 init exec 运行：init 会把它当成临时 oneshot service，
    # 命令退出后连同整个 service cgroup 一起杀掉；容器 cgroup 根又拒绝 daemon 迁出
    # （EBUSY），magiskd 因此存活不下来，bootloop 计数累积后进入 Safe mode。
    # 改为常驻 service，让 daemon 与 post-fs-data 都留在存活的 cgroup 里。
    if [ -f /vendor/etc/init/init.magisk.rc ] \
        && ! grep -q '^service magiskd ' /vendor/etc/init/init.magisk.rc; then
        rewrite_rc /vendor/etc/init/init.magisk.rc \
            -e 's|^    exec - 0 0 -- /debug_ramdisk/magisk --post-fs-data$|    start magiskd|'
        printf '%s\n' '' \
            'service magiskd /system/bin/sh -c "/debug_ramdisk/magisk --daemon; /debug_ramdisk/magisk --post-fs-data; while true; do sleep 3600; done"' \
            '    user root' \
            '    group root' \
            '    disabled' >> /vendor/etc/init/init.magisk.rc
    fi
}

write_redroid_init_files() {
    # 不能用 heredoc：run.sh 在 Android init 之前运行，此时 mksh 写 heredoc
    # 临时文件所需的 /tmp 尚不存在，cat 会得到空输入并生成 0 字节文件。
    printf '%s\n' \
        '#!/system/bin/sh' \
        'if [ -z "$(/system/bin/getprop persist.sys.locale)" ]; then' \
        '    /system/bin/setprop persist.sys.locale zh-Hans-CN' \
        'fi' \
        'if [ -z "$(/system/bin/getprop persist.sys.timezone)" ]; then' \
        '    /system/bin/setprop persist.sys.timezone Asia/Shanghai' \
        'fi' \
        'if [ -f /vendor/etc/redroid-imei ]; then' \
        '    /system/bin/setprop gsm.sim.imei "$(cat /vendor/etc/redroid-imei)"' \
        'fi' > /vendor/etc/redroid-defaults.sh
    chmod 0755 /vendor/etc/redroid-defaults.sh
    rm -f /vendor/etc/redroid-imei
    if [ -n "$IMEI" ]; then
        printf '%s\n' "$IMEI" > /vendor/etc/redroid-imei
        chmod 0644 /vendor/etc/redroid-imei
    fi

    printf '%s\n' \
        '#!/system/bin/sh' \
        '' \
        'TRIME_PKG=com.osfans.trime' \
        'TRIME_IME=com.osfans.trime/.ime.core.TrimeInputMethodService' \
        'TRIME_APK=/vendor/etc/redroid-trime.apk' \
        'MARKER=/data/.redroid-trime-initialized' \
        '' \
        '[ -f "$MARKER" ] && exit 0' \
        '[ -f "$TRIME_APK" ] || exit 0' \
        '' \
        'if ! /system/bin/pm path "$TRIME_PKG" >/dev/null 2>&1; then' \
        '    /system/bin/pm install -r "$TRIME_APK" >/dev/null 2>&1 || exit 0' \
        'fi' \
        '/system/bin/pm path "$TRIME_PKG" >/dev/null 2>&1 || exit 0' \
        '' \
        '# Trime 3.3 默认使用外部同步存储，需要用户手动选择目录授权，否则 Rime 拒绝启动。' \
        '# 首次安装后预置为应用内部存储，开箱即可使用内置的 pinyin_simp 简体拼音方案。' \
        'uid=$(/system/bin/pm list packages -U "$TRIME_PKG" 2>/dev/null \' \
        "    | sed -n 's/.*uid:\\([0-9][0-9]*\\).*/\\1/p' | head -n 1)" \
        'if [ -n "$uid" ]; then' \
        '    prefs_dir=/data/data/$TRIME_PKG/shared_prefs' \
        '    prefs=$prefs_dir/${TRIME_PKG}_preferences.xml' \
        '    mkdir -p "$prefs_dir"' \
        "    if [ ! -f \"\$prefs\" ] || ! grep -q 'profile_data_storage_mode' \"\$prefs\"; then" \
        "        cat > \"\$prefs\" <<'XML'" \
        "<?xml version='1.0' encoding='utf-8' standalone='yes' ?>" \
        '<map>' \
        '    <string name="profile_data_storage_mode">APP_STORAGE</string>' \
        '</map>' \
        'XML' \
        '    fi' \
        '    chown "$uid:$uid" "$prefs_dir" "$prefs" 2>/dev/null' \
        '    chmod 0771 "$prefs_dir" 2>/dev/null' \
        '    chmod 0660 "$prefs" 2>/dev/null' \
        'fi' \
        '' \
        '/system/bin/ime enable "$TRIME_IME" >/dev/null 2>&1 || exit 0' \
        'current=$(/system/bin/settings get secure default_input_method 2>/dev/null)' \
        'case "$current" in' \
        "    ''|null|com.android.inputmethod.latin/*|com.osfans.trime/*)" \
        '        /system/bin/ime set "$TRIME_IME" >/dev/null 2>&1' \
        '        ;;' \
        'esac' \
        'touch "$MARKER"' > /vendor/etc/redroid-firstboot.sh
    chmod 0755 /vendor/etc/redroid-firstboot.sh

    printf '%s\n' \
        'on post-fs-data' \
        '    exec - 0 0 -- /system/bin/sh /vendor/etc/redroid-defaults.sh' \
        '' \
        'on property:sys.boot_completed=1' \
        '    exec - 0 0 -- /system/bin/sh /vendor/etc/redroid-firstboot.sh' \
        > /vendor/etc/init/redroid-defaults.rc
    chmod 0644 /vendor/etc/init/redroid-defaults.rc
}

patch_init_rc

WIDTH=$(opt_int width 1080)
HEIGHT=$(opt_int height 1920)
FPS=$(opt_int fps 60)
DPI=$(opt_int dpi 320)
MAGISK=$(opt_bool magisk 0)
FAKE_WIFI=$(opt_bool fake_wifi 0)
FAKE_WIFI_SSID=$(opt_str fake_wifi_ssid FakeWiFi)
FAKE_WIFI_SPEED=$(opt_int fake_wifi_speed 866)
ADB_SECURE=$(opt_bool adb_secure 1)
CREATE_SECURE_DISPLAY=$(opt_bool create_secure_display 1)
ENABLE_INPUT_SUBSYS=$(opt_bool enable_input_subsys 0)
POWER=$(opt_bool power 1)
BATTERY_LEVEL=$(opt_int battery_level 100)
GLES=$(opt_bool gles 0)
DEVICE_TYPE=$(opt_str device_type tablet)
ACCEL_X=$(opt_float accel_x 0)
ACCEL_Y=$(opt_float accel_y 0)
ACCEL_Z=$(opt_float accel_z 9.81)
GYRO_X=$(opt_float gyro_x 0)
GYRO_Y=$(opt_float gyro_y 0)
GYRO_Z=$(opt_float gyro_z 0)

case "$DEVICE_TYPE" in
    phone)
        PROFILE_MODEL="Pixel 7"
        PROFILE_MANUFACTURER="Google"
        PROFILE_BRAND="google"
        PROFILE_DEVICE="panther"
        PROFILE_NAME="panther"
        PROFILE_BOARD="panther"
        PROFILE_CHARACTERISTICS="default"
        PROFILE_OUI="3c286d"
        PROFILE_TAC="35824005"
        PROFILE_SERIAL_PREFIX="2A"
        ;;
    tablet)
        PROFILE_MODEL="Pixel Tablet"
        PROFILE_MANUFACTURER="Google"
        PROFILE_BRAND="google"
        PROFILE_DEVICE="tangorpro"
        PROFILE_NAME="tangorpro"
        PROFILE_BOARD="tangorpro"
        PROFILE_CHARACTERISTICS="tablet"
        PROFILE_OUI="3c286d"
        PROFILE_TAC=""
        PROFILE_SERIAL_PREFIX="3A"
        ;;
    *)
        log "WARN: unknown device_type '$DEVICE_TYPE', using tablet"
        DEVICE_TYPE=tablet
        PROFILE_MODEL="Pixel Tablet"
        PROFILE_MANUFACTURER="Google"
        PROFILE_BRAND="google"
        PROFILE_DEVICE="tangorpro"
        PROFILE_NAME="tangorpro"
        PROFILE_BOARD="tangorpro"
        PROFILE_CHARACTERISTICS="tablet"
        PROFILE_OUI="3c286d"
        PROFILE_TAC=""
        PROFILE_SERIAL_PREFIX="3A"
        ;;
esac

# Stable per-installation seed. Deleting this file regenerates the identity.
IDENTITY_SEED_FILE=/data/.redroid-identity-seed
IDENTITY_SEED=""
if [ -f "$IDENTITY_SEED_FILE" ]; then
    IDENTITY_SEED=$(tr -d ' \n' < "$IDENTITY_SEED_FILE")
fi
case "$IDENTITY_SEED" in
    ''|*[!0-9a-f]*) IDENTITY_SEED="" ;;
esac
if [ -z "$IDENTITY_SEED" ]; then
    IDENTITY_SEED=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
    (umask 077; printf '%s\n' "$IDENTITY_SEED" > "$IDENTITY_SEED_FILE") \
        || log "WARN: cannot persist identity seed to $IDENTITY_SEED_FILE"
fi

IDENTITY_BASE="$DEVICE_TYPE|$PROFILE_DEVICE|$PROFILE_MODEL|$IDENTITY_SEED"
SERIALNO="${PROFILE_SERIAL_PREFIX}$(hash_hex "serial|$IDENTITY_BASE" | cut -c1-12 | tr 'a-f' 'A-F')"
WIFI_MAC=$(derive_mac "$PROFILE_OUI" "wifi|$IDENTITY_BASE")
WIFI_BSSID=$(derive_mac "$PROFILE_OUI" "bssid|$IDENTITY_BASE")
IMEI=""
if [ -n "$PROFILE_TAC" ]; then
    imei_mid=$((0x$(hash_hex "imei|$IDENTITY_BASE" | cut -c1-6) % 1000000))
    imei_base=$(printf '%s%06d' "$PROFILE_TAC" "$imei_mid")
    IMEI="${imei_base}$(luhn_check_digit "$imei_base")"
fi
if [ -n "$IMEI" ]; then
    IMEI_STATE=generated
else
    IMEI_STATE=none
fi

patch_build_prop() {
    f=$1
    [ -f "$f" ] || return 0
    rewrite_rc "$f" \
        -e "s|^\(ro\.product\.brand\)=.*$|\1=$PROFILE_BRAND|" \
        -e "s|^\(ro\.product\.[A-Za-z0-9_]*\.brand\)=.*$|\1=$PROFILE_BRAND|" \
        -e "s|^\(ro\.product\.manufacturer\)=.*$|\1=$PROFILE_MANUFACTURER|" \
        -e "s|^\(ro\.product\.[A-Za-z0-9_]*\.manufacturer\)=.*$|\1=$PROFILE_MANUFACTURER|" \
        -e "s|^\(ro\.product\.model\)=.*$|\1=$PROFILE_MODEL|" \
        -e "s|^\(ro\.product\.[A-Za-z0-9_]*\.model\)=.*$|\1=$PROFILE_MODEL|" \
        -e "s|^\(ro\.product\.device\)=.*$|\1=$PROFILE_DEVICE|" \
        -e "s|^\(ro\.product\.[A-Za-z0-9_]*\.device\)=.*$|\1=$PROFILE_DEVICE|" \
        -e "s|^\(ro\.product\.name\)=.*$|\1=$PROFILE_NAME|" \
        -e "s|^\(ro\.product\.[A-Za-z0-9_]*\.name\)=.*$|\1=$PROFILE_NAME|" \
        -e "s|^\(ro\.product\.board\)=.*$|\1=$PROFILE_BOARD|" \
        -e "s|^\(ro\.product\.[A-Za-z0-9_]*\.board\)=.*$|\1=$PROFILE_BOARD|" \
        -e "s|^\(ro\.lineage\.device\)=.*$|\1=$PROFILE_DEVICE|" \
        -e "s|redroid/redroid_arm64/redroid_arm64|$PROFILE_BRAND/$PROFILE_NAME/$PROFILE_DEVICE|g" \
        -e "s|redroid17_arm64|$PROFILE_MODEL|g" \
        -e "s|redroid_arm64|$PROFILE_DEVICE|g" \
        -e 's|^\(ro\.product\.locale\)=.*$|\1=zh-CN|'
}

for prop in \
    /system/build.prop \
    /system/product/etc/build.prop \
    /system/system_ext/etc/build.prop \
    /vendor/build.prop \
    /vendor/odm/etc/build.prop \
    /vendor/odm_dlkm/etc/build.prop \
    /vendor/vendor_dlkm/etc/build.prop; do
    patch_build_prop "$prop"
done

if [ -f /system/build.prop ] && ! grep -q '^ro\.product\.model=' /system/build.prop; then
    printf '%s\n' \
        "ro.product.brand=$PROFILE_BRAND" \
        "ro.product.manufacturer=$PROFILE_MANUFACTURER" \
        "ro.product.model=$PROFILE_MODEL" \
        "ro.product.device=$PROFILE_DEVICE" \
        "ro.product.name=$PROFILE_NAME" \
        "ro.product.board=$PROFILE_BOARD" \
        "ro.serialno=$SERIALNO" \
        "ro.boot.serialno=$SERIALNO" >> /system/build.prop
fi

for prop in /system/build.prop /system/product/etc/build.prop; do
    [ -f "$prop" ] || continue
    if ! grep -q '^ro\.product\.locale=' "$prop"; then
        printf 'ro.product.locale=zh-CN\n' >> "$prop"
    fi
done

# 平板档案没有蜂窝数据能力。Android 15+ 要求 2024Q2 及之后的设备通过系统特性
# 声明 telephony 子能力；该镜像没有 FEATURE_TELEPHONY_DATA 且 ro.vendor.api_level
# 缺省回退到 first_api_level=34，会走旧版 config_mobile_data_capable=true 分支，
# 导致 Settings 仍显示 IMEI/电话/SIM 行。仅对 tablet 抬高 vendor API level 到 202404，
# 让系统判定为 Wi-Fi-only 并隐藏这些行；phone 档案保持原值。
for prop in \
    /system/build.prop \
    /system/product/etc/build.prop \
    /system/system_ext/etc/build.prop \
    /vendor/build.prop \
    /vendor/odm/etc/build.prop \
    /vendor/odm_dlkm/etc/build.prop \
    /vendor/vendor_dlkm/etc/build.prop; do
    [ -f "$prop" ] || continue
    if [ "$DEVICE_TYPE" = "tablet" ]; then
        if grep -q '^ro\.vendor\.api_level=' "$prop"; then
            rewrite_rc "$prop" -e 's|^ro\.vendor\.api_level=.*$|ro.vendor.api_level=202404|'
        fi
    else
        rewrite_rc "$prop" -e '/^ro\.vendor\.api_level=202404$/d'
    fi
done
if [ "$DEVICE_TYPE" = "tablet" ] && [ -f /system/build.prop ] \
    && ! grep -q '^ro\.vendor\.api_level=' /system/build.prop; then
    printf 'ro.vendor.api_level=202404\n' >> /system/build.prop
fi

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
    "ro.build.characteristics=$PROFILE_CHARACTERISTICS" \
    "androidboot.redroid_power=$POWER" \
    "androidboot.redroid_battery_level=$BATTERY_LEVEL" \
    "androidboot.redroid_gles=$GLES" \
    "ro.product.brand=$PROFILE_BRAND" \
    "ro.product.manufacturer=$PROFILE_MANUFACTURER" \
    "ro.product.device=$PROFILE_DEVICE" \
    "ro.product.name=$PROFILE_NAME" \
    "ro.product.board=$PROFILE_BOARD" \
    "ro.serialno=$SERIALNO" \
    "ro.boot.serialno=$SERIALNO" \
    "androidboot.redroid.accel_x=$ACCEL_X" \
    "androidboot.redroid.accel_y=$ACCEL_Y" \
    "androidboot.redroid.accel_z=$ACCEL_Z" \
    "androidboot.redroid.gyro_x=$GYRO_X" \
    "androidboot.redroid.gyro_y=$GYRO_Y" \
    "androidboot.redroid.gyro_z=$GYRO_Z"

if [ "$MAGISK" = "1" ]; then
    set -- "$@" androidboot.redroid_magisk=1
fi

if [ "$FAKE_WIFI" = "1" ]; then
    set -- "$@" \
        androidboot.redroid_fake_wifi=1 \
        "androidboot.redroid_fake_wifi_ssid=$FAKE_WIFI_SSID" \
        "androidboot.redroid_fake_wifi_bssid=$WIFI_BSSID" \
        "androidboot.redroid_fake_wifi_mac=$WIFI_MAC" \
        "androidboot.redroid_fake_wifi_speed=$FAKE_WIFI_SPEED"
fi

write_redroid_init_files

log "Starting Android (${WIDTH}x${HEIGHT}@${FPS}, dpi=${DPI}, gpu=${GPU_MODE}, magisk=${MAGISK}, fake_wifi=${FAKE_WIFI}, adb_secure=${ADB_SECURE}, device=${DEVICE_TYPE}/${PROFILE_MODEL}, serial=${SERIALNO}, imei=${IMEI_STATE})"
exec /init "$@"
