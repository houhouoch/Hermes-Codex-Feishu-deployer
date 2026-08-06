# Hermes + OpenAI Codex + 飞书部署指南

这是一套面向 Windows 10/11 的可复用部署流程。基础部署只需要第一条链路；后两条是按需启用的扩展能力：

```text
飞书消息 <-> Hermes Gateway <-> Hermes 原生工具循环 <-> OpenAI Codex（ChatGPT OAuth）

[可选验证] Hermes <-> Codex CLI App Server

[可选扩展] Codex / 其他 Agent <-> lark-cli <-> 飞书 OpenAPI
```

仓库同时包含给人阅读的教程、可由 Codex 等 Agent 调用的 Skill，以及不会输出密钥的检查和诊断脚本。

> [!IMPORTANT]
> 本方案使用的是 ChatGPT/Codex 设备授权产生的 OAuth 凭据，不是 `OPENAI_API_KEY`。ChatGPT 套餐可用模型、限额和模型名称可能变化，请以授权时 Hermes 实际列出的模型为准。

## 适用范围

- Windows 10/11 原生环境。
- Hermes Agent 使用 OpenAI Codex 作为模型提供方。
- 日常飞书会话使用 Hermes 默认的 `auto` runtime，由 Hermes 原生工具与审批流程执行终端和文件操作。
- 可选安装独立 Codex CLI，并临时启用 `codex_app_server` 验证 App Server；验证后必须恢复 `auto`。
- 飞书机器人通过 WebSocket 与 Hermes 收发消息。
- 可选安装 lark-cli，让 Agent 使用文档、日历、任务、云盘、消息等飞书 OpenAPI。

本仓库不包含任何 App Secret、Access Token、Open ID、邮箱、设备码、二维码、聊天日志或个人目录。

## 推荐方式：交给 Agent 部署

复制 [DEPLOY_PROMPT.md](DEPLOY_PROMPT.md) 中的提示词给 Codex 或其他具备终端操作能力的 Agent。若客户端支持 Skills，可安装或直接引用：

```text
skills/setup-hermes-codex-feishu
```

Agent 必须分阶段工作：先只读检查，再说明缺失项；下载、环境变量、凭据写入和后台服务安装必须分别征得用户确认。

从 GitHub 开始时，先克隆并在 Agent 中打开仓库目录：

```powershell
git clone https://github.com/houhouoch/Hermes-Codex-Feishu-deployer.git
Set-Location .\Hermes-Codex-Feishu-deployer
```

然后复制 [DEPLOY_PROMPT.md](DEPLOY_PROMPT.md) 的完整代码块。部署完成后，飞书中的日常消息链路应保持为：

```text
/codex-runtime
openai_runtime: auto
```

## 手动部署

### 1. 只读检查

