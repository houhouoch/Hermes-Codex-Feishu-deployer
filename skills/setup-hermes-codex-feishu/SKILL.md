---
name: setup-hermes-codex-feishu
description: Safely install, configure, diagnose, or migrate Hermes Agent on native Windows with OpenAI Codex ChatGPT OAuth, a Feishu/Lark WebSocket bot, and optional lark-cli user or bot OpenAPI access. Use when a user asks to deploy Hermes with Codex and Feishu, repair device-code login or proxy/gateway failures, bind lark-cli, enable background startup, verify the complete Feishu-to-Codex message path, or produce a redacted installation handoff.
---

# Set up Hermes, Codex, and Feishu

Treat the deployment as four independent connections. Only the first and third are required for basic Feishu chat:

1. Hermes to OpenAI Codex through ChatGPT OAuth.
2. Optional Hermes to standalone Codex CLI verification through `codex_app_server`.
3. Hermes Gateway to the Feishu bot through WebSocket.
4. Optional Codex or another Agent to Feishu OpenAPI through lark-cli.

The steady-state Gateway runtime for this workflow is `auto`. `codex_app_server` is a temporary verification mode, not the default for remote Feishu tool execution. Always restore `auto` after testing the standalone CLI.

Do not declare the system connected until the requested layers are verified separately and the complete message loop succeeds.

## Load the required references

- Read [references/windows-workflow.md](references/windows-workflow.md) before installing or changing configuration.
- Read [references/security.md](references/security.md) before displaying logs, paths, identifiers, QR codes, or authorization output.
- Read [references/troubleshooting.md](references/troubleshooting.md) when any step fails or times out.

## Follow the staged workflow

### 1. Audit without changing state

Run `scripts/check-prerequisites.ps1`. Inspect existing Hermes, standalone Codex CLI, Codex App Server, lark-cli, proxy, Feishu configuration, Gateway state and background startup without printing configuration values.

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

### 4. Optionally install and authenticate the standalone Codex CLI

Explain that Hermes provider OAuth and the standalone Codex CLI are separate layers. Basic Feishu chat and Hermes native tools do not require the standalone executable. Install it only when the user requests local Codex CLI use or App Server verification; `/codex-runtime codex_app_server` requires a runnable `codex` command and a separate Codex login.

After approval for an npm global install, run:

```powershell
npm install -g @openai/codex
Get-Command codex -All
codex --version
codex app-server --help
codex login status
```

If the CLI is not logged in, enable device-code authorization in ChatGPT/Codex security settings and run `codex login --device-auth`. Do not print or persist the device code.

Before generating a device code, have the user confirm the **Enable device code authorization for Codex** toggle shown in the repository README is on. If the authorization page reports that device-code login is disabled, stop and fix the setting instead of repeatedly generating codes.

On Windows, open a new terminal after installation. If `codex --version` succeeds but Hermes reports that `codex` is missing, fully restart the Hermes TUI and Gateway, then rerun the check. If it still fails, follow the Windows launcher compatibility diagnosis in [references/troubleshooting.md](references/troubleshooting.md); do not repeatedly reinstall without checking for a damaged binary, stale process or `.cmd` launcher resolution failure.

### 5. Authenticate Hermes with OpenAI Codex

Explain that this path uses ChatGPT/Codex OAuth, not `OPENAI_API_KEY`.

Run `hermes auth add openai-codex`. Recommend a separate Hermes OAuth session instead of importing an active Codex CLI session. If the authorization page says device-code authorization is disabled, ask the user to enable it in the ChatGPT/Codex security settings, then generate a fresh code.

Never expose or persist a device code outside the live authorization step.

Run `hermes model` and select a model supported by the current ChatGPT account. Do not infer support from a `-pro` suffix or hardcode a model name. Complete one clean local Hermes response before adding the Gateway.

If the optional standalone CLI was installed, enable it temporarily from a fresh local Hermes process:

```text
/codex-runtime codex_app_server
/codex-runtime
```

Require both `openai_runtime: codex_app_server` and `codex CLI: OK <VERSION>`. A successful model response alone does not prove the standalone CLI is active.

After one real App Server response or create/read/delete test, restore the Gateway-safe default and verify it before continuing:

```text
/codex-runtime auto
/codex-runtime
```

Require `openai_runtime: auto`. If the standalone CLI was skipped, still check or set `auto` so a previously persisted value cannot affect the Gateway. Runtime changes evict the cached agent for the next message; use `/new` only when clearing prior conversation context is also desired.

### 6. Configure the Feishu bot

