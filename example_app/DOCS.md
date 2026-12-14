# Example App

![Supports aarch64 Architecture][aarch64-shield]
![Supports amd64 Architecture][amd64-shield]

A minimal, working Home Assistant app. It serves a small web page whose heading
comes from the `message` option, and shows it inside Home Assistant through
ingress.

## Installation

1. In Home Assistant, go to **Settings** → **Apps** → **App store**.
2. Open the three-dot menu (top right) and choose **Repositories**.
3. Add `https://github.com/kylin7226/ha-addon` and close the dialog.
4. Find **Example App** in the store and click **Install**.

The app is built on your device the first time you install it, so the first
install takes a few minutes. Later versions install instantly once a prebuilt
image is published by CI.

## Configuration

```yaml
message: "Hello from my Home Assistant app!"
show_system_info: true
```

| Option | Default | Description |
| --- | --- | --- |
| `message` | `Hello from my Home Assistant app!` | Heading shown on the web page. |
| `show_system_info` | `true` | Show the container architecture and start time. |

Options can be edited in the app's **Configuration** tab, or in YAML:

```yaml
message: "Kitchen dashboard"
show_system_info: false
```

The `message` value is inserted into the page as HTML. Keep it to plain text
unless you intend to render markup.

## Usage

Start the app. Two ways to reach the interface:

- **Ingress**: click **Example App** in the Home Assistant sidebar (or
  **Open web UI** on the app page). This is the recommended way; it works
  remotely without opening a port.
- **Direct**: `http://<home-assistant-host>:8099`, if you enabled the port.

## Ports

| Port | Description |
| --- | --- |
| `8099/tcp` | Web interface. Not required when using ingress. |

## Support

Open an issue at <https://github.com/kylin7226/ha-addon/issues>.

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
[amd64-shield]: https://img.shields.io/badge/amd64-yes-green.svg
