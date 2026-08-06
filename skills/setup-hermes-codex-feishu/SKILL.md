---
name: setup-hermes-codex-feishu
description: Safely install, configure, diagnose, or migrate Hermes Agent on native Windows with OpenAI Codex ChatGPT OAuth, a Feishu/Lark WebSocket bot, and optional lark-cli user or bot OpenAPI access. Use when a user asks to deploy Hermes with Codex and Feishu, repair device-code login or proxy/gateway failures, bind lark-cli, enable background startup, verify the complete Feishu-to-Codex message path, or produce a redacted installation handoff.
---

# Set up Hermes, Codex, and Feishu

Treat the deployment as three independent connections:

1. Hermes to OpenAI Codex through ChatGPT OAuth.
2. Hermes Gateway to the Feishu bot through WebSocket.
3. Codex or another Agent to Feishu OpenAPI through lark-cli.

Do not declare the system connected until the requested layers are verified separately and the complete message loop succeeds.

## Load the required references

- Read [references/windows-workflow.md](references/windows-workflow.md) before installing or changing configuration.
- Read [references/security.md](references/security.md) before displaying logs, paths, identifiers, QR codes, or authorization output.
- Read [references/troubleshooting.md](references/troubleshooting.md) when any step fails or times out.

## Follow the staged workflow

### 1. Audit without changing state

Run `scripts/check-prerequisites.ps1`. Inspect existing Hermes, Codex, lark-cli, proxy, Feishu configuration, Gateway state and background startup without printing configuration values.

Report missing requirements and the proposed changes. Do not install, download, write credentials, change PATH or environment variables, or start a service during this stage.

### 2. Establish approval boundaries

Obtain explicit approval immediately before each materially different mutation:

- Downloading or installing software.
- Modifying user PATH or Hermes `.env`.
- Writing Feishu or Codex credentials.
- Installing or starting background startup.
- Requesting broad lark-cli user permissions.

Do not treat approval for one category as approval for every later category.

### 3. Install or update Hermes

Use the official stable Windows installer unless the user requests a tag or commit. Display the source URL and intended paths before download. Prefer downloading the installer to a temporary file, showing its hash, then executing it after approval.

Verify `Get-Command hermes`, `hermes --version`, and `hermes doctor`. Open a new terminal if User PATH was changed.

### 4. Authenticate OpenAI Codex

Explain that this path uses ChatGPT/Codex OAuth, not `OPENAI_API_KEY`.

Run `hermes auth add openai-codex`. Recommend a separate Hermes OAuth session instead of importing an active Codex CLI session. If the authorization page says device-code authorization is disabled, ask the user to enable it in the ChatGPT/Codex security settings, then generate a fresh code.

Never expose or persist a device code outside the live authorization step.

Run `hermes model` and select a model supported by the current ChatGPT account. Do not infer support from a `-pro` suffix or hardcode a model name. Complete one clean local Hermes response before adding the Gateway.

### 5. Configure the Feishu bot

Run `hermes gateway setup`, select Feishu/Lark, and prefer scan-to-create. Show the QR image to the user and wait for confirmation. If scanning is unavailable, list the required App ID, App Secret, bot capability, event permissions and WebSocket configuration without asking the user to paste secrets into chat.

Use secure defaults:

- `websocket` connection mode.
- User allowlist enabled.
- Group allowlist enabled.
- Group mention required.
- Secret redaction enabled.

Back up Hermes `.env` before writing credentials. Never print the stored values.

### 6. Install and bind lark-cli when requested

Use the official `npx @larksuite/cli@latest install` path. Bind to Hermes with `lark-cli config bind --source hermes --identity user-default --lang zh_cn` only after explaining that `user-default` can act on behalf of the user.

Default to `lark-cli auth login --recommend`. Use `--domain all` only when the user explicitly requests all Feishu capabilities and accepts the broad permission risk.

For Agent authorization, use split flow:

1. Run login with `--no-wait --json`.
2. Convert the returned URL to a PNG using `lark-cli auth qrcode`.
3. Show the exact URL and QR code, then end the turn.
4. After the user confirms authorization, personally complete `lark-cli auth login --device-code <DEVICE_CODE>`.
5. Verify with `lark-cli auth status --json --verify` and `lark-cli whoami`.

Do not reuse expired URLs or device codes.

### 7. Configure network routing only when required

If Codex authentication or streaming times out, inspect the actual local proxy and test its port. After approval, add an application-local `HTTPS_PROXY` to Hermes `.env` instead of changing the whole system.

Keep Feishu direct:

```dotenv
HTTPS_PROXY=socks5://127.0.0.1:<LOCAL_PROXY_PORT>
NO_PROXY=feishu.cn,larksuite.com
```

Restart the Gateway after changing `.env`. If Feishu reports missing SOCKS support, verify `NO_PROXY` before installing another dependency.

### 8. Verify in the foreground

Run `hermes gateway run`. Confirm that logs show a real Feishu WebSocket connection without exposing its URL query parameters.

Ask the user to set the chat as home using the command shown by their current bot. Common versions use `/sethome`; some documentation uses `/set-home`.

Ask the user to send a deterministic message such as `你好，请只回复：飞书连接成功`. Verify:

1. Feishu inbound event.
2. Hermes session creation or resume.
3. Successful Codex API response.
4. Feishu outbound send.
5. User confirms the client received the reply.

### 9. Install background startup

Only after foreground success and separate approval, run `hermes gateway install`. On Windows, record whether Hermes installed a Scheduled Task or fell back to the current user's Startup folder. Verify `hermes gateway status` and an actual process.

### 10. Deliver a redacted handoff

Run `scripts/diagnose-connections.ps1`. Report:

- Installed versions and paths.
- Config and log locations.
- Gateway start, stop, restart, status and uninstall commands.
- Identity type and authorization health without user identifiers.
- Exact system changes and backup paths.
- Known limitations.
- Repair and rollback commands.

Do not claim unperformed runtime verification.
