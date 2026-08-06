[CmdletBinding()]
param(
    [int] $LogTail = 500
)

$ErrorActionPreference = 'SilentlyContinue'
$hermesHome = Join-Path $env:LOCALAPPDATA 'hermes'
$agentLog = Join-Path $hermesHome 'logs\agent.log'

function Invoke-SafeText {
    param([scriptblock] $Command)
    try {
        (& $Command 2>&1 | Out-String).Trim()
    } catch {
        ''
    }
}

$hermesVersion = Invoke-SafeText { hermes --version }
$gatewayStatus = Invoke-SafeText { hermes gateway status }
$codexSummary = [ordered]@{
    Available = $false
    VersionDetected = $false
    AppServerAvailable = $false
    LoggedIn = $false
    HermesRuntimeConfigured = $false
    HermesRuntimeCanLaunchCli = $false
}

$codexCommand = Get-Command codex -ErrorAction SilentlyContinue
if ($codexCommand) {
    $codexSummary.Available = $true
    $codexVersion = Invoke-SafeText { & $codexCommand.Source --version }
    $codexSummary.VersionDetected = [bool]$codexVersion
    $appServerHelp = Invoke-SafeText { & $codexCommand.Source app-server --help }
    $codexSummary.AppServerAvailable = $appServerHelp -match 'Codex App Server|Usage: codex app-server'
    $loginStatus = Invoke-SafeText { & $codexCommand.Source login status }
    $codexSummary.LoggedIn = $loginStatus -match 'Logged in'
}
$larkSummary = [ordered]@{
    Available = $false
    Verified = $false
    Brand = $null
    DefaultIdentity = $null
    BotReady = $false
    UserReady = $false
    UserTokenStatus = $null
    ScopeCount = 0
}

if (Get-Command lark-cli -ErrorAction SilentlyContinue) {
    $larkSummary.Available = $true
    $env:LARKSUITE_CLI_NO_UPDATE_NOTIFIER = '1'
    $env:LARKSUITE_CLI_NO_SKILLS_NOTIFIER = '1'
    $raw = Invoke-SafeText { lark-cli auth status --json --verify }
    try {
        $status = $raw | ConvertFrom-Json
        $larkSummary.Verified = [bool]$status.verified
        $larkSummary.Brand = $status.brand
        $larkSummary.DefaultIdentity = $status.defaultAs
        $larkSummary.BotReady = [bool]$status.identities.bot.available
        $larkSummary.UserReady = [bool]$status.identities.user.available
        $larkSummary.UserTokenStatus = $status.identities.user.tokenStatus
        if ($status.identities.user.scope) {
            $larkSummary.ScopeCount = @($status.identities.user.scope -split '\s+' | Where-Object { $_ }).Count
        }
    } catch {
        # Keep the redacted default summary; never echo raw auth output.
    }
}

$events = [ordered]@{
    FeishuWebSocketConnected = 0
    FeishuInbound = 0
    CodexApiSuccess = 0
    FeishuOutbound = 0
    ProviderTimeout = 0
    LastEventAt = $null
}

if (Test-Path -LiteralPath $agentLog) {
    $lines = Get-Content -LiteralPath $agentLog -Tail $LogTail
    $events.FeishuWebSocketConnected = @($lines | Where-Object { $_ -match 'Feishu.*Connected in websocket|feishu connected' }).Count
    $events.FeishuInbound = @($lines | Where-Object { $_ -match 'Inbound dm message received|inbound message: platform=feishu' }).Count
    $events.CodexApiSuccess = @($lines | Where-Object { $_ -match 'API call #[0-9]+: model=.*provider=openai-codex' }).Count
    $events.FeishuOutbound = @($lines | Where-Object { $_ -match '\[Feishu\] Sending response' }).Count
    $events.ProviderTimeout = @($lines | Where-Object { $_ -match 'Request timed out|no SSE events|No first byte from provider' }).Count
    $lastTimestamp = $lines | Select-String -Pattern '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}' | Select-Object -Last 1
    if ($lastTimestamp) {
        $events.LastEventAt = $lastTimestamp.Matches[0].Value
    }
}

$proxyListening = $null
$envPath = Join-Path $hermesHome '.env'
$configPath = Join-Path $hermesHome 'config.yaml'
$configuredKeys = @()
if (Test-Path -LiteralPath $envPath) {
    $configuredKeys = Get-Content -LiteralPath $envPath |
        Where-Object { $_ -match '^(FEISHU_APP_ID|FEISHU_APP_SECRET|FEISHU_CONNECTION_MODE|HTTPS_PROXY|NO_PROXY)=' } |
        ForEach-Object { ($_ -split '=', 2)[0] }
}

if (Test-Path -LiteralPath $configPath) {
    $codexSummary.HermesRuntimeConfigured = [bool](Select-String -LiteralPath $configPath -Pattern '^\s*openai_runtime:\s*codex_app_server\s*$' -Quiet)
}

$hermesPython = Join-Path $hermesHome 'hermes-agent\venv\Scripts\python.exe'
if (Test-Path -LiteralPath $hermesPython) {
    $probe = Invoke-SafeText {
        & $hermesPython -c 'from agent.transports.codex_app_server import check_codex_binary; print(check_codex_binary())'
    }
    $codexSummary.HermesRuntimeCanLaunchCli = $probe -match '^\(True,'
}

[pscustomobject]@{
    GeneratedAt = (Get-Date).ToString('s')
    Hermes = [ordered]@{
        VersionDetected = [bool]$hermesVersion
        GatewayRunning = $gatewayStatus -match 'running'
        BackgroundStartupInstalled = $gatewayStatus -match 'login item installed|Scheduled Task|service.*installed'
        DataDirectoryExists = Test-Path -LiteralPath $hermesHome
        ConfiguredKeys = @($configuredKeys)
    }
    CodexCli = $codexSummary
    LarkCli = $larkSummary
    RecentEvents = $events
} | ConvertTo-Json -Depth 6
