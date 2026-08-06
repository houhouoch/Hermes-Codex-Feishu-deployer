# Security rules

- Never output App Secret, OAuth tokens, refresh tokens, device codes or QR payloads.
- Never print complete Hermes `.env` or Codex/lark-cli authentication files.
- Never publish Open ID, chat ID, email address, local username or personal directory.
- Redact Feishu WebSocket `access_key`, `ticket`, `device_id` and the complete URL.
- Keep authorization QR images and diagnostic reports outside Git.
- Prefer a private bot, user allowlist, group allowlist and mention gating.
- Explain that `user-default` can act as the user within granted scopes.
- Default to recommended or domain-scoped lark-cli permissions.
- Require confirmation before every external write or high-risk action.
- Back up configuration before editing and store backups outside the repository.

Treat a successful `auth status` as authentication evidence, not message-loop evidence. Treat a running process as process evidence, not Feishu connectivity evidence.
