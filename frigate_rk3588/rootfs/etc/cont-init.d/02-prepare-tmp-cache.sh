#!/bin/sh
# ==============================================================================
# 提前建好 /tmp/cache。
#
# /tmp 是 tmpfs，每次启动都是空的。Frigate 的 run.user 在创建 /tmp/cache 之前
# 就去写 /tmp/cache/homekit_config.json，于是日志里出现两条无害但吵闹的报错：
#   ./run.user: line 63: /tmp/cache/homekit_config.json: No such file or directory
#   [WARNING] Failed to convert HomeKit config to JSON, skipping cleanup
#
# Frigate 稍后自己会 mkdir -p /tmp/cache，这里只是提前建好，不影响它。
# ==============================================================================

mkdir -p /tmp/cache
