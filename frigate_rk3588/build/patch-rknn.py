#!/usr/bin/env python3
"""让 rknn 检测器在 /proc/device-tree 不可用时回落到 /device-tree。

背景：rknn 的 get_soc() 把 SoC 探测路径硬编码成 /proc/device-tree/compatible。
Docker 默认屏蔽 /sys/firmware，而 /proc/device-tree 是指向
/sys/firmware/devicetree/base 的符号链接，于是在容器里成了断链，open() 抛
FileNotFoundError，rknn 就报 "Make sure to run docker in privileged mode."。

Home Assistant 的 app 拿不到 systempaths=unconfined，无法解除这个屏蔽，
所以改走另一条路：config.yaml 里的 devicetree: true 会把宿主机的
/sys/firmware/devicetree/base 只读挂载到 /device-tree，本补丁让 get_soc()
在原路径不可用时改读 /device-tree/compatible。

补丁是精确匹配的：上游一旦改动这段代码，构建会直接失败，而不是静默失效。
"""

from pathlib import Path

TARGET = Path("/opt/frigate/frigate/detectors/plugins/rknn.py")

OLD = '            with open("/proc/device-tree/compatible") as file:\n'
NEW = (
    '            path = "/proc/device-tree/compatible"\n'
    '            if not os.path.exists(path):\n'
    '                path = "/device-tree/compatible"\n'
    '            with open(path) as file:\n'
)


def main() -> None:
    source = TARGET.read_text()

    if OLD not in source:
        raise SystemExit(
            f"{TARGET} no longer matches the expected layout; "
            "re-check the device-tree patch before building."
        )

    TARGET.write_text(source.replace(OLD, NEW, 1))
    print(f"patched {TARGET}")


if __name__ == "__main__":
    main()
