简体中文 | [English](README.en.md)

# Kylin 的 Home Assistant 应用仓库

这里收集我为 [Home Assistant OS](https://www.home-assistant.io/hassio/) 写的应用（旧称 add-on）。

> 需要 Home Assistant **2026.12** 或更高版本。

## 把这个仓库加到 Home Assistant

1. 打开 **设置** → **应用** → **应用商店**。
2. 点击右上角三个点，选择 **仓库**。
3. 粘贴 `https://github.com/kylin7226/ha-addon` 并添加。
4. 回到商店安装需要的应用。

## 应用列表

| 应用 | 说明 | 架构 |
| --- | --- | --- |
| [示例应用](example_app/) | 带 Web UI、选项、ingress 与自动构建的模板应用。 | `amd64`、`aarch64` |
| [Frigate (RK3588)](frigate_rk3588/) | 面向 RK3588 的 Frigate，用 RKNPU 做检测、RKMPP 做硬解。 | `aarch64` |
| [go2rtc (RK3588)](go2rtc_rockchip/) | 面向 RK3588 的 go2rtc，开启 RKMPP 硬件转码。 | `aarch64` |
| [Redroid Android (RK3588)](redroid/) | 在 Rock 5B 上运行 Android（redroid-rk3588，LineageOS 24）。 | `aarch64` |

> Frigate (RK3588) 和 go2rtc (RK3588) 需要 `full_access`，安装后必须在应用页面**关闭保护模式**才能启动。

## 仓库结构

```text
.
├── repository.yaml            # 告诉 Supervisor 这是一个应用仓库
├── AGENT.md                   # 开发约定（中文，英文版见 AGENT.en.md）
├── example_app/               # 一个应用一个目录，目录名即 slug
│   ├── config.yaml            # 必需：元数据、选项、网络、权限
│   ├── Dockerfile             # 本地构建时必需
│   ├── rootfs/                # 通过 COPY rootfs / 打进镜像
│   ├── translations/          # 选项标签的中英文翻译
│   ├── README.md              # 商店里的简介
│   ├── DOCS.md                # 应用页面的「文档」标签
│   ├── CHANGELOG.md           # 有更新时展示
│   ├── icon.png               # 128x128 方形图标
│   └── logo.png               # 250x100 宽版 Logo
└── .github/workflows/         # 构建并发布多架构镜像
```

## 开发

先读 [AGENT.md](AGENT.md)：里面写了文件契约、`config.yaml` 的硬性规则、版本发布流程和常见故障对照表。

快速新建一个应用：

```bash
cp -r example_app my_new_app
# 然后改 my_new_app/config.yaml 里的 name、slug、version、description
```

## 许可

[MIT](LICENSE)
