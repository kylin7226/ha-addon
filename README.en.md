[简体中文](README.md) | English

# Kylin's Home Assistant Apps

Home Assistant apps (formerly called add-ons) for [Home Assistant OS](https://www.home-assistant.io/hassio/).

> Requires Home Assistant **2026.12** or newer.

## Add this repository to Home Assistant

1. Go to **Settings** → **Apps** → **App store**.
2. Open the three-dot menu and choose **Repositories**.
3. Paste `https://github.com/kylin7226/ha-addon` and add it.
4. Install any app from the store.

## Apps

| App | Description | Version | Upstream | Architectures |
| --- | --- | --- | --- | --- |
| [Frigate (RK3588)](frigate_rk3588/) | Frigate for RK3588 with RKNPU detection and RKMPP hardware decode. | `0.18.4-rk` | [blakeblackshear/frigate](https://github.com/blakeblackshear/frigate) | `aarch64` |
| [go2rtc (RK3588)](go2rtc_rockchip/) | go2rtc for RK3588 with RKMPP hardware transcoding. | `1.11.0-rockchip.1` | [AlexxIT/go2rtc](https://github.com/AlexxIT/go2rtc) | `aarch64` |
| [Redroid Android (RK3588)](redroid/) | Android on Rock 5B (LineageOS 24 / Android 17). | `lineage-24` | [CNflysky/redroid-rk3588](https://github.com/CNflysky/redroid-rk3588) | `aarch64` |

> Frigate (RK3588), go2rtc (RK3588) and Redroid need `full_access`; turn off
> **Protection mode** on the app page after installing, or they will not start.
>
> Versions are auto-synced from upstream daily at 04:00 (Beijing) by
> [upstream-sync](.github/workflows/upstream-sync.yaml).

## Repository layout

```text
.
├── repository.yaml            # tells the Supervisor this is an app repository
├── AGENT.md                   # conventions (Chinese; English in AGENT.en.md)
├── frigate_rk3588/            # one folder per app, folder name = slug
├── go2rtc_rockchip/
├── redroid/
│   ├── config.yaml            # required: metadata, options, network, permissions
│   ├── Dockerfile             # derives the upstream image and adds a run script
│   ├── translations/          # translated option labels (zh-Hans, en)
│   ├── README.md              # short intro shown in the store
│   ├── DOCS.md                # the Documentation tab
│   ├── CHANGELOG.md           # shown when an update is available
│   ├── icon.png               # 128x128 square icon
│   └── logo.png               # 250x100 wide logo
└── .github/workflows/         # builds multi-arch images + daily upstream sync
```

## Development

Read [AGENT.md](AGENT.md) first: it documents the file contract, the hard rules
for `config.yaml`, the release flow and a troubleshooting table.

Create a new app:

```bash
cp -r redroid my_new_app
# then edit my_new_app/config.yaml: name, slug, version, description
```

## License

[MIT](LICENSE)
