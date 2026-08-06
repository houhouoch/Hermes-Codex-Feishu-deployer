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

## Optional standalone Codex CLI commands

The standalone CLI is not required for Hermes `openai-codex` provider access or the default `auto` runtime. Install it only for direct local Codex use or an explicit App Server verification.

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

After the local App Server smoke test, always restore and verify the Gateway default:

```text
/codex-runtime auto
/codex-runtime
```

The expected steady-state value is `openai_runtime: auto`. The Gateway can then use Hermes' native tool approvals. Do not leave `codex_app_server` persisted for the Feishu message-loop test.

Native Windows compatibility probe, which uses Hermes' own Python and command-resolution path:

```powershell
$hermesPython = Join-Path $env:LOCALAPPDATA 'hermes\hermes-agent\venv\Scripts\python.exe'
& $hermesPython -c "from agent.transports.codex_app_server import check_codex_binary; print(check_codex_binary())"
```

The expected result begins with `(True, ...)`. If PowerShell can run Codex but this probe fails, follow the launcher-resolution procedure in `references/troubleshooting.md` before reinstalling again.

## Optional lark-cli commands

lark-cli is not required for basic bot chat. Install it only when the user wants Feishu OpenAPI access. `--recommend` is a recommended preset rather than a least-privilege guarantee; review the actual scopes before authorization.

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
2. If requested, verify `codex --version`, `codex app-server --help` and `codex login status`.
3. If requested, temporarily verify `/codex-runtime` reports `codex_app_server` and CLI `OK`, then run a local App Server smoke test.
4. Restore `/codex-runtime auto` and verify the value.
5. Verify Feishu bot WebSocket, DM pairing and home chat setup.
6. Verify a real Feishu message loop and a Hermes native tool approval.
7. If requested, verify lark-cli identities and reviewed scopes.
8. Install background startup after separate approval.
9. Verify status and a real message after sign-in or reboot.

## Windows command resolution

PowerShell may resolve npm launchers such as `codex.ps1` before `codex.cmd`. A restrictive execution policy can block the `.ps1` even though the `.cmd` is valid. Read-only checks should enumerate all candidates and prefer a runnable `.cmd` or `.exe`; do not conclude that the package is broken from the first `Get-Command` result.

Hermes may be installed even when a long-running desktop process has a stale PATH. Fall back to the standard native path for diagnosis:

```powershell
$hermesExe = Join-Path $env:LOCALAPPDATA 'hermes\hermes-agent\venv\Scripts\hermes.exe'
& $hermesExe --version
```

Do not add or change PATH during a read-only audit. Ask the user to open a new terminal or restart the desktop client first.
