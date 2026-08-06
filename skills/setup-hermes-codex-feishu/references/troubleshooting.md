# Troubleshooting reference

| Symptom | Likely cause | First action |
|---|---|---|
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

Do not install random dependencies before establishing which connection failed. In particular, keep Feishu direct before adding SOCKS support to its SDK.
