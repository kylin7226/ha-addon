# Kylin's Home Assistant Apps

A repository of Home Assistant apps (add-ons) for [Home Assistant OS](https://www.home-assistant.io/hassio/).

## Add this repository to Home Assistant

1. Go to **Settings** → **Apps** → **App store**.
2. Open the three-dot menu and choose **Repositories**.
3. Paste `https://github.com/kylin7226/ha-addon` and add it.
4. Install any app from the store.

## Apps

| App | Description | Architectures |
| --- | --- | --- |
| [Example App](example_app/) | Template app with a web UI, options, ingress and a build pipeline. | `amd64`, `aarch64` |

## Repository layout

```text
.
├── repository.yaml            # tells the Supervisor this is an app repository
├── AGENT.md                   # conventions for humans and AI agents working here
├── example_app/               # one folder per app, folder name = slug
│   ├── config.yaml            # required: app metadata, options, network, permissions
│   ├── Dockerfile             # required when the app is built locally
│   ├── rootfs/                # copied into the image with `COPY rootfs /`
│   ├── translations/          # translated option labels
│   ├── README.md              # short intro shown in the store
│   ├── DOCS.md                # the Documentation tab
│   ├── CHANGELOG.md           # shown when an update is available
│   ├── icon.png               # 128x128 square icon
│   └── logo.png               # wide logo for the app page
└── .github/workflows/         # builds and publishes multi-arch images
```

## Development

Read [AGENT.md](AGENT.md) first: it documents the file contract, the option
schema rules, versioning, and how to test an app before publishing.

Quick start for a new app:

```bash
cp -r example_app my_new_app
# then edit my_new_app/config.yaml: name, slug, version, description
```

## License

[MIT](LICENSE)
