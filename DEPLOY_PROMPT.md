# 可复制给 Codex 或其他 Agent 的部署提示词

```text
请使用仓库中的 setup-hermes-codex-feishu Skill，在 Windows 10/11 上部署并验证 Hermes Agent、OpenAI Codex 和飞书。

执行要求：
1. 严格分阶段执行，一次只推进当前阶段。
2. 安装前只读检查 Git、PowerShell、Hermes、Node/npm、lark-cli、代理端口和现有配置；不要输出任何凭据值。
3. 缺少依赖时先说明缺少什么、用途、下载来源和系统改动。
4. 默认使用官方最新稳定版；只有我明确指定版本时才固定版本。
5. 下载文件、全局安装、修改 PATH、修改 .env、写入系统或用户启动目录、安装/启动后台服务前，必须先征得我的明确确认。
6. OpenAI Codex 使用 ChatGPT/Codex OAuth 设备码授权，不要将它误称为 OpenAI API Key。若设备码被禁用，引导我在 Codex 安全设置中开启设备代码授权。
7. Hermes 与 Codex 本地对话成功后，才继续飞书配置。
8. 飞书优先使用扫码创建/绑定；扫码不可用时再列出所需 App ID、App Secret、机器人和事件配置。
9. 默认采用 WebSocket、用户 allowlist、群聊 allowlist 和必须 @机器人。
10. lark-cli 默认使用 --recommend 最小化权限；仅当我明确要求全部飞书能力时，才使用 --domain all，并说明 user-default 可以代表我操作飞书数据。
11. 若 Codex 需要本机代理，将代理只写入 Hermes 数据目录的 .env，并为 feishu.cn、larksuite.com 设置 NO_PROXY。写入前先确认。
12. 先用 hermes gateway run 前台验证；只有完整消息闭环成功并再次确认后，才安装后台自启动。
13. 使用飞书消息验证入站、Codex 模型响应、飞书出站三个日志事件，并要求我确认客户端确实收到回复。
14. 最终输出安装路径、配置路径、日志路径、版本、身份状态、启动/停止/重启命令、系统改动、备份、修复和回滚步骤。
15. 严禁在回复、日志摘录、仓库或报告中泄露邮箱、用户名路径、App Secret、Token、设备码、Open ID、Chat ID、二维码、WebSocket access_key/ticket。

开始前请先读取该 Skill 及其 references，并运行只读前置检查脚本。
```
