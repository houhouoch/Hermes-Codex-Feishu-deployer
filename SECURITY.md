# Security Policy

## Never commit credentials

Do not commit Hermes `.env`, Codex authentication files such as `.codex/auth.json`, lark-cli configuration, Feishu App Secret, access/refresh tokens, Open IDs, chat IDs, device codes, QR images, session databases, gateway state, or raw logs.

Raw Hermes logs can contain temporary Feishu WebSocket query parameters such as `access_key` and `ticket`. Share only reports produced by the repository's redacted diagnostic script.

## Permission model

Hermes bot permissions and lark-cli user permissions are separate. `user-default` with all business domains can act on behalf of the signed-in user across messages, documents, calendar, tasks, mail, Drive and other services. The `--recommend` preset can still request many scopes and is not guaranteed least privilege; review the actual authorization page and prefer a narrower domain when practical. Keep the bot private, use DM pairing approval, require group mentions, and enable a separate group allowlist when the installed Hermes version supports it.

Keep the Gateway on `/codex-runtime auto` for remote tool use so Hermes can surface its normal approval flow. Do not use `/yolo` as a default workaround for approval-routing failures. Authorization URLs, QR codes, device codes and pairing codes may be shown only to the intended user during the live private step and must never be committed, logged, quoted in a public issue or repeated in a final handoff.

## Reporting a vulnerability

Open a GitHub security advisory or contact the repository owner privately. Do not place credentials, tokens, unredacted logs or personal identifiers in a public issue.
