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

| App | Description | Architectures |
| --- | --- | --- |
| [Example App](example_app/) | Template app with a web UI, options, ingress and a build pipeline. | `amd64`, `aarch64` |
| [Frigate (RK3588)](frigate_rk3588/) | Frigate for RK3588 with RKNPU detection and RKMPP hardware decode. | `aarch64` |
| [go2rtc (RK3588)](go2rtc_rockchip/) | go2rtc for RK3588 with RKMPP hardware transcoding. | `aarch64` |

> Frigate (RK3588) and go2rtc (RK3588) need `full_access`; you must turn off
> **Protection mode** on the app page after installing, or they will not start.

## Repository layout

```text
.
├── repository.yaml            # tells the Supervisor this is an app repository
├── AGENT.md                   # conventions (Chinese; English in AGENT.en.md)
├── example_app/               # one folder per app, folder name = slug
│   ├── config.yaml            # required: metadata, options, network, permissions
│   ├── Dockerfile             # required when the app is built locally
│   ├── rootfs/                # copied into the image with `COPY rootfs /`
│   ├── translations/          # translated option labels (zh-Hans, en)
│   ├── README.md              # short intro shown in the store
│   ├── DOCS.md                # the Documentation tab
│   ├── CHANGELOG.md           # shown when an update is available
│   ├── icon.png               # 128x128 square icon
│   └── logo.png               # 250x100 wide logo
└── .github/workflows/         # builds and publishes multi-arch images
```

## Development

Read [AGENT.md](AGENT.md) first: it documents the file contract, the hard rules
for `config.yaml`, the release flow and a troubleshooting table.

Create a new app:

```bash
cp -r example_app my_new_app
# then edit my_new_app/config.yaml: name, slug, version, description
```

## License

[MIT](LICENSE)
