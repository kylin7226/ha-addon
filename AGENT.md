# AGENT.md

本文件是本仓库的开发约定，供人类开发者和 AI Agent 共同遵守。
目标：新增或修改 app 时，不破坏 Supervisor 的加载规则，不产生"装不上 / 起不来 / 更新后丢数据"的问题。

参考文档（以官方为准，本文件与文档冲突时以文档为准）：

- 应用总览：<https://contributors.home-assistant.io/apps/>
- 文件清单：<https://contributors.home-assistant.io/apps/reference/files/>
- `config.yaml` 全部字段：<https://contributors.home-assistant.io/apps/reference/configuration/>
- 镜像构建：<https://contributors.home-assistant.io/apps/guides/dockerfile/>
- s6-overlay：<https://contributors.home-assistant.io/apps/guides/s6-overlay/>
- ingress：<https://contributors.home-assistant.io/apps/guides/ingress/>
- 发布：<https://contributors.home-assistant.io/apps/guides/publishing/>

> 术语：Home Assistant 已把 "add-on" 改称 "app"。代码、API、目录名里仍大量使用 `add-on` / `addon`。

---

## 1. 项目性质

这是一个 **Home Assistant app 仓库**（repository），不是 Home Assistant 集成（integration）。

- 用户把仓库地址加入 **设置 → 应用 → 应用商店 → 仓库** 后，就能安装这里的 app。
- 每个 app 是一个 **容器镜像** + 一份 `config.yaml`，由 Supervisor 安装、启动、备份。
- 仓库根目录必须存在 `repository.yaml`，否则 Supervisor 不会加载整个仓库。
- 应用商店的"更新"只依赖 `config.yaml` 里的 `version`，不依赖 git tag。

**不要**在本仓库里添加 custom component / HACS 集成 / Lovelace 卡片，它们属于不同的分发渠道。

---

## 2. 目录结构

```text
.
├── repository.yaml              # 仓库元数据（必需，仓库根目录）
├── README.md                    # 仓库首页：安装方式 + app 列表
├── AGENT.md                     # 本文件
├── LICENSE
├── .devcontainer.json           # Supervisor 开发容器
├── .github/workflows/build.yaml # 多架构镜像构建与发布
└── example_app/                 # 一个 app 一个目录
    ├── config.yaml              # 必需：app 元数据 / 选项 / 网络 / 权限
    ├── Dockerfile               # 本地构建时必需；有 image: 时可不提供
    ├── rootfs/                  # 约定目录，Dockerfile 里 COPY rootfs /
    │   ├── etc/services.d/<slug>/{run,finish}
    │   └── etc/nginx/http.d/default.conf
    ├── translations/en.yaml     # 选项与端口的多语言标签
    ├── README.md                # 商店里的简介
    ├── DOCS.md                  # app 页面的 Documentation 标签
    ├── CHANGELOG.md             # 有更新时展示
    ├── icon.png                 # 128x128 正方形
    └── logo.png                 # 250x100 宽版
```

约定：

- 目录名 == `slug`，全仓库唯一，只用小写字母、数字、`-`、`_`、`.`。
- `rootfs/` 是纯约定：Supervisor 不读它，只有 `COPY rootfs /` 生效。好处是 `rootfs` 内的文件不会被当成 app 的 `config.yaml`。
- **不要**把 `config.yaml` 放进 `rootfs/`，也不要放第二份 app 配置。

---

## 3. `config.yaml` 硬性规则

Supervisor 使用固定 schema 校验，**无法识别的键会被静默忽略**（不报错、不警告），拼错一个字母就等于没写。

必填：

```yaml
name: Example App          # 商店显示名
version: "1.0.0"           # 必须加引号！否则 1.10 会被解析成浮点数 1.1
slug: example_app          # 唯一 ID，安装后改动等于换了一个新 app
description: ...           # 商店简介，一句话
arch: [aarch64, amd64]     # 与 CI 的 ARCHITECTURES 保持一致
```

易踩的关键点：

| 项 | 规则 |
| --- | --- |
| `version` | 字符串，加引号；同时是镜像 tag，必须符合 tag 语法 |
| `slug` | **安装后不要改**。改了 Supervisor 视为新 app，原 `/data` 与备份不再关联 |
| `init` | 使用官方 base 镜像（自带 s6-overlay）时必须 `false`，否则双 init 导致启动异常 |
| `image` | 写了就只拉镜像、不在设备上构建；没写就由 Supervisor 在设备上构建。二选一，见第 5 节 |
| `ports` | `"容器端口/协议": 主机端口`；主机端口写 `null` 表示默认关闭、用户可开 |
| `ingress_port` | 容器内 Web 服务真实监听端口，必须与应用实际监听一致；`0` 表示自动分配，此时禁止再暴露 62000–65500 的端口 |
| `map` | 只申请真正需要的目录；`share:rw` 之类写法，`read_only` 默认 true，需要写必须显式 `rw` |
| `options` / `schema` | 必须有 `schema` 才能生成表单并校验；`schema: false` 表示完全关闭校验 |
| `hassio_api` / `homeassistant_api` | 默认关闭。要调 Supervisor API 或 Core API 才打开，并遵循最小权限 |
| `apparmor` | 默认 `true`。只有确实需要收紧权限时才提供 `apparmor.txt`，写错会直接起不来 |
| `backup` | 默认 `hot`。数据库类应用如不能热备，改 `cold` |

---

## 4. 运行时约定

