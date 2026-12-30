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
FROM base
COPY --from=base /system/bin/bootstrap/linker64 /apex/com.android.runtime/bin/linker64
COPY --from=base /system/lib64/bootstrap/libc.so /apex/com.android.runtime/lib64/bionic/libc.so
COPY --from=base /system/lib64/bootstrap/libm.so /apex/com.android.runtime/lib64/bionic/libm.so
COPY --from=base /system/lib64/bootstrap/libdl.so /apex/com.android.runtime/lib64/bionic/libdl.so
COPY --from=base /system/lib64/bootstrap/libdl_android.so /apex/com.android.runtime/lib64/bionic/libdl_android.so

# Android's second-stage init writes to /proc/sysrq-trigger on shutdown
# watchdog timeout and failed unmounts (remote-android/redroid-doc#946).
# In a privileged container that is the host's sysrq trigger, so a failed
# Android shutdown can crash or reboot the host. Point init at a non-existent
# path of the same length so those writes fail harmlessly instead.
FROM docker.io/library/debian:12 AS initpatch
COPY --from=base /system/bin/init /tmp/init
RUN sed -i 's|/proc/sysrq-trigger|/proc/sysrq-blocked|g' /tmp/init

FROM base
COPY --from=initpatch /tmp/init /system/bin/init
COPY run.sh /redroid-run.sh
ENTRYPOINT ["/system/bin/sh", "/redroid-run.sh"]

LABEL \
    org.opencontainers.image.title="Home Assistant App: Redroid Android (RK3588)" \
    org.opencontainers.image.description="Android (redroid-rk3588) on Rock 5B / RK3588 with Mali GPU and ADB." \
    org.opencontainers.image.source="https://github.com/kylin7226/ha-addon" \
    org.opencontainers.image.licenses="MIT"
