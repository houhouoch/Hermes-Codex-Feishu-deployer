# 常见故障

## `/codex-runtime` 提示 Codex CLI not found

**表现**：PowerShell 中可能已经能执行 `codex`，但 Hermes 返回：

```text
Cannot enable codex_app_server runtime: codex CLI not found at 'codex'
```

先区分“未安装”“安装损坏”“旧进程”和“Windows npm 启动器解析”四种情况：

```powershell
Get-Command codex -All
codex --version
codex app-server --help
codex login status
```

如果这些命令成功，完整退出旧 Hermes TUI，重新打开后执行：

```powershell
hermes gateway restart
```

再运行：

```text
/codex-runtime codex_app_server
/codex-runtime
```

成功状态必须同时包含 `openai_runtime: codex_app_server` 与 `codex CLI: OK <VERSION>`。

如果 PowerShell 成功、重启后 Hermes 仍失败，用 Hermes 自己的 Python 复现命令解析：

```powershell
$hermesPython = Join-Path $env:LOCALAPPDATA 'hermes\hermes-agent\venv\Scripts\python.exe'
& $hermesPython -c "from agent.transports.codex_app_server import check_codex_binary; print(check_codex_binary())"
```

预期为 `(True, '<VERSION>')`。若出现 `FileNotFoundError`、`PermissionError` 或返回 `False`，检查安装版本的 `agent/transports/codex_app_server.py` 是否通过 `hermes_cli._subprocess_compat.resolve_node_command` 解析版本探测和 `app-server` 启动命令。旧版 Hermes 在 Windows 上可能直接执行裸 `codex`，无法正确启动 npm 提供的 `codex.cmd`。优先升级到已修复的稳定版；若必须临时补丁，Agent 只能在备份、明确确认、精确 diff 和回归测试齐全时修改安装源码，并说明升级可能覆盖该补丁。

## Codex CLI 安装损坏

**表现**：`codex --version` 出现 `EBUSY`、`EFTYPE`、`not a valid application`，或者原生 `codex.exe` 明显未完整写入。常见原因是中断安装后遗留的 npm 进程与第二次安装同时写同一目录。

先确认没有仍在执行的 `npm install -g @openai/codex`。获得全局卸载和重装确认后执行：

```powershell
npm uninstall -g @openai/codex
npm cache verify
npm install -g @openai/codex
codex --version
codex app-server --help
```

不要在一个安装仍未退出时并发启动第二次安装。

## `openai_runtime` 已启用但 CLI unavailable

这表示配置已经写成 `codex_app_server`，不代表当前进程能启动 CLI。先检查 `codex --version`，再完整重启 Hermes 和 Gateway。状态栏的运行时长若仍是修复前的长会话，说明操作的还是旧进程。

## 设备码页面无法继续

**表现**：授权页面提示需要启用 Codex 设备代码授权，继续按钮不可用。

**处理**：进入 ChatGPT/Codex 安全设置，开启设备代码授权，然后重新运行 `hermes auth add openai-codex` 生成新设备码。旧设备码不要复用。

## Token exchange 或 TLS handshake 超时

**表现**：浏览器显示授权完成，但终端出现 `Token exchange failed`、`handshake operation timed out`。

**检查**：

```powershell
Test-NetConnection auth.openai.com -Port 443
Test-NetConnection 127.0.0.1 -Port <LOCAL_PROXY_PORT>
```

如果网络环境需要代理，在当前终端临时设置代理后重新授权；验证可用后，再经用户确认写入 Hermes `.env`。

## Codex 流无首字节或 SSE 超时

**表现**：`No first byte from provider`、`produced no SSE events`、`Request timed out`。

**处理**：确认 Gateway 进程继承了代理配置；修改 `.env` 后必须重启 Gateway。不要仅在另一个 PowerShell 窗口设置临时变量。

## 飞书提示缺少 SOCKS 支持

**表现**：`Missing dependencies for SOCKS support`。

**原因**：飞书 SDK 也继承了 Codex 使用的 SOCKS 代理。

**推荐修复**：

```dotenv
HTTPS_PROXY=socks5://127.0.0.1:<LOCAL_PROXY_PORT>
NO_PROXY=feishu.cn,larksuite.com
```

重启 Gateway 后确认日志同时出现飞书 WebSocket connected 和 Codex API call success。

## 模型返回 HTTP 400

**表现**：`model is not supported when using Codex with a ChatGPT account`。

**处理**：执行 `hermes model`，选择当前 ChatGPT/Codex OAuth 实际支持的普通模型。模型显示在菜单里不代表当前账户或认证方式一定可用。

## No home channel

在希望接收定时任务和跨平台消息的飞书会话中执行机器人提示的 home 命令。实测版本使用 `/sethome`，部分文档版本可能写作 `/set-home`。

## Gateway 显示 stale state

```powershell
hermes gateway stop
hermes gateway start
hermes gateway status
```

如果没有安装后台服务，先用 `hermes gateway run` 前台验证。安装服务前需要用户确认。

## 重启电脑后机器人离线

运行 `hermes gateway status`，确认它报告 Windows 计划任务或 Startup 登录项。若未安装，在获得确认后运行：

```powershell
hermes gateway install
```

## lark-cli 显示 needs_refresh

如果 `auth status --verify` 仍返回 `verified: true`，下一次用户 API 调用通常会自动刷新。若刷新失败或 refresh token 失效，重新执行带明确权限范围的 `lark-cli auth login`。

## 飞书收到消息但没有回复

按顺序检查日志：

1. 是否存在 `Inbound dm message received`。
2. 是否存在 Codex `API call #` 成功记录。
3. 是否存在 `Sending response`。
4. 是否存在权限、allowlist、超时或网络错误。

使用仓库诊断脚本可以得到不含用户标识的摘要：

```powershell
& .\skills\setup-hermes-codex-feishu\scripts\diagnose-connections.ps1
```