Run `hermes gateway setup`, select Feishu/Lark, and prefer scan-to-create. Show the QR image to the user and wait for confirmation. If scanning is unavailable, list the required App ID, App Secret, bot capability, event permissions and WebSocket configuration without asking the user to paste secrets into chat.

Use secure defaults:

- `websocket` connection mode.
- Direct messages use pairing approval, not allow-all access.
- Group mention required.
- Group allowlist enabled only when the installed Hermes version exposes an independent group allowlist.
- Secret redaction enabled.

If the setup asks for a home chat ID before the user knows it, leave it blank and set it later from the intended Feishu chat. On first contact, the bot may issue a pairing code and an owner-side `hermes pairing approve ...` command. Have the owner run the exact command only in their local terminal; never repeat the code in chat, logs, screenshots, issues, or the handoff. Retry the message after pairing, then use the bot's current home command.

Back up Hermes `.env` before writing credentials. Never print the stored values.

### 7. Install and bind lark-cli when requested

Use the official `npx @larksuite/cli@latest install` path. Bind to Hermes with `lark-cli config bind --source hermes --identity user-default --lang zh_cn` only after explaining that `user-default` can act on behalf of the user.

Explain that lark-cli is not required for the bot chat path. `--recommend` is the vendor's recommended permission preset, not guaranteed least privilege; ask the user to review the displayed scopes. Use `--domain all` only when the user explicitly requests all Feishu capabilities and accepts the broad permission risk.

For Agent authorization, use split flow:

1. Run login with `--no-wait --json`.
2. Convert the returned URL to a PNG using `lark-cli auth qrcode`.
3. Present the authorization URL and QR code only in the private live authorization step, then end the turn. Do not copy them into logs, repository files, summaries, or the final handoff.
4. After the user confirms authorization, personally complete `lark-cli auth login --device-code <DEVICE_CODE>`.
5. Verify with `lark-cli auth status --json --verify` and `lark-cli whoami`.

Do not reuse expired URLs or device codes.

### 8. Configure network routing only when required

If Codex authentication or streaming times out, inspect the actual local proxy and test its port. After approval, add an application-local `HTTPS_PROXY` to Hermes `.env` instead of changing the whole system.

Keep Feishu direct:

```dotenv
HTTPS_PROXY=socks5://127.0.0.1:<LOCAL_PROXY_PORT>
NO_PROXY=feishu.cn,larksuite.com
```

Restart the Gateway after changing `.env`. If Feishu reports missing SOCKS support, verify `NO_PROXY` before installing another dependency.

### 9. Verify in the foreground

Run `hermes gateway run`. Confirm that logs show a real Feishu WebSocket connection without exposing its URL query parameters.

Before the real message-loop test, run `/codex-runtime auto` and `/codex-runtime` from Feishu and require `openai_runtime: auto`. Gateway App Server command and file approvals may fail closed because there is no reliable UI bridge for those Codex-side approval requests; do not use `codex_app_server` as the default remote tool path and do not solve this by enabling `/yolo` by default.

Ask the user to set the chat as home using the command shown by their current bot. Common versions use `/sethome`; some documentation uses `/set-home`.

Ask the user to send a deterministic message such as `你好，请只回复：飞书连接成功`. Verify:

1. Feishu inbound event.
2. Hermes session creation or resume.
3. `/codex-runtime` reports `openai_runtime: auto`.
4. A real Hermes response and native create/read/delete temporary-file test.
5. Feishu outbound send.
6. User confirms the client received the reply.

Delete any temporary verification file before declaring success.

Explain the two approval layers during this test. A conversational “confirm” only approves the proposed plan. The later Hermes tool approval must be accepted through the Feishu approval card or, while a request is actually pending, with a standalone plain-text `/approve`. A code block, quoted reply, or `/approve` sent when nothing is pending does not approve a command.

### 10. Install background startup

Only after foreground success and separate approval, run `hermes gateway install`. On Windows, record whether Hermes installed a Scheduled Task or fell back to the current user's Startup folder. Verify `hermes gateway status` and an actual process.

### 11. Deliver a redacted handoff

Run `scripts/diagnose-connections.ps1`. Report:

- Installed Hermes and any actually installed optional Codex CLI/lark-cli versions and paths.
- Current runtime, which should be `auto` for the Gateway handoff.
- Config and log locations.
- Gateway start, stop, restart, status and uninstall commands.
- Identity type and authorization health without user identifiers.
- Exact system changes and backup paths.
- Known limitations.
- Repair and rollback commands.

Do not claim unperformed runtime verification.
