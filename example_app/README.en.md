[简体中文](README.md) | English

# Home Assistant App: Example App

A minimal but complete starting point for building your own Home Assistant app
(formerly called add-on).

It demonstrates the pieces almost every app needs:

- a container image built from the official Home Assistant base image
- an s6-overlay service that reads user options with bashio
- a web UI on port 8099, embedded in the sidebar through ingress
- options with validation and translated labels (Chinese and English)
- a GitHub Actions workflow that builds and publishes a multi-arch image

Use it as a template: rename the folder, change `slug`, `name` and `version` in
`config.yaml`, then replace the nginx demo with your own program.

See [DOCS.md](DOCS.md) for installation and configuration details.
