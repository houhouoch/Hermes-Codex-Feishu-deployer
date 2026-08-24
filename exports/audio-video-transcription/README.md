# 音视频转录 Agent 移植包

这是 `audio-video-transcription` Hermes Profile 的安全、可公开保存版本。快照采集于 2026-08-24，当前运行环境为 Hermes Agent v0.20.0（2026.8.3）。

## 当前真实状态

- Profile 名：`audio-video-transcription`
- 显示职责：音视频转录 Agent
- 模型：`gpt-5.6-sol`
- Provider：`openai-codex`
- 飞书连接：WebSocket
- 私聊：配对审批
- 群聊：开放群策略，但必须 `@` 机器人
- 会话：群聊按用户隔离
- 可编辑身份提示词：`SOUL.md`
- 媒体处理工作流：Hermes 内置 `media-transcription` skill

重要：当前 `SOUL.md` 仍是 Hermes 默认通用助手提示词。此前只完成了 Profile 隔离、飞书 Bot 和消息链路，没有写入专用的角色能力、执行规则或产物格式。专用规则需要后续补充。

## 包内文件

- `SOUL.md`：当前实际身份提示词，原样保存。
- `profile.yaml`：当前 Profile 描述。
- `config.portable.yaml`：从当前配置中提取的可移植核心配置，不含聊天 ID。
- `feishu.env.example`：飞书环境变量模板，不含任何密钥或个人 ID。
- `CURRENT-WORKFLOW.md`：当前媒体处理行为、能力边界和缺口。
- `SCRIPTS.md`：本机使用的包装器、Gateway 和自启动脚本说明。
- `scripts/bootstrap-windows.ps1`：在另一台 Windows 机器上创建干净 Profile 的辅助脚本。

## 推荐迁移方式

1. 在目标机器安装 Hermes Agent，尽量先使用与快照一致的 v0.20.0。
2. 运行：

   ```powershell
   pwsh -File .\scripts\bootstrap-windows.ps1
   ```

3. 在目标 Profile 内单独完成模型登录。当前使用 ChatGPT/Codex OAuth，不能靠复制配置文件迁移：

   ```powershell
   audio-video-transcription auth add openai-codex
   audio-video-transcription model
   ```

4. 创建新的飞书 Bot，或在交互向导中输入已有 Bot 的 App ID/App Secret：

   ```powershell
   audio-video-transcription gateway setup
   ```

5. 启动并验证 Gateway：

   ```powershell
   audio-video-transcription gateway install --start-now --start-on-login
   audio-video-transcription gateway status --deep
   ```

6. 第一次私聊收到配对码后，在目标 Profile 内批准：

   ```powershell
   audio-video-transcription pairing approve feishu <PAIRING_CODE>
   ```

7. 分别重发一条私聊消息和一条群聊 `@` 消息，确认日志出现 `inbound message`、`response ready` 和 Feishu send。

## 不应直接迁移的内容

以下内容包含凭据、用户身份、会话内容或仅对当前机器有效的进程状态，本包有意排除：

- `.env`
- `auth.json`
- `platforms/pairing/*.json`
- `sessions/`、`memories/`、`logs/`
- `state.db*`
- `gateway.pid`、`gateway.lock`、`gateway_state.json`
- `gateway-service/*.cmd`、`gateway-service/*.vbs`
- Windows Startup 文件夹中的启动脚本

Hermes 自带的 `hermes profile export` 会排除 `.env` 和 `auth.json`，但当前实现仍会复制其他 Profile 状态，包括配对、会话和数据库等。因此不要把原始导出包直接公开分发；此处使用的是人工筛选后的安全包。

## 当前依赖检查结果

- `lark-oapi 1.6.8`：已安装，用于飞书 WebSocket/API。
- `openai-whisper 20250625`：已安装，可供 `media-transcription` skill 运行 `python -m whisper`。
- `faster-whisper`：当前未安装，所以 Gateway 的本地自动 STT 后端并未就绪。
- `ffmpeg` / `ffprobe`：已安装。
- `yt-dlp`：本机 PATH 中可找到，但来自另一个虚拟环境；迁移时应在目标运行环境重新安装并验证。

目标机器应使用实际执行转录的 Python 解释器验证依赖，不能只检查裸 `pip` 或另一个虚拟环境。
