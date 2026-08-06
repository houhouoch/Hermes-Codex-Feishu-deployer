# Hermes + OpenAI Codex + 飞书部署指南

这是一套面向 Windows 10/11 的可复用部署流程，用于连接以下三条能力链：

```text
飞书消息 <-> Hermes Gateway <-> OpenAI Codex（ChatGPT OAuth）

Hermes <-> Codex CLI App Server <-> 本机终端、文件与 Git

Codex / 其他 Agent <-> lark-cli <-> 飞书 OpenAPI
```

仓库同时包含给人阅读的教程、可由 Codex 等 Agent 调用的 Skill，以及不会输出密钥的检查和诊断脚本。

> [!IMPORTANT]
> 本方案使用的是 ChatGPT/Codex 设备授权产生的 OAuth 凭据，不是 `OPENAI_API_KEY`。ChatGPT 套餐可用模型、限额和模型名称可能变化，请以授权时 Hermes 实际列出的模型为准。

## 适用范围

- Windows 10/11 原生环境。
- Hermes Agent 使用 OpenAI Codex 作为模型提供方。
- 可选启用独立 Codex CLI 的 `codex_app_server` runtime，让 Hermes 通过本机 Codex 执行终端、文件和 Git 操作。
- 飞书机器人通过 WebSocket 与 Hermes 收发消息。
- 可选安装 lark-cli，让 Agent 使用文档、日历、任务、云盘、消息等飞书 OpenAPI。

本仓库不包含任何 App Secret、Access Token、Open ID、邮箱、设备码、二维码、聊天日志或个人目录。

## 推荐方式：交给 Agent 部署

复制 [DEPLOY_PROMPT.md](DEPLOY_PROMPT.md) 中的提示词给 Codex 或其他具备终端操作能力的 Agent。若客户端支持 Skills，可安装或直接引用：

```text
skills/setup-hermes-codex-feishu
```

Agent 必须分阶段工作：先只读检查，再说明缺失项；下载、环境变量、凭据写入和后台服务安装必须分别征得用户确认。

## 手动部署

### 1. 只读检查

在 PowerShell 7 中运行：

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

### 3. 安装并登录独立 Codex CLI

Hermes 的 `openai-codex` OAuth 模型连接和本机 Codex CLI 是两层能力：前者可以让 Hermes 调用模型；只有安装独立 CLI，才能启用 `/codex-runtime codex_app_server`，把终端、文件和 Git 操作交给本机 Codex App Server。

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

先在 ChatGPT 的 Codex 安全设置中开启设备代码授权。不同账户或客户端的设置入口名称可能变化；如果授权页明确提示设备代码授权被禁用，应先处理该设置，不要重复生成无效设备码。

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

在 Hermes 中启用并核验本机 Codex App Server：

```text
/codex-runtime codex_app_server
/codex-runtime
```

成功输出必须同时包含：

```text
openai_runtime: codex_app_server
codex CLI: OK <VERSION>
```

如果状态仍来自修复前的旧进程，应退出并重新打开 Hermes；Gateway 场景还需要重启 Gateway。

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
- 私聊只允许绑定用户。
- 群聊使用 allowlist，并要求 `@机器人`。
- 不要把拥有用户级权限的机器人随意加入公共群。

官方参考：[Hermes Feishu/Lark Setup](https://hermes-agent.nousresearch.com/docs/user-guide/messaging/feishu)。

### 6. 安装并绑定 lark-cli

确认允许 npm 下载和全局安装后，运行官方安装命令：

```powershell
npx @larksuite/cli@latest install
lark-cli --version
lark-cli config bind --source hermes --identity user-default --lang zh_cn
```

授权分为两种模式：

```powershell
# 推荐：常用权限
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

`user-default` 可以代表用户操作文档、消息、日历、任务和云盘。公开部署默认应使用 `--recommend`；只有用户明确要求全部能力时才使用 `--domain all`。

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

```powershell
hermes gateway run
```

在飞书机器人私聊中发送：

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
2. `/codex-runtime` 显示 `codex_app_server` 且 CLI 状态为 `OK`。
3. Hermes 通过 Codex App Server 完成一次真实响应或文件操作。
4. Hermes 记录飞书出站发送。
5. 飞书客户端实际收到回复。

推荐追加一个不留文件的 CLI 验证任务：

```text
请执行 codex --version；然后在当前目录创建 codex_cli_test.txt，写入“Codex CLI 文件操作成功”，读取确认后删除。最后只回复版本号以及创建、读取、删除是否成功。
```

### 9. 安装后台自启动

仅在前台验证成功并再次获得用户确认后执行：

```powershell
hermes gateway install
hermes gateway status
```

Windows 允许管理员提权时可使用计划任务；拒绝 UAC 时 Hermes 可能回退到当前用户的 Startup 文件夹。两者都应以 `hermes gateway status` 的实际输出为准。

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

## 故障处理与回滚

- [常见故障](docs/troubleshooting.md)
- [回滚和清理](docs/rollback.md)
- [架构与安全边界](docs/architecture.md)
- [安全政策](SECURITY.md)

## 已验证范围

本仓库的流程来源于 Windows 原生环境的完整实测，包括设备码登录、模型选择、飞书扫码绑定、lark-cli 用户授权、代理分流、消息闭环和用户级后台自启动。不同版本和账户权限仍可能产生不同结果，因此所有步骤均以实时检测和服务端响应为准。

## License

[MIT](LICENSE)
