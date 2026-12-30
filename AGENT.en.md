[简体中文](AGENT.md) | English

# AGENT.md

Conventions for this repository, for humans and AI agents alike.
The goal: adding or changing an app must never break how the Supervisor loads
it, and must never cause "won't install / won't start / loses data on update".

Official documentation (authoritative; when this file disagrees, the docs win):

- Apps overview: <https://contributors.home-assistant.io/apps/>
- File list: <https://contributors.home-assistant.io/apps/reference/files/>
- Every `config.yaml` key: <https://contributors.home-assistant.io/apps/reference/configuration/>
- Building images: <https://contributors.home-assistant.io/apps/guides/dockerfile/>
- s6-overlay: <https://contributors.home-assistant.io/apps/guides/s6-overlay/>
- ingress: <https://contributors.home-assistant.io/apps/guides/ingress/>
- Publishing: <https://contributors.home-assistant.io/apps/guides/publishing/>

> Terminology: Home Assistant renamed "add-on" to "app". Code, API and folder
> names still use `add-on` / `addon` in many places.

---

## 0. Version baseline

| Item | Current value | Notes |
| --- | --- | --- |
| Home Assistant | `2026.12` | `homeassistant: "2026.12.0"` in `config.yaml` is the minimum Core version; the Supervisor refuses to install below it |
| Base image | `ghcr.io/home-assistant/base:3.24` | Alpine 3.24, matching the current `home-assistant/docker-base` main branch |
| s6-overlay | 3.2.x | Shebang is `#!/command/with-contenv bashio`; `/usr/bin/with-contenv` only remains as a compatibility symlink |
| builder actions | `2026.09.0` | `home-assistant/builder/actions/*` in CI |

When you move the baseline, change all three together and add a `CHANGELOG.md`
entry. Bumping `homeassistant` without bumping the base image is the classic way
to get "build passes, app crashes".

---

## 1. Language rules

This repository is **Chinese-first and bilingual**:

- Long repo-level docs: `README.md` and `AGENT.md` are Chinese; the English
  versions are the same name with `.en.md`. Both carry a language nav line at the top.
- Store-facing files: `<app>/README.md`, `DOCS.md` and `CHANGELOG.md` can
  only be one file each (the Supervisor reads exactly one). Put Chinese first and
  English after, separated by `---`, with `<a id="zh"></a>` / `<a id="en"></a>` anchors.
- Option labels: `translations/zh-Hans.yaml` + `translations/en.yaml`. The
  language code is `zh-Hans` (not `zh-CN`); add `zh-Hant.yaml` for Traditional.
- `name` and `description` in `config.yaml` **cannot be translated** — one string
  only, so write them bilingual on a single line, Chinese first.
- Code comments and log lines: both languages on key lines, logs as `中文 / English`.
- When you change a Chinese doc, update the matching `.en.md`. Divergence is
  worse than having Chinese only.

---

## 2. What this project is

This is a **Home Assistant app repository**, not an integration.

- Users add the repository URL under **Settings → Apps → App store → Repositories**
  and can then install the apps here.
- Each app is a **container image** plus a `config.yaml`; the Supervisor installs,
  starts and backs it up.
- `repository.yaml` must exist at the repository root, otherwise the Supervisor
  does not load the repository at all.
- Store updates depend only on `version` in `config.yaml`, not on git tags.

**Do not** add custom components, HACS integrations or Lovelace cards here — they
ship through different channels.

---

## 3. Directory layout

```text
.
├── repository.yaml              # repository metadata (required, at the root)
├── README.md / README.en.md     # repo landing page: install steps + app list
├── AGENT.md / AGENT.en.md       # this file
├── LICENSE
├── .devcontainer.json           # Supervisor devcontainer
├── .github/workflows/build.yaml # multi-arch image build and publish
└── <app>/                       # one folder per app
    ├── config.yaml              # required: metadata / options / network / permissions
    ├── Dockerfile               # required for local builds; optional with `image:`
    ├── rootfs/                  # convention, copied via `COPY rootfs /`
    │   ├── etc/services.d/<slug>/{run,finish}
    │   └── etc/nginx/http.d/default.conf
    ├── translations/{zh-Hans,en}.yaml
    ├── README.md / README.en.md # short intro in the store
    ├── DOCS.md                  # the Documentation tab (both languages in one file)
    ├── CHANGELOG.md             # shown when an update is available
    ├── icon.png                 # 128x128 square
    └── logo.png                 # 250x100 wide
```

Rules:

