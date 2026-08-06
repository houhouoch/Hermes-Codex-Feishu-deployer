# 可复制给 Codex 或其他 Agent 的部署提示词

```text
请使用仓库中的 setup-hermes-codex-feishu Skill，在 Windows 10/11 上部署并验证 Hermes Agent、OpenAI Codex 和飞书。

执行要求：
1. 严格分阶段执行，一次只推进当前阶段。
2. 安装前只读检查 Git、PowerShell、Hermes、Node/npm、独立 Codex CLI、Codex App Server、lark-cli、代理端口和现有配置；不要输出任何凭据值。
3. 缺少依赖时先说明缺少什么、用途、下载来源和系统改动。
4. 默认使用官方最新稳定版；只有我明确指定版本时才固定版本。
5. 下载文件、全局安装、修改 PATH、修改 .env、写入系统或用户启动目录、安装/启动后台服务前，必须先征得我的明确确认。
6. OpenAI Codex 使用 ChatGPT/Codex OAuth 设备码授权，不要将它误称为 OpenAI API Key。开始授权前，参考 README 中的截图让我确认 Codex 安全设置里的 `Enable device code authorization for Codex` 已开启；若设备码被禁用，不要反复生成无效设备码。
7. 先完成 Hermes 的 OpenAI Codex OAuth、模型选择和一次本地回复。基础飞书聊天与 Hermes 原生工具只需要该连接，不需要独立 Codex CLI。
8. 将官方 `@openai/codex` CLI 视为可选组件；只有我需要本机 Codex CLI 或 App Server 验证时才安装。安装前征求 npm 全局安装确认，并验证 `codex --version`、`codex app-server --help` 和 `codex login status`。未登录时使用 `codex login --device-auth`，不要复用 Hermes 的设备码。
9. 如果安装了独立 Codex CLI，可临时执行 `/codex-runtime codex_app_server` 和 `/codex-runtime`；只有状态同时显示 `openai_runtime: codex_app_server` 与 `codex CLI: OK <VERSION>` 才算 App Server 验证成功。
10. App Server 验证完成后必须执行 `/codex-runtime auto` 和 `/codex-runtime`，确认 `openai_runtime: auto` 后才能继续飞书配置。若跳过独立 CLI，也要确认 runtime 为 `auto`。
11. 如果 PowerShell 中 `codex --version` 正常，但 Hermes 报 `codex CLI not found`，先判断是否为旧 Hermes/Gateway 进程或 Windows npm `codex.cmd` 解析问题；完整重启后仍失败再按 Skill 的 troubleshooting 做兼容性探测。该问题只影响可选 App Server，不要为了基础飞书链路盲目补丁或反复安装。
12. 飞书优先使用扫码创建/绑定；扫码不可用时再列出所需 App ID、App Secret、机器人和事件配置。
13. 默认采用 WebSocket；私聊选择 DM pairing approval；群聊要求 @机器人，当前版本支持独立群 allowlist 时再启用。首次不知道 Home chat ID 时留空，连接后通过机器人提示的 home 命令设置。
14. 首次私聊若返回配对命令，引导我只在机器人所有者的本机终端执行，不要在回复、截图或日志中复述配对码。
15. lark-cli 是可选的飞书 OpenAPI 扩展，不是基础聊天依赖。`--recommend` 是官方推荐权限预设，不等于最小权限；授权前说明 user-default 可以代表我操作飞书数据并检查实际 scope。仅当我明确要求全部飞书能力时才使用 `--domain all`。
16. 若 Codex 需要本机代理，将代理只写入 Hermes 数据目录的 .env，并为 feishu.cn、larksuite.com 设置 NO_PROXY。写入前先确认，修改后重启 Gateway 并分别验证 OpenAI 与飞书连接。
17. 先用 `hermes gateway run` 前台验证；使用 `/codex-runtime` 确认 `openai_runtime: auto`，再验证飞书入站、Hermes 原生工具、飞书出站，并要求我确认客户端确实收到回复。临时测试文件必须删除。
18. 明确区分聊天中的“确认继续”和真正的 Hermes 工具审批。工具执行时让我点击飞书审批卡片，或在存在待审批操作时发送一条独立的纯文本 `/approve`；不要把 `/approve` 放入代码块或引用回复，不要默认启用 `/yolo`。
19. 只有完整消息闭环成功并再次确认后，才安装后台自启动。说明 Windows 计划任务与 Startup 登录项的差异，并在重新登录或重启后做一次真实消息复验。
20. yt-dlp、Whisper、语音模型等任务依赖不属于基础部署；只有我提出相应任务时才单独检查、说明来源并征求安装、PATH 和模型下载授权。
21. 最终输出实际安装的 Hermes、Codex CLI 和 lark-cli 路径/版本、当前 runtime、配置路径、日志路径、身份状态、启动/停止/重启命令、系统改动、备份、修复和回滚步骤。未安装的可选组件不要报告为失败。
22. 严禁在回复、日志摘录、仓库或报告中泄露邮箱、用户名路径、App Secret、Token、设备码、配对码、Open ID、Chat ID、二维码、WebSocket access_key/ticket 或 `.codex/auth.json`。

开始前请先读取该 Skill 及其 references，并运行只读前置检查脚本。
```
