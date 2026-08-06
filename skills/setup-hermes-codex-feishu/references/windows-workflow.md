# Windows workflow reference

## Official installation

Hermes native Windows defaults to `%LOCALAPPDATA%\hermes`. The official installer is:

```powershell
$installer = Join-Path $env:TEMP 'hermes-install.ps1'
Invoke-WebRequest 'https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.ps1' -OutFile $installer
Get-FileHash $installer -Algorithm SHA256
& $installer
```

Use `-Tag` or `-Commit` only when the user requests a fixed version. The installer can provision its own Python, Node.js, ripgrep and ffmpeg. Git is the primary prerequisite.

## Expected paths

Resolve paths from environment variables instead of embedding a username:

```powershell
$hermesHome = Join-Path $env:LOCALAPPDATA 'hermes'
$hermesCode = Join-Path $hermesHome 'hermes-agent'
$hermesEnv = Join-Path $hermesHome '.env'
$hermesConfig = Join-Path $hermesHome 'config.yaml'
$codexHome = Join-Path $env:USERPROFILE '.codex'
```

Do not assume Linux `~/.hermes` paths on native Windows.

## Core commands

```powershell
hermes --version
hermes doctor
hermes auth add openai-codex
hermes model
hermes gateway setup
hermes gateway run
hermes gateway install
hermes gateway status
hermes gateway start
hermes gateway stop
hermes gateway restart
hermes gateway uninstall
```

## Standalone Codex CLI commands

Install only after approval for an npm global install:

```powershell
npm install -g @openai/codex
Get-Command codex -All
codex --version
codex app-server --help
codex login status
```

If login is required, enable device-code authorization in the ChatGPT/Codex security settings and run:

```powershell
codex login --device-auth
```

Then start a fresh Hermes process and enable the runtime:

```text
/codex-runtime codex_app_server
/codex-runtime
```

Expected status:

```text
openai_runtime: codex_app_server
codex CLI: OK <VERSION>
```

Native Windows compatibility probe, which uses Hermes' own Python and command-resolution path:

```powershell
$hermesPython = Join-Path $env:LOCALAPPDATA 'hermes\hermes-agent\venv\Scripts\python.exe'
& $hermesPython -c "from agent.transports.codex_app_server import check_codex_binary; print(check_codex_binary())"
```

The expected result begins with `(True, ...)`. If PowerShell can run Codex but this probe fails, follow the launcher-resolution procedure in `references/troubleshooting.md` before reinstalling again.

## lark-cli commands

```powershell
npx @larksuite/cli@latest install
lark-cli --version
lark-cli config bind --source hermes --identity user-default --lang zh_cn
lark-cli auth login --recommend
lark-cli auth login --domain all --no-wait --json
lark-cli auth login --device-code <DEVICE_CODE>
lark-cli auth status --json --verify
lark-cli whoami
```

Use `--domain all` only after explicit approval.

## Verification order

1. Verify local Hermes chat.
2. Verify `codex --version`, `codex app-server --help` and `codex login status`.
3. Verify `/codex-runtime` reports `codex_app_server` and CLI `OK`.
4. Verify a real App Server response or temporary create/read/delete file operation.
5. Verify Feishu bot WebSocket.
6. Verify lark-cli identities.
7. Verify a real Feishu message loop.
8. Install background startup.
9. Verify status after service installation.
