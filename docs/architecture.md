# 架构与安全边界

## 连接关系

```text
                        ChatGPT/Codex OAuth
飞书客户端 <-> 飞书平台 <-> Hermes Gateway <-> OpenAI Codex
                         │
                         ├─ 配置和凭据：Hermes 数据目录
                         └─ 会话、日志、定时任务

Codex / Agent <-> lark-cli <-> 飞书 OpenAPI
```

Hermes 飞书机器人与 lark-cli 是两套独立但可复用同一飞书应用配置的能力：

- Hermes Gateway 使用机器人身份接收和发送聊天消息。
- lark-cli 可以使用机器人身份，也可以经 OAuth 使用用户身份访问用户资源。
- 机器人连接成功不等于用户 OAuth 已授权。
- 用户 OAuth 成功也不等于 Hermes Gateway 正在运行。

## 凭据分类

| 凭据 | 用途 | 是否可提交 |
|---|---|---|
| ChatGPT/Codex OAuth | Hermes 调用 Codex 模型 | 否 |
| Feishu App ID | 标识飞书应用 | 不建议 |
| Feishu App Secret | 机器人应用认证 | 绝对禁止 |
| lark-cli 用户 Token | 代表用户调用飞书 OpenAPI | 绝对禁止 |
| 设备码和二维码 | 临时授权 | 绝对禁止 |
| Open ID / Chat ID | 用户和会话标识 | 禁止公开 |

## 默认安全策略

1. 使用应用级 `.env`，避免系统级环境变量扩散凭据。
2. 默认限制允许使用机器人的用户。
3. 群聊默认要求 @机器人。
4. lark-cli 默认使用推荐权限，而不是全部业务域。
5. 外部写入或高风险操作继续要求用户确认。
6. 只发布脱敏诊断报告，不发布原始日志。

## 成功定义

完整连接不是某一条 `status=ready`，而是可观测的事件链：

```text
Feishu inbound
  -> Hermes session
  -> Codex response
  -> Feishu outbound
  -> 用户客户端收到回复
```

只有五个环节全部成立，才能声明端到端成功。
