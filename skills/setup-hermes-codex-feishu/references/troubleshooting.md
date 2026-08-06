# Troubleshooting reference

| Symptom | Likely cause | First action |
|---|---|---|
| `/codex-runtime` says CLI not found | CLI absent, stale process, or Windows `.cmd` launcher resolution | Run CLI checks, restart Hermes/Gateway, then run the Hermes-Python probe |
| `codex --version` returns EBUSY/EFTYPE/invalid application | Interrupted or concurrent npm installs damaged the native binary | Stop the matching orphan install, then cleanly reinstall after approval |
| Runtime configured but CLI unavailable | Config persisted while the active process cannot resolve Codex | Start a fresh process; do not treat the config value as runtime proof |
| Device authorization cannot continue | Device-code authorization disabled | Enable it in Codex security settings and create a fresh code |
| Token exchange TLS timeout | Auth endpoint unreachable | Test network and current proxy |
| Codex first-byte/SSE timeout | Gateway lacks proxy | Add application-local proxy after approval and restart |
| Feishu missing SOCKS support | Feishu inherited SOCKS proxy | Add `NO_PROXY=feishu.cn,larksuite.com` |
| Model unsupported HTTP 400 | Model unavailable for ChatGPT OAuth | Select another current model with `hermes model` |
| No home channel | No default delivery chat | Use the command shown by the bot (`/sethome` in tested versions) |
| Gateway stale state | Process exited uncleanly | Stop, start and check status |
| Bot offline after login/reboot | Background startup absent | Install after approval and verify actual install type |
| lark-cli needs refresh | User access token expired | Let the next API call refresh; reauthorize if refresh fails |
| Inbound exists but no reply | Provider, allowlist or outbound failure | Inspect the three event stages separately |
| Feishu command says user declined | Gateway left on `codex_app_server`, no pending Hermes approval, or `/approve` was quoted | Switch to `auto`, retry once, then approve the actual pending Hermes tool request |
| Checks say installed tools are not runnable | Windows PowerShell pipeline exit-code behavior, stale PATH, or npm `.ps1` selected before `.cmd` | Use the repository's current scripts and enumerate runnable command candidates |

Do not install random dependencies before establishing which connection failed. In particular, keep Feishu direct before adding SOCKS support to its SDK.

## Windows Codex launcher diagnosis

Run the public CLI checks first:

```powershell
Get-Command codex -All
codex --version
codex app-server --help
codex login status
```

Then test the exact Python path Hermes uses:

```powershell
$hermesPython = Join-Path $env:LOCALAPPDATA 'hermes\hermes-agent\venv\Scripts\python.exe'
& $hermesPython -c "from agent.transports.codex_app_server import check_codex_binary; print(check_codex_binary())"
```

If the CLI checks pass but the Hermes probe fails after a full restart, inspect the installed transport. A Windows-compatible build resolves both the version probe and App Server spawn through `hermes_cli._subprocess_compat.resolve_node_command`; a bare `subprocess` invocation of `codex` can miss npm's `codex.cmd` or hit an inaccessible WindowsApps binary.

Prefer a stable Hermes update containing the fix. Modifying installed Hermes source is a last-resort compatibility patch: require explicit approval, create a backup, change only the two command-construction sites, run the transport/runtime-switch tests, show the targeted diff and warn that an update may overwrite it.

This launcher issue affects the optional App Server path. It does not justify patching Hermes merely to use the standard Feishu `auto` runtime.

## Feishu tool request reports “user declined”

Check the runtime first:

```text
/codex-runtime
```

If it reports `codex_app_server`, switch back:

```text
/codex-runtime auto
/codex-runtime
```

Current Gateway contexts may have no UI bridge for Codex App Server command or file approval requests, so those requests fail closed by default. This is not necessarily a Windows permission popup or a failed download command.

Retry the task once in `auto`. When Hermes creates a real pending tool approval, accept the Feishu approval card or send `/approve` as a standalone plain-text message. A quoted reply, code block, ordinary “确认”, or `/approve` sent before any request is pending does not approve the tool call. Keep manual approvals enabled; do not make `/yolo` the default fix.
