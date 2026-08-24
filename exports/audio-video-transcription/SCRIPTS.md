# 当前使用的脚本与命令

## 1. Profile 命令包装器

本机路径：

```text
%USERPROFILE%\.local\bin\audio-video-transcription.bat
```

内容：

```bat
@echo off
hermes -p audio-video-transcription %*
```

它只是把所有 Hermes 命令固定路由到独立 Profile。应由 `hermes profile create` 在目标机器重新生成，不要复制绝对路径。

## 2. Gateway CMD

本机路径：

```text
%LOCALAPPDATA%\hermes\profiles\audio-video-transcription\gateway-service\Hermes_Gateway_audio-video-transcription.cmd
```

作用：设置 `HERMES_HOME`、UTF-8、虚拟环境和 `PYTHONPATH`，再运行：

```text
python -m hermes_cli.main --profile audio-video-transcription gateway run
```

文件内包含当前用户名、Hermes 安装目录和 Python 绝对路径，不能直接移到另一台机器。

## 3. Gateway 隐藏窗口 VBS

Profile 的 `gateway-service` 下还有同名 `.vbs`。它通过 `WScript.Shell` 设置相同环境，使用隐藏窗口启动 Hermes Python Gateway，避免登录时出现控制台窗口。

## 4. Windows 登录启动 VBS

本机路径：

```text
%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Hermes_Gateway_audio-video-transcription.vbs
```

它只是转调 Profile 内的 Gateway VBS。当前机器因为没有使用管理员提权创建计划任务，所以 Hermes 使用了 Startup 文件夹回退方案。

以上 Gateway 脚本都应在目标机器运行以下命令重新生成：

```powershell
audio-video-transcription gateway install --start-now --start-on-login
```

## 5. 创建与接通时使用的核心命令

```powershell
hermes profile create audio-video-transcription --clone --description "音视频转录 Agent：专用于音频和视频内容转录、整理与后续处理；具体角色能力、执行规则和工具配置待用户补充。"
audio-video-transcription gateway setup
audio-video-transcription gateway start
audio-video-transcription gateway status --deep
audio-video-transcription pairing approve feishu <PAIRING_CODE>
```

原机器使用 `--clone` 是为了快速继承默认 Profile 的模型、`.env`、`SOUL.md` 和 skills。跨机器迁移不建议盲目使用 `--clone`，因为它会把目标机器默认 Profile 的环境变量一并复制。随包的 bootstrap 脚本会创建干净 Profile，再写入经过筛选的配置。

## 6. 验证时使用的检查

- `hermes gateway list`：确认默认和独立 Profile 的 Gateway 没有混淆。
- `audio-video-transcription gateway status --deep`：确认 PID、锁和 `gateway_state=running`。
- Gateway 日志：确认 `Connected in websocket mode (feishu)`。
- `audio-video-transcription pairing list`：确认私聊配对。
- 飞书 `/open-apis/im/v1/chats`：确认 Bot 已加入目标群。
- 入站日志链：`inbound message` → `response ready` → Feishu send。

## 7. Hermes 源码入口

这些不是单独部署脚本，而是行为来源：

- `agent/prompt_builder.py::load_soul_md`：从 `HERMES_HOME/SOUL.md` 加载身份提示词。
- `agent/system_prompt.py::build_system_prompt`：组装完整系统提示词。
- `plugins/platforms/feishu/adapter.py`：飞书 WebSocket、媒体下载、群聊 `@` 判断和消息发送。
- `gateway/run.py::_prepare_inbound_message_text`：把语音、音频、视频和其他附件转换为 Agent 可处理的上下文。
- `gateway/run.py::_enrich_message_with_transcription`：自动语音 STT。
- `hermes_cli/gateway_windows.py`：生成 Windows CMD/VBS/Startup 脚本。
- `hermes_cli/profiles.py::export_profile`：Profile 导出；只明确排除 `.env` 和 `auth.json`。
