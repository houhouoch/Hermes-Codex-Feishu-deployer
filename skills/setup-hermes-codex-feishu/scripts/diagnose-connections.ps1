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
$configuredKeys = @()
if (Test-Path -LiteralPath $envPath) {
    $configuredKeys = Get-Content -LiteralPath $envPath |
        Where-Object { $_ -match '^(FEISHU_APP_ID|FEISHU_APP_SECRET|FEISHU_CONNECTION_MODE|HTTPS_PROXY|NO_PROXY)=' } |
        ForEach-Object { ($_ -split '=', 2)[0] }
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
    LarkCli = $larkSummary
    RecentEvents = $events
} | ConvertTo-Json -Depth 6
