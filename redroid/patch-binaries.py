#!/usr/bin/env python3
"""Patch Android 17 libraries in the upstream redroid-rk3588 image.

The Supervisor add-on capability whitelist cannot grant CAP_BLOCK_SUSPEND or
CAP_WAKE_ALARM, and the HAOS kernel has no CONFIG_FTRACE for the gpuMem BPF
map. These build-time patches remove the resulting fatal checks.
"""

import hashlib
import sys
from pathlib import Path

PATCHES = {
    "libinputflinger.so": {
        "sha256": "3842447137f97247fbe494f9f6857b33c91ee5f6c4590d7dd4f9afdbc16e02e6",
        "patched_sha256": "16f7ad6a2c4c4a1b6aaeddb83713edd467316a6ec4216d39fcfb192a4e3de400",
        "changes": [
            # EventHub::EventHub() aborts when cap_get_flag(CAP_BLOCK_SUSPEND)
            # fails. NOP the b.ne after the check (kernel strips EPOLLWAKEUP
            # silently without the capability anyway).
            (0x2F86C4, bytes.fromhex("c1130054"), bytes.fromhex("1f2003d5")),
        ],
    },
    "libmeminfo.so": {
        "sha256": "336257415f5caea904eadf8bac8ef1e0d0e07ec498ac523163f18de893cd5284",
        "patched_sha256": "08c83465eb2a447f20c1897369533ff7d1b51204b7bca21c314491a1a68343e1",
        "changes": [
            # BpfMapRO constructor aborts when /sys/fs/bpf/map_gpuMem_gpu_mem_total_map
            # cannot be opened; the map is never created without CONFIG_FTRACE.
            # Redirect the tbnz from the abort path to the normal return path.
            (0x198EC, bytes.fromhex("080ef837"), bytes.fromhex("e80cf837")),
        ],
    },
    "libalarm_jni.so": {
        "sha256": "50023c6f185a5fe3c1af875bcbac46ac58ba8f3b654151e10e4ec61e703a0b05",
        "patched_sha256": "5fd6cf0546841aeb77a4106beadf7f51a75867a362afa86ec10f7ebfb3885259",
        "changes": [
            # timerfd_create(CLOCK_REALTIME_ALARM) and CLOCK_BOOTTIME_ALARM fail
            # with EPERM without CAP_WAKE_ALARM, making AlarmManagerService fall
            # back to a handler and crash system_server on null operations. Use
            # CLOCK_REALTIME (0) and CLOCK_BOOTTIME (7) instead.
            (0x48C4, bytes.fromhex("00018052"), bytes.fromhex("e0031f2a")),
            (0x48D0, bytes.fromhex("15018052"), bytes.fromhex("f5031f2a")),
            (0x4904, bytes.fromhex("20018052"), bytes.fromhex("e0008052")),
            (0x490C, bytes.fromhex("35018052"), bytes.fromhex("f5008052")),
        ],
    },
}


def main(argv):
    if len(argv) != 2:
        print(f"usage: {argv[0]} <lib-dir>", file=sys.stderr)
        return 2

    root = Path(argv[1])
    for name, spec in PATCHES.items():
        path = root / name
        data = bytearray(path.read_bytes())
        digest = hashlib.sha256(data).hexdigest()
        if digest != spec["sha256"]:
            raise SystemExit(
                f"{name}: unexpected sha256 {digest} (expected {spec['sha256']}); "
                "update patch-binaries.py for this upstream image"
            )
        for offset, old, new in spec["changes"]:
            if len(old) != len(new):
                raise SystemExit(f"{name}: patch at {offset:#x} changes length")
            actual = bytes(data[offset:offset + len(old)])
            if actual != old:
                raise SystemExit(
                    f"{name}: unexpected bytes at {offset:#x}: {actual.hex()} "
                    f"(expected {old.hex()})"
                )
            data[offset:offset + len(new)] = new
        patched_digest = hashlib.sha256(data).hexdigest()
        if patched_digest != spec["patched_sha256"]:
            raise SystemExit(
                f"{name}: patched sha256 {patched_digest} != expected "
                f"{spec['patched_sha256']}"
            )
        path.write_bytes(data)
        print(f"patched {name} ({len(spec['changes'])} change(s), sha256 {patched_digest})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
