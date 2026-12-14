简体中文 | [English](README.en.md)

# Home Assistant 应用：示例应用

一个最小但完整可运行的 Home Assistant 应用（旧称 add-on）起点模板。

它把几乎每个应用都会用到的东西都串起来了：

- 基于 Home Assistant 官方基础镜像构建的容器镜像
- 用 s6-overlay 托管服务，用 bashio 读取用户选项
- 8099 端口的 Web 界面，并通过 ingress 嵌进侧边栏
- 带校验、带中英文标签的选项
- 自动构建 amd64 / aarch64 多架构镜像的 GitHub Actions 工作流

把它当模板用：改掉 `config.yaml` 里的 `slug`、`name`、`version`，再把 nginx 演示换成你自己的程序即可。

安装与配置说明见 [DOCS.md](DOCS.md)。