- Folder name == `slug`, unique across the repository, only lowercase letters,
  digits, `-`, `_` and `.`.
- `rootfs/` is a convention, not a Supervisor concept: only `COPY rootfs /` makes
  it matter. The upside is that files inside `rootfs` are never mistaken for an
  app's `config.yaml`.
- **With `image:` set, `rootfs/` does nothing at all.** The Supervisor never
  copies an app folder into the container at runtime (there is no rootfs handling
  in its source). To add files to an upstream image you must write a derived
  Dockerfile with `FROM <upstream>` and drop `image:`, so the device builds it.
  `frigate_rk3588` is exactly this case.
- **Never** put `config.yaml` inside `rootfs/`, and never keep a second app config.

---

## 4. Hard rules for `config.yaml`

The Supervisor validates against a fixed schema and **silently ignores unknown
keys** — no error, no warning. A typo is the same as an absent key.

Required:

```yaml
name: 我的应用 My App       # store name, bilingual on one line
version: "1.1.0"            # must be quoted, or 1.10 becomes the float 1.1
slug: my_app                # unique id; changing it later means a different app
description: ...            # one-line store description, bilingual
arch: [aarch64, amd64]      # must match ARCHITECTURES in CI
```

The parts that actually bite:

| Key | Rule |
| --- | --- |
| `version` | String, quoted; also the image tag, so it must be a valid tag |
| `slug` | **Never change after release.** The Supervisor treats it as a new app; `/data` and backups no longer line up |
| `homeassistant` | Minimum Core version, e.g. `"2026.12.0"`. `2026.12` works too, full three parts is better |
| `init` | Must be `false` with the official base image (it already runs s6-overlay as PID 1) |
| `image` | If set, the image is pulled and never built on device. If unset, the Supervisor builds the `Dockerfile` locally. Pick one, see section 6 |
| `ports` | `"container_port/proto": host_port`; a `null` host port means disabled by default, user can enable |
| `ingress_port` | The real port your web server listens on inside the container; `0` means auto-assign, and then ports 62000–65500 must not be exposed |
| `map` | Request only what you need; `share:rw` style, `read_only` defaults to true |
| `options` / `schema` | Without `schema` there is no form and no validation; `schema: false` disables validation entirely |
| `hassio_api` / `homeassistant_api` | Off by default. Enable only to call the Supervisor or Core API, least privilege |
| `apparmor` | Defaults to `true`. Only ship `apparmor.txt` when you really need to tighten it; a wrong profile means the app won't start |
| `backup` | Defaults to `hot`. Use `cold` when the app cannot be backed up while running |

---

## 5. Runtime conventions

- Images are based on `ghcr.io/home-assistant/base` (Alpine + s6-overlay + bashio).
- Process model: `/etc/services.d/<name>/run` is the entry point. It must `exec`
  the main process in the foreground so s6 can supervise it.
- First line is always `#!/command/with-contenv bashio`, plus `set -e`.
- Read options through bashio, do not parse `/data/options.json` yourself:

```bash
message=$(bashio::config 'message')                 # read an option
if bashio::var.true "${flag}"; then ... fi          # boolean check
bashio::log.info "..."                              # goes to the Supervisor log
```

- Private data goes to `/data` (persisted, included in backups); shared files go
  to `/share`.
- Never bake secrets into the image or commit them; expose an `options` entry.

---

## 6. Build and release

Three modes; an app picks exactly one:

**A. Local build on the device (default, best for development)**
No `image` key. The Supervisor builds the `Dockerfile` on the device at install
time; rebuild after changing code.

**B. Prebuilt image (built by you, best for releases)**
CI pushes to `ghcr.io/kylin7226/<image>`, and `config.yaml` gets:

```yaml
image: "ghcr.io/kylin7226/ha-addon-my-app"
```

The tag is the `version`, so **a new release must bump `version`** or users keep
pulling the old image.

**C. Use an upstream image as-is (no build)**
`frigate_rk3588` does this: `image` points at the upstream registry and `version`
equals the upstream tag. The reference is `image + ":" + version`, so when
upstream uses a suffixed tag such as `0.18.4-rk`, `version` must carry the same
suffix or you pull the wrong image.

```yaml
image: ghcr.io/blakeblackshear/frigate
version: "0.18.4-rk"    # → ghcr.io/blakeblackshear/frigate:0.18.4-rk
```

These apps need no Dockerfile and no CI build; bump `version` to upgrade. You do
have to follow upstream releases yourself.