在 Windows PowerShell 5.1 或 PowerShell 7 中运行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
& .\skills\setup-hermes-codex-feishu\scripts\check-prerequisites.ps1
```

Hermes 官方安装器只要求 Git；Python、Node.js、ripgrep、ffmpeg 等通常由安装器检测和提供。lark-cli 另外需要 Node.js/npm。

### 2. 安装 Hermes

确认允许下载和修改用户 PATH 后，采用官方 Windows 安装器：

```powershell
$installer = Join-Path $env:TEMP 'hermes-install.ps1'
Invoke-WebRequest 'https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.ps1' -OutFile $installer
Get-FileHash $installer -Algorithm SHA256
& $installer
```

如需固定版本，使用官方脚本的 `-Tag` 或 `-Commit` 参数。默认使用最新稳定版时不要写死旧版本号。

重新打开终端后验证：

```powershell
Get-Command hermes
hermes --version
hermes doctor
```

官方参考：[Hermes Windows Native Guide](https://hermes-agent.nousresearch.com/docs/user-guide/windows-native)。

### 3. 可选：安装并验证独立 Codex CLI

基础飞书聊天和 Hermes 原生工具不需要独立 Codex CLI。只有需要在本机直接运行 `codex`，或验证 `/codex-runtime codex_app_server` 时才执行本节。

Hermes 的 `openai-codex` OAuth 模型连接和本机 Codex CLI 是两层独立能力：前者让 Hermes 调用模型；后者提供可选的 Codex App Server runtime，因此可能需要分别完成两次登录。独立 CLI 登录前，也要先按第 4 节截图确认设备码授权开关。

确认允许 npm 下载和全局安装后执行：

```powershell
npm install -g @openai/codex
Get-Command codex -All
codex --version
codex app-server --help
```

检查登录状态：

```powershell
codex login status
```

如果尚未登录，在 ChatGPT 的 Codex 安全设置中开启设备代码授权，再运行：

```powershell
codex login --device-auth
```

浏览器授权完成后重新执行 `codex login status`。不要记录、分享或提交设备码和 `%USERPROFILE%\.codex\auth.json`。

> [!NOTE]
> `npm install -g @openai/codex` 在 Windows 上通常创建 `codex.cmd`。安装后必须新开一个终端；如果 `codex --version` 成功，但 Hermes 仍提示找不到 `codex`，请先完整退出旧 Hermes 进程并执行 `hermes gateway restart`。进一步诊断见[常见故障](docs/troubleshooting.md)。

### 4. 授权 Hermes 使用 OpenAI Codex

先在 ChatGPT/Codex 的安全设置中确认 **Enable device code authorization for Codex** 已开启。该开关同时影响独立 Codex CLI 的 `codex login --device-auth` 和 Hermes 的 `hermes auth add openai-codex` 设备授权；如果未开启，反复生成新设备码也无法完成登录。

![Codex 设备码授权开关应处于开启状态](docs/images/codex-security-toggle.png)

界面文字和入口可能随客户端版本变化，以当前页面实际显示为准。截图中不包含设备码或账号凭据。如果授权页明确提示设备代码授权被禁用，应先处理该设置，不要重复生成无效设备码。

然后运行：

```powershell
hermes auth add openai-codex
```

建议：

1. 选择 OpenAI Codex，而不是需要 API Key 的 OpenAI API。
2. 为 Hermes 创建独立 OAuth 会话，避免与 Codex CLI 或编辑器会话互相覆盖。
3. 打开终端给出的设备授权页面并输入设备码。
4. 不要截图、记录或分享设备码。

完成后选择模型：

```powershell
hermes model
```

不要假设名称带 `-pro` 的模型一定能通过 ChatGPT/Codex OAuth 使用。若服务端返回 `model is not supported when using Codex with a ChatGPT account`，改选列表中普通且可用的模型。

先完成一次本地对话。只有本地 Hermes 能正常回复后，才继续配置飞书。

如果执行了第 3 节，可在本地 Hermes 会话中临时启用并核验 Codex App Server：

```text
/codex-runtime codex_app_server
/codex-runtime
```

成功输出必须同时包含：

```text
openai_runtime: codex_app_server
codex CLI: OK <VERSION>
```

完成一次真实回复或临时文件创建、读取、删除测试后，必须立即恢复 Hermes 默认 runtime：

```text
/codex-runtime auto
/codex-runtime
```

确认输出包含 `openai_runtime: auto` 后再配置飞书。`codex_app_server` 只用于独立 CLI 验证，不适合作为本教程中 Gateway 的长期默认值：当前 Hermes 版本的 Gateway 无法可靠展示 Codex App Server 发起的命令审批，默认可能直接拒绝下载、安装或文件修改。

如果跳过第 3 节，也应执行一次 `/codex-runtime auto`，确保旧配置不会影响后续飞书会话。runtime 切换会持久化并让下一条消息使用新运行时；`/new` 只在希望清空旧对话上下文时才需要。

### 5. 绑定飞书机器人

```powershell
hermes gateway setup
```

选择 Feishu/Lark，并优先使用扫码创建。扫码不可用时，需要在飞书开放平台准备：

- App ID
- App Secret
- 机器人能力
- 消息事件权限
- WebSocket 事件连接

推荐安全默认值：

- 连接模式使用 `websocket`，无需暴露公网 Webhook。
- 私聊选择 `Use DM pairing approval`，不要选择允许所有私聊用户。
- 群聊选择仅在 `@机器人` 时回复；若当前版本支持独立群 allowlist，再同时启用。
- 首次配置不知道 Home chat ID 时留空，连接成功后在目标会话发送机器人提示的 home 命令。
- 不要把拥有用户级权限的机器人随意加入公共群。

首次私聊时，机器人可能返回配对码和一条 `hermes pairing approve ...` 命令。只在机器人所有者的本机终端执行机器人显示的完整命令，不要把配对码发到公开群、Issue、日志摘录或教程截图。配对完成后重新发送消息，再执行 `/sethome`（部分版本为 `/set-home`）。

官方参考：[Hermes Feishu/Lark Setup](https://hermes-agent.nousresearch.com/docs/user-guide/messaging/feishu)。

### 6. 可选：安装并绑定 lark-cli

普通飞书聊天不需要 lark-cli。只有需要 Agent 代表机器人或用户访问飞书文档、日历、任务、云盘、消息等 OpenAPI 时才执行本节。

确认允许 npm 下载和全局安装后，运行官方安装命令：

```powershell
npx @larksuite/cli@latest install
lark-cli --version
lark-cli config bind --source hermes --identity user-default --lang zh_cn
```

授权分为两种模式：

```powershell
# 官方推荐权限预设；授权前仍需检查实际 scope
lark-cli auth login --recommend

