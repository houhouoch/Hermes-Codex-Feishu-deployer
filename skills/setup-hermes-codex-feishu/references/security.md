# Security rules

- Never publish App Secret, OAuth tokens, refresh tokens, device codes, pairing codes or QR payloads. An authorization URL or QR may be shown only to the intended user in the private live authorization step and must not be repeated in logs, repository files, summaries, screenshots or the final handoff.
- Never print complete Hermes `.env` or Codex/lark-cli authentication files.
- Never publish Open ID, chat ID, email address, local username or personal directory.
- Redact Feishu WebSocket `access_key`, `ticket`, `device_id` and the complete URL.
- Keep authorization QR images and diagnostic reports outside Git.
- Prefer a private bot, DM pairing approval and group mention gating. Enable a separate group allowlist when the installed Hermes version supports it.
- Explain that `user-default` can act as the user within granted scopes.
- Treat lark-cli `--recommend` as a vendor-recommended preset, not guaranteed least privilege. Review the scopes and prefer a narrower domain when practical.
- Keep Hermes tool approvals enabled for remote Feishu use. Do not recommend `/yolo` as the default workaround for approval-routing problems.
- Require confirmation before every external write or high-risk action.
- Back up configuration before editing and store backups outside the repository.

Treat a successful `auth status` as authentication evidence, not message-loop evidence. Treat a running process as process evidence, not Feishu connectivity evidence.