If you also need to add files to the image (a start script, a config template, a
patch), mode C is not enough: write a `FROM <upstream>` Dockerfile and use mode B
— CI builds the derived image and pushes it to `ghcr.io/kylin7226/<image>`, and
`config.yaml` points at it with `image:`. `frigate_rk3588` does exactly this. Do
not fall back to mode A (local build on device): slow installs and hard-to-read
failures.

CI (`.github/workflows/build.yaml`):

- Triggers: push to `main` (limited to app folders such as `redroid/**`, `frigate_rk3588/**`), published release, manual `workflow_dispatch`.
- Flow: read `version` from `config.yaml` → build the amd64/aarch64 matrix →
  build per arch → publish a multi-arch manifest.
- Permissions: `packages: write` and `id-token: write` (Cosign signing).
- Adding an app: copy the job, or turn `APP` / `IMAGE_NAME` / labels into matrix variables.

Local check (with Docker):

```bash
docker buildx build --platform linux/arm64 -t redroid:dev ./redroid --load
```

The closest thing to a real test is `.devcontainer.json` (it runs a Supervisor),
or adding the repository to a test Home Assistant instance.

---

## 7. Change workflow (read this before editing)

Before touching an app:

1. Read its `config.yaml` and note the current `slug`, `version`, `arch`, `image`
   and `homeassistant`.
2. Change only what was asked. **Do not** rename `slug`, `arch` or the folder —
   those change user-visible behaviour.
3. Bump `version` for any behaviour change and add a matching `CHANGELOG.md`
   entry at the top (they must agree).
4. For user-facing config changes, update all four: `options`/`schema`,
   `translations/zh-Hans.yaml`, `translations/en.yaml`, `DOCS.md`.
5. For port changes, update `ports`, the `network` block in every translation
   file, and `DOCS.md`.
6. Self-check:

```bash
python3 -c "import yaml,sys; [yaml.safe_load(open(f)) for f in sys.argv[1:]]" \
  repository.yaml redroid/config.yaml \
  redroid/translations/en.yaml redroid/translations/zh-Hans.yaml \
  .github/workflows/build.yaml
sh -n redroid/run.sh
find frigate_rk3588/rootfs -type f -perm -u+x
```

7. Never delete `.github/workflows/build.yaml`, `repository.yaml` or `LICENSE`.
8. Never commit `.DS_Store`, `data/`, `share/` or build output.

---

## 8. Troubleshooting

| Symptom | Cause |
| --- | --- |
| Repository not listed in the store | Missing `repository.yaml` at the root, or empty `name` |
| "Incompatible version", won't install | `homeassistant` is higher than the running system |
| Exits immediately with permission errors | `full_access: true` but "Protection mode" is still on |
| Won't install on amd64 | `arch` is `aarch64` only (expected for Rockchip-only apps) |
| Install spins forever / build fails | Wrong `Dockerfile` path, `arch` mismatch, `BUILD_FROM` not injected by the builder |
| Exits immediately after start | `run` does not `exec` a foreground process, or `init` is still `true` |
| `with-contenv: not found` | Old shebang `/usr/bin/with-contenv`; use `/command/with-contenv` |
| No output in the log | `echo` instead of `bashio::log.*` |
| 502 when opening from the sidebar | `ingress_port` differs from the port the app actually listens on |
| Option changes have no effect | Key missing from `schema`, or misspelled (silently ignored) |
| Option labels stay English | Missing `translations/zh-Hans.yaml`, or named `zh-CN` |
| Data lost after update | `slug` changed, or data written outside `/data` |
| Permission errors after install | Missing `hassio_api` / `devices` / `uart` in `config.yaml` |
| 401 pulling the image | ghcr package still private, or `version` not bumped so the tag does not exist |

---

## 9. Adding an app

Create a folder named after its `slug` and prepare `config.yaml`, `Dockerfile`,
`translations/*.yaml`, `README.md`, `DOCS.md`, `CHANGELOG.md`, `icon.png` and
`logo.png` as described in section 3.

Then:

1. `config.yaml`: fill in `name`, `slug`, `version`, `description`, `url`; add or
   trim `ports` / `map` / `options` as needed.
2. Keep the folder name equal to `slug`.
3. If you use `rootfs/`, name the service folder under `rootfs/etc/services.d/`
   after `slug` and `exec` your foreground command in `run`.
4. Update `translations/*.yaml`, `README.md` / `README.en.md`, `DOCS.md`, `CHANGELOG.md`.
5. Add a row to the app table in both root `README.md` and `README.en.md`.
6. Add a job group in `build.yaml` and add the folder to the `paths` trigger list.