# 高权限：全部业务域，必须明确确认风险
lark-cli auth login --domain all --no-wait --json
```

Agent 使用 `--no-wait --json` 后，应将原样授权 URL 转成二维码交给用户；用户完成授权后，Agent 再执行：

```powershell
lark-cli auth login --device-code <DEVICE_CODE>
```

验证身份和权限：

```powershell
lark-cli auth status --json --verify
lark-cli whoami
```

`user-default` 可以代表用户操作文档、消息、日历、任务和云盘。`--recommend` 是官方推荐预设，不等于最小权限；应先检查授权页面列出的 scope。只有用户明确要求全部能力时才使用 `--domain all`。

官方参考：[lark-cli](https://github.com/larksuite/cli)。

### 7. 处理需要代理的网络

只有在 Codex 登录或模型请求超时时才配置代理。先确认代理地址和端口，禁止照抄示例端口。

在 Hermes 数据目录的 `.env` 中使用应用级代理，不建议设置为全系统环境变量：

```dotenv
HTTPS_PROXY=socks5://127.0.0.1:<LOCAL_PROXY_PORT>
NO_PROXY=feishu.cn,larksuite.com
```

`NO_PROXY` 很重要：它让飞书直连，避免飞书 SDK 因继承 SOCKS 代理出现 `Missing dependencies for SOCKS support`。

### 8. 前台验证完整链路

开始前先确认飞书会话处于 Hermes 默认 runtime：

```text
/codex-runtime auto
/codex-runtime
```

必须看到 `openai_runtime: auto`。如果刚从 App Server 切回，下一条消息会自动使用新运行时。

```powershell
hermes gateway run
```

若尚未设置 home channel，在飞书机器人私聊中发送：

```text
/sethome
```

某些版本的官方文档写作 `/set-home`；以机器人实际提示和当前版本帮助为准。

随后发送：

```text
你好，请只回复：飞书连接成功
```

成功必须同时满足：

1. 飞书消息进入 Hermes 日志。
2. `/codex-runtime` 显示 `openai_runtime: auto`。
3. Hermes 完成一次真实响应。
4. Hermes 记录飞书出站发送。
5. 飞书客户端实际收到回复。

随后追加一个不留文件的 Hermes 原生工具验证任务：

```text
请在当前目录创建 hermes_gateway_test.txt，写入“Hermes Gateway 文件操作成功”，读取确认后删除。最后只回复创建、读取、删除是否成功。
```

这里有两层确认，不能互相替代：

1. 普通聊天中的“确认继续”，只表示同意模型给出的方案。
2. 命令真正执行时出现的 Hermes 工具审批，必须点击飞书审批卡片，或在存在待审批操作时发送一条独立的纯文本 `/approve`。

不要把 `/approve` 放进代码块或引用回复中，也不要把 `/yolo` 作为公开教程的默认设置。若仍显示“用户拒绝”，先确认 runtime 是 `auto`；不要反复发送 `/approve` 或重新安装下载工具。

### 9. 安装后台自启动

仅在前台验证成功并再次获得用户确认后执行：

```powershell
hermes gateway install
hermes gateway status
```

Windows 允许管理员提权时可使用计划任务；拒绝 UAC 时 Hermes 可能回退到当前用户的 Startup 文件夹。Startup 登录项只有用户登录后才启动，不等同于系统服务。两者都应以 `hermes gateway status` 的实际输出为准，并在重新登录或重启后发送一条真实飞书消息复验。

维护命令：

```powershell
hermes gateway start
hermes gateway stop
hermes gateway restart
hermes gateway status
hermes gateway uninstall
```

## 自动诊断

```powershell
& .\skills\setup-hermes-codex-feishu\scripts\diagnose-connections.ps1
```

脚本只输出布尔状态、版本和脱敏后的近期事件，不打印 `.env` 值、用户标识、聊天 ID 或 WebSocket 凭据。

## 可选媒体任务：yt-dlp 与 Whisper

Hermes 基础部署不自动安装 yt-dlp、Whisper 或语音模型。只有用户明确需要视频下载或转录时，才单独检查并安装：

```powershell
Get-Command yt-dlp -ErrorAction SilentlyContinue
Get-Command ffmpeg -ErrorAction SilentlyContinue
Get-Command whisper -ErrorAction SilentlyContinue
```

安装这些组件、修改 PATH、下载语音模型和访问外部媒体链接都需要各自的授权与网络条件。不要为了完成基础聊天部署而预装大型模型，也不要把 Hermes 自带的 Python 环境当作通用依赖环境随意修改。

## 故障处理与回滚

- [常见故障](docs/troubleshooting.md)
- [回滚和清理](docs/rollback.md)
- [架构与安全边界](docs/architecture.md)
- [安全政策](SECURITY.md)

## 已验证范围

本仓库的流程来源于 Windows 原生环境的完整实测，包括设备码登录、模型选择、飞书扫码绑定、lark-cli 用户授权、代理分流、消息闭环和用户级后台自启动。不同版本和账户权限仍可能产生不同结果，因此所有步骤均以实时检测和服务端响应为准。

## License

[MIT](LICENSE)
