# 可复制给 Codex 或其他 Agent 的部署提示词

```text
请使用仓库中的 setup-hermes-codex-feishu Skill，在 Windows 10/11 上部署并验证 Hermes Agent、OpenAI Codex 和飞书。

执行要求：
1. 严格分阶段执行，一次只推进当前阶段。
2. 安装前只读检查 Git、PowerShell、Hermes、Node/npm、独立 Codex CLI、Codex App Server、lark-cli、代理端口和现有配置；不要输出任何凭据值。
3. 缺少依赖时先说明缺少什么、用途、下载来源和系统改动。
4. 默认使用官方最新稳定版；只有我明确指定版本时才固定版本。
5. 下载文件、全局安装、修改 PATH、修改 .env、写入系统或用户启动目录、安装/启动后台服务前，必须先征得我的明确确认。
6. OpenAI Codex 使用 ChatGPT/Codex OAuth 设备码授权，不要将它误称为 OpenAI API Key。若设备码被禁用，引导我在 Codex 安全设置中开启设备代码授权。
7. 单独检查并安装官方 `@openai/codex` CLI；安装前征求 npm 全局安装确认。验证 `codex --version`、`codex app-server --help` 和 `codex login status`。未登录时使用 `codex login --device-auth`，不要复用 Hermes 的设备码。
8. 在 Hermes 中执行 `/codex-runtime codex_app_server` 和 `/codex-runtime`；只有状态同时显示 `openai_runtime: codex_app_server` 与 `codex CLI: OK <VERSION>` 才算 CLI runtime 启用成功。
9. 如果 PowerShell 中 `codex --version` 正常，但 Hermes 报 `codex CLI not found`，先判断是否为旧 Hermes/Gateway 进程或 Windows npm `codex.cmd` 解析问题；完整重启后仍失败再按 Skill 的 troubleshooting 做兼容性探测，不要反复盲目安装。
10. Hermes 本地对话和 Codex App Server 均成功后，才继续飞书配置。
11. 飞书优先使用扫码创建/绑定；扫码不可用时再列出所需 App ID、App Secret、机器人和事件配置。
12. 默认采用 WebSocket、用户 allowlist、群聊 allowlist 和必须 @机器人。
13. lark-cli 默认使用 --recommend 最小化权限；仅当我明确要求全部飞书能力时，才使用 --domain all，并说明 user-default 可以代表我操作飞书数据。
14. 若 Codex 需要本机代理，将代理只写入 Hermes 数据目录的 .env，并为 feishu.cn、larksuite.com 设置 NO_PROXY。写入前先确认。
15. 先用 hermes gateway run 前台验证；只有完整消息闭环成功并再次确认后，才安装后台自启动。
16. 使用飞书消息验证入站、Codex App Server 的真实响应或临时文件操作、飞书出站三个阶段，并要求我确认客户端确实收到回复；临时测试文件必须删除。
17. 最终输出 Hermes、Codex CLI 和 lark-cli 的安装路径/版本、配置路径、日志路径、身份状态、启动/停止/重启命令、系统改动、备份、修复和回滚步骤。
18. 严禁在回复、日志摘录、仓库或报告中泄露邮箱、用户名路径、App Secret、Token、设备码、Open ID、Chat ID、二维码、WebSocket access_key/ticket 或 `.codex/auth.json`。

开始前请先读取该 Skill 及其 references，并运行只读前置检查脚本。
```
