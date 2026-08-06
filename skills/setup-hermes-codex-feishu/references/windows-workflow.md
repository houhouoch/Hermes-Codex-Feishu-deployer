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
2. Verify Feishu bot WebSocket.
3. Verify lark-cli identities.
4. Verify a real Feishu message loop.
5. Install background startup.
6. Verify status after service installation.