- 镜像基于 `ghcr.io/home-assistant/base`（Alpine + s6-overlay + bashio）。
- 进程模型：`/etc/services.d/<name>/run` 是服务入口，必须用 `exec` 让主进程留在前台，交给 s6 监管。
- 读配置统一用 bashio，不要自己 `jq /data/options.json`：

```bash
message=$(bashio::config 'message')                 # 读选项
if bashio::var.true "${flag}"; then ... fi          # 布尔判断
bashio::log.info "..."                              # 日志进 Supervisor 日志
```

- 脚本头部固定：`#!/usr/bin/with-contenv bashio`，并加 `set -e`。
- 应用私有数据写 `/data`（持久化、随备份保存）；共享文件写 `/share`。
- 不要把密钥、token 写进镜像或提交到 git，用 `options` 让用户填。

---

## 5. 构建与发布

两种模式，**不要同时依赖**：

**A. 设备本地构建（默认，适合开发）**
`config.yaml` 不写 `image`。用户安装时 Supervisor 在本机构建 `Dockerfile`，改代码后重新构建即可。

**B. 预构建镜像（适合发布）**
CI 构建并推送 `ghcr.io/kylin7226/<image>`，`config.yaml` 写：

```yaml
image: "ghcr.io/kylin7226/ha-addon-example-app"
```

tag 自动取 `version`，所以**发新版本必须同时改 `version`**，否则会一直拉到旧镜像。

CI（`.github/workflows/build.yaml`）：

- 触发：push 到 `main`（限 `example_app/**`）、发布 release、手动 `workflow_dispatch`。
- 流程：读 `config.yaml` 的 `version` → 生成 amd64/aarch64 矩阵 → 逐架构构建 → 合并 multi-arch manifest。
- 权限：`packages: write` + `id-token: write`（Cosign 签名）。首次发布后到 GitHub Packages 里把镜像设为 public，否则 HA 拉取会 401。
- 新增 app 时：复制 job，或把 `APP` / `IMAGE_NAME` / labels 改成矩阵变量。

本地验证（有 Docker 时）：

```bash
docker buildx build --build-arg BUILD_FROM=ghcr.io/home-assistant/amd64-base:3.23 \
  -t example_app:dev ./example_app --load
docker run --rm -e SUPERVISOR_TOKEN=dummy -v "$PWD/data:/data" -p 8099:8099 example_app:dev
```

最贴近真实的测试是 `.devcontainer.json`（内置 Supervisor），或把仓库加进一台测试 HA。

---

## 6. 修改流程（Agent 必读）

改任何 app 前：

1. 读该 app 的 `config.yaml`，确认 `slug`、`version`、`arch`、`image` 的现状。
2. 只改被要求的部分。**不要顺手改 `slug`、`arch`、目录名**，这些会改变用户侧行为。
3. 行为有变化时，`version` 递增，并在 `CHANGELOG.md` 顶部加同版本条目（`version` 与 CHANGELOG 必须一致）。
4. 涉及用户可见配置的改动，同步更新 `options`/`schema`、`translations/en.yaml`、`DOCS.md` 三处。
5. 新增端口或改端口，同步 `ports`、`ports_description` 或 `translations`、`DOCS.md`。
6. 改完自检：

```bash
python3 -c "import yaml,sys; [yaml.safe_load(open(f)) for f in sys.argv[1:]]" \
  repository.yaml example_app/config.yaml example_app/translations/en.yaml \
  .github/workflows/build.yaml
shellcheck example_app/rootfs/etc/services.d/example_app/run || true
find example_app/rootfs -type f -perm -u+x
```

7. 不要删除 `.github/workflows/build.yaml`、`repository.yaml`、`LICENSE`。
8. 不要提交 `.DS_Store`、`data/`、`share/`、构建产物。

---

## 7. 常见故障对照

| 现象 | 原因 |
| --- | --- |
| 商店里看不到仓库 | 根目录缺 `repository.yaml`，或 `name` 为空 |
| 安装时一直转圈 / 构建失败 | `Dockerfile` 路径错、`arch` 与镜像不匹配、`BUILD_FROM` 未由 builder 注入 |
| 启动后立刻退出 | `run` 脚本没有 `exec` 前台进程；或 `init` 仍为 `true` |
| 日志里没有自己的输出 | 用了 `echo` 而非 `bashio::log.*`，输出没进 Supervisor |
| 侧边栏打开 502 | `ingress_port` 与应用实际监听端口不一致 |
| 选项改了没生效 | `schema` 里没声明该键，或键名拼错（静默忽略） |
| 更新后数据丢失 | 改了 `slug`，或数据写到了 `/data` 之外 |
| 装完权限不足 | 需要 `hassio_api` / `devices` / `uart` 等未在 `config.yaml` 申请 |
| 拉镜像 401 | ghcr 包仍为 private，或 `version` 未递增导致 tag 不存在 |

---

## 8. 新增一个 app

```bash
cp -r example_app my_app
```

然后：

1. `config.yaml`：改 `name`、`slug`、`version`、`description`、`url`，按需删改 `ports` / `map` / `options`。
2. 目录名改成与 `slug` 相同。
3. `rootfs/etc/services.d/` 下的服务目录改名，`run` 里换成自己的启动命令。
4. `translations/en.yaml`、`README.md`、`DOCS.md`、`CHANGELOG.md` 跟着改。
5. 根 `README.md` 的 app 表格加一行。
6. 在 `build.yaml` 里补一个构建 job（或扩展矩阵）。
