# 示例应用 / Example App

![Supports aarch64 Architecture][aarch64-shield]
![Supports amd64 Architecture][amd64-shield]

[中文](#zh) | [English](#en)

<a id="zh"></a>

## 中文

一个最小但可运行的 Home Assistant 应用。它提供一个网页，标题来自 `message` 选项，并通过 ingress 显示在 Home Assistant 界面里。

### 安装

1. 打开 Home Assistant 的 **设置** → **应用** → **应用商店**。
2. 点击右上角三个点，选择 **仓库**。
3. 添加 `https://github.com/kylin7226/ha-addon` 并关闭对话框。
4. 在商店里找到 **示例应用**，点击 **安装**。

首次安装会在你的设备上构建镜像，需要几分钟。之后如果 CI 发布了预构建镜像，安装会快很多。

### 配置

```yaml
message: "你好，来自我的 Home Assistant 应用！"
show_system_info: true
```

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| `message` | `你好，来自我的 Home Assistant 应用！` | 网页顶部的大标题。 |
| `show_system_info` | `true` | 是否显示容器架构和本次启动时间。 |

可以在应用的 **配置** 标签页里修改，也可以直接写 YAML：

```yaml
message: "厨房面板"
show_system_info: false
```

`message` 会作为 HTML 直接插入页面。除非你确实要渲染标记，否则请只填纯文本。

### 使用

启动应用后有两种访问方式：

- **Ingress**：点击侧边栏里的 **示例应用**，或在应用页面点 **打开 Web UI**。推荐这种方式，外网访问也不需要开放端口。
- **直连**：`http://<Home Assistant 地址>:8099`，需要先开启端口。

### 端口

| 端口 | 说明 |
| --- | --- |
| `8099/tcp` | Web 界面。使用 ingress 时不需要。 |

### 问题反馈

请到 <https://github.com/kylin7226/ha-addon/issues> 提交 issue。

---

<a id="en"></a>

## English

A minimal, working Home Assistant app. It serves a small web page whose heading comes from the `message` option, and shows it inside Home Assistant through ingress.

### Installation

1. In Home Assistant, go to **Settings** → **Apps** → **App store**.
2. Open the three-dot menu (top right) and choose **Repositories**.
3. Add `https://github.com/kylin7226/ha-addon` and close the dialog.
4. Find **Example App** in the store and click **Install**.

The app is built on your device the first time you install it, so the first install takes a few minutes. Later versions install instantly once a prebuilt image is published by CI.

### Configuration

```yaml
message: "Hello from my Home Assistant app!"
show_system_info: true
```

| Option | Default | Description |
| --- | --- | --- |
| `message` | `你好，来自我的 Home Assistant 应用！` | Heading shown on the web page. |
| `show_system_info` | `true` | Show the container architecture and start time. |

Options can be edited in the app's **Configuration** tab, or in YAML:

```yaml
message: "Kitchen dashboard"
show_system_info: false
```

The `message` value is inserted into the page as HTML. Keep it to plain text unless you intend to render markup.

### Usage

Start the app. Two ways to reach the interface:

- **Ingress**: click **示例应用** in the Home Assistant sidebar (or **Open web UI** on the app page). This is the recommended way; it works remotely without opening a port.
- **Direct**: `http://<home-assistant-host>:8099`, if you enabled the port.

### Ports

| Port | Description |
| --- | --- |
| `8099/tcp` | Web interface. Not required when using ingress. |

### Support

Open an issue at <https://github.com/kylin7226/ha-addon/issues>.

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
[amd64-shield]: https://img.shields.io/badge/amd64-yes-green.svg
