ARG REDROID_TAG=lineage-24
FROM cnflysky/redroid-rk3588:${REDROID_TAG} AS base

# 基础镜像里的 /system/bin/sh 与 toybox 依赖 /apex/com.android.runtime：解释器
# /system/bin/linker64 及 /system/lib64 下的 libc/libm/libdl 都是指向该目录的符号链接，
# 而真实 apex 要等 /init 启动后才挂载，直接 exec 会报
# "exec /system/bin/sh: no such file or directory"。这里把镜像自带的 bootstrap
# linker 与库预填到 /apex/com.android.runtime，init 挂载真实 apex 后会覆盖它们。
# 不使用 RUN：构建时镜像内的 /bin/sh 同样不可用，只能用多阶段 COPY。
# The image's /system/bin/sh and toybox depend on /apex/com.android.runtime: the
# interpreter /system/bin/linker64 and libc/libm/libdl in /system/lib64 are symlinks
# into it, and the real apex is only mounted after /init starts, so exec'ing them
# first fails with "exec /system/bin/sh: no such file or directory". Pre-fill
# /apex/com.android.runtime with the bootstrap linker and libs shipped in the image;
# /init mounts the real apex over them. No RUN is used because the image's /bin/sh is
# equally unusable at build time, so multi-stage COPY is required.

# Android's second-stage init writes to /proc/sysrq-trigger on shutdown watchdog
# timeout and failed unmounts (remote-android/redroid-doc#946). In a privileged
# container that is the host's sysrq trigger, so a failed Android shutdown can
# crash or reboot the host. Point init at a non-existent path of the same length
# so those writes fail harmlessly instead.
# /init 启动前 /linkerconfig 为空，run.sh 中每个动态链接的 shell/toybox 进程都会打印
# "failed to find generated linker configuration"；这里预置最小配置占位，init 启动后
# 会挂载 tmpfs 并生成真实配置覆盖它。
# Before /init starts, /linkerconfig is empty, so every dynamically linked shell/toybox
# process in run.sh warns about the missing generated linker configuration. Ship a
# minimal placeholder; init mounts tmpfs there and replaces it with the generated config.
FROM docker.io/library/debian:12 AS initpatch
COPY --from=base /system/bin/init /tmp/init
RUN sed -i 's|/proc/sysrq-trigger|/proc/sysrq-blocked|g' /tmp/init \
    && printf '#\n' > /tmp/ld.config.txt

# Supervisor 的加载项能力白名单无法授予 BLOCK_SUSPEND、WAKE_ALARM，且 HAOS 内核没有
# FTRACE 导致 gpuMem BPF map 不存在。这里在构建期修补 Android 17 的三个库，去掉对应的
# 致命检查；每个文件都校验原始与修补后的 sha256，上游镜像变化时构建会直接失败。
# The Supervisor capability whitelist cannot grant BLOCK_SUSPEND or WAKE_ALARM, and
# the HAOS kernel lacks CONFIG_FTRACE so the gpuMem BPF map never exists. Patch three
# Android 17 libraries at build time to drop those fatal checks; source and patched
# sha256 are verified so a changed upstream image fails the build loudly.
FROM docker.io/library/python:3.12-slim AS binpatch
COPY --from=base /system/lib64/libinputflinger.so /libs/libinputflinger.so
COPY --from=base /system/lib64/libmeminfo.so /libs/libmeminfo.so
COPY --from=base /system/lib64/libalarm_jni.so /libs/libalarm_jni.so
COPY patch-binaries.py /patch-binaries.py
RUN python3 /patch-binaries.py /libs

# 中文输入法：同文输入法 Trime 3.3.14（arm64）在构建期下载并校验 sha256。
# 首次启动由 redroid-firstboot.sh 安装、启用并设为默认输入法；预置为应用内部存储，
# 避免 3.3 默认的外部同步存储需要用户手动选择目录授权。
# Chinese IME: Trime 3.3.14 (arm64) is downloaded and sha256-verified at build time.
# On first boot redroid-firstboot.sh installs, enables and selects it; its storage
# mode is preset to app-specific storage so it works without a manual SAF grant.
FROM docker.io/library/debian:12 AS trime
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL --retry 3 -o /trime.apk \
        "https://github.com/osfans/trime/releases/download/v3.3.14/com.osfans.trime-v3.3.14-0-g09f3b729-arm64-v8a-release.apk" \
    && echo "8668e503f8b1677ff05e657c06ebb55199b9754ea96d0a1bcf09cfca8794b4c1  /trime.apk" | sha256sum -c -

FROM base
COPY --from=base /system/bin/bootstrap/linker64 /apex/com.android.runtime/bin/linker64
COPY --from=base /system/lib64/bootstrap/libc.so /apex/com.android.runtime/lib64/bionic/libc.so
COPY --from=base /system/lib64/bootstrap/libm.so /apex/com.android.runtime/lib64/bionic/libm.so
COPY --from=base /system/lib64/bootstrap/libdl.so /apex/com.android.runtime/lib64/bionic/libdl.so
COPY --from=base /system/lib64/bootstrap/libdl_android.so /apex/com.android.runtime/lib64/bionic/libdl_android.so
COPY --from=initpatch /tmp/init /system/bin/init
COPY --from=initpatch /tmp/ld.config.txt /linkerconfig/ld.config.txt
COPY --from=binpatch /libs/libinputflinger.so /system/lib64/libinputflinger.so
COPY --from=binpatch /libs/libmeminfo.so /system/lib64/libmeminfo.so
COPY --from=binpatch /libs/libalarm_jni.so /system/lib64/libalarm_jni.so
COPY --from=trime /trime.apk /vendor/etc/redroid-trime.apk
COPY run.sh /redroid-run.sh
ENTRYPOINT ["/system/bin/sh", "/redroid-run.sh"]

LABEL \
    org.opencontainers.image.title="Home Assistant App: Redroid Android (RK3588)" \
    org.opencontainers.image.description="Android (redroid-rk3588) on Rock 5B / RK3588 with Mali GPU and ADB." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
