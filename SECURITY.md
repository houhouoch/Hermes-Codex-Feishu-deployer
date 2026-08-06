# Security Policy

## Never commit credentials

Do not commit Hermes `.env`, Codex authentication files such as `.codex/auth.json`, lark-cli configuration, Feishu App Secret, access/refresh tokens, Open IDs, chat IDs, device codes, QR images, session databases, gateway state, or raw logs.

Raw Hermes logs can contain temporary Feishu WebSocket query parameters such as `access_key` and `ticket`. Share only reports produced by the repository's redacted diagnostic script.

## Permission model

Hermes bot permissions and lark-cli user permissions are separate. `user-default` with all business domains can act on behalf of the signed-in user across messages, documents, calendar, tasks, mail, Drive and other services. Prefer recommended or domain-scoped authorization. Keep the bot private and use allowlists.

## Reporting a vulnerability

Open a GitHub security advisory or contact the repository owner privately. Do not place credentials, tokens, unredacted logs or personal identifiers in a public issue.
