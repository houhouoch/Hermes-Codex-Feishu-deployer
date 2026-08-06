[CmdletBinding()]
param(
    [int] $LogTail = 500
)

$ErrorActionPreference = 'SilentlyContinue'

function Resolve-CommandCandidate {
    param(
        [Parameter(Mandatory)] [string] $Name,
        [string] $FallbackPath
    )

    $candidates = @(Get-Command $Name -All -ErrorAction SilentlyContinue)
    $candidate = $null
    foreach ($extension in @('.cmd', '.exe', '.bat')) {
        $candidate = $candidates |
            Where-Object { $_.CommandType -eq 'Application' -and $_.Source.EndsWith($extension, [StringComparison]::OrdinalIgnoreCase) } |
            Select-Object -First 1
        if ($candidate) { break }
    }

    if (-not $candidate) {
        $candidate = $candidates |
            Where-Object { $_.CommandType -eq 'Application' } |
            Select-Object -First 1
    }

    if ($candidate) {
        return [pscustomobject]@{ Path = $candidate.Source; FoundOnPath = $true }
    }

    if ($FallbackPath -and (Test-Path -LiteralPath $FallbackPath)) {
        return [pscustomobject]@{ Path = $FallbackPath; FoundOnPath = $false }
    }

    return $null
}

function Invoke-ResolvedCommand {
    param(
        [Parameter(Mandatory)] $Resolved,
        [string[]] $Arguments = @()
    )

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $LASTEXITCODE = 0
        $output = @(& $Resolved.Path @Arguments 2>&1)
        $exitCode = $LASTEXITCODE
        return [pscustomobject]@{
            ExitCode = $exitCode
            Text = (($output | ForEach-Object { "$_" }) -join [Environment]::NewLine).Trim()
        }
    } catch {
        return [pscustomobject]@{ ExitCode = -1; Text = '' }
    } finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
}

function Get-JsonObjectText {
    param([string] $Text)

    if (-not $Text) {
        return $null
    }
    $start = $Text.IndexOf('{')
    $end = $Text.LastIndexOf('}')
    if ($start -lt 0 -or $end -lt $start) {
        return $null
    }
    return $Text.Substring($start, $end - $start + 1)
}

$hermesHome = Join-Path $env:LOCALAPPDATA 'hermes'
$hermesFallback = Join-Path $hermesHome 'hermes-agent\venv\Scripts\hermes.exe'
$hermesResolved = Resolve-CommandCandidate -Name 'hermes' -FallbackPath $hermesFallback
$agentLog = Join-Path $hermesHome 'logs\agent.log'

$hermesVersionProbe = $null
$gatewayStatusProbe = $null
if ($hermesResolved) {
    $hermesVersionProbe = Invoke-ResolvedCommand -Resolved $hermesResolved -Arguments @('--version')
    $gatewayStatusProbe = Invoke-ResolvedCommand -Resolved $hermesResolved -Arguments @('gateway', 'status')
}

$codexSummary = [ordered]@{
    Available = $false
    VersionDetected = $false
    AppServerAvailable = $false
    LoggedIn = $false
    CurrentRuntime = $null
    AppServerConfigured = $false
    HermesRuntimeCanLaunchCli = $false
}

$codexResolved = Resolve-CommandCandidate -Name 'codex'
if ($codexResolved) {
    $codexSummary.Available = $true
    $codexVersion = Invoke-ResolvedCommand -Resolved $codexResolved -Arguments @('--version')
    $codexSummary.VersionDetected = ($codexVersion.ExitCode -eq 0 -and [bool]$codexVersion.Text)
    $appServerHelp = Invoke-ResolvedCommand -Resolved $codexResolved -Arguments @('app-server', '--help')
    $codexSummary.AppServerAvailable = ($appServerHelp.ExitCode -eq 0 -and $appServerHelp.Text -match 'Codex App Server|Usage: codex app-server')
    $loginStatus = Invoke-ResolvedCommand -Resolved $codexResolved -Arguments @('login', 'status')
    $codexSummary.LoggedIn = ($loginStatus.Text -match 'Logged in')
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

$larkResolved = Resolve-CommandCandidate -Name 'lark-cli'
if ($larkResolved) {
    $larkSummary.Available = $true
    $previousHermesHome = $env:HERMES_HOME
    try {
        $env:HERMES_HOME = $hermesHome
        $env:LARKSUITE_CLI_NO_UPDATE_NOTIFIER = '1'
        $env:LARKSUITE_CLI_NO_SKILLS_NOTIFIER = '1'
        $authProbe = Invoke-ResolvedCommand -Resolved $larkResolved -Arguments @('auth', 'status', '--json', '--verify')
        $jsonText = Get-JsonObjectText -Text $authProbe.Text
        if ($jsonText) {
            $status = $jsonText | ConvertFrom-Json
            $larkSummary.Verified = [bool]$status.verified
            $larkSummary.Brand = $status.brand
            $larkSummary.DefaultIdentity = $status.defaultAs
            $larkSummary.BotReady = [bool]$status.identities.bot.available
            $larkSummary.UserReady = [bool]$status.identities.user.available
            $larkSummary.UserTokenStatus = $status.identities.user.tokenStatus
            if ($status.identities.user.scope) {
                $larkSummary.ScopeCount = @($status.identities.user.scope -split '\s+' | Where-Object { $_ }).Count
            }
        }
    } catch {
        # Keep the redacted default summary; never echo raw auth output.
    } finally {
        $env:HERMES_HOME = $previousHermesHome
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
    $lines = Get-Content -LiteralPath $agentLog -Tail $LogTail -Encoding UTF8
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

$envPath = Join-Path $hermesHome '.env'
$configPath = Join-Path $hermesHome 'config.yaml'
$configuredKeys = @()
if (Test-Path -LiteralPath $envPath) {
    $configuredKeys = Get-Content -LiteralPath $envPath -Encoding UTF8 |
        Where-Object { $_ -match '^(FEISHU_APP_ID|FEISHU_APP_SECRET|FEISHU_CONNECTION_MODE|HTTPS_PROXY|NO_PROXY)=' } |
        ForEach-Object { ($_ -split '=', 2)[0] }
}

if (Test-Path -LiteralPath $configPath) {
    $runtimeMatch = Select-String -LiteralPath $configPath -Pattern '^\s*openai_runtime:\s*([^\s#]+)' | Select-Object -First 1
    if ($runtimeMatch -and $runtimeMatch.Matches.Count -gt 0) {
        $codexSummary.CurrentRuntime = $runtimeMatch.Matches[0].Groups[1].Value
        $codexSummary.AppServerConfigured = ($codexSummary.CurrentRuntime -eq 'codex_app_server')
    }
}

$hermesPython = Join-Path $hermesHome 'hermes-agent\venv\Scripts\python.exe'
if (Test-Path -LiteralPath $hermesPython) {
    try {
        $probeOutput = @(& $hermesPython -c 'from agent.transports.codex_app_server import check_codex_binary; print(check_codex_binary())' 2>&1)
        $codexSummary.HermesRuntimeCanLaunchCli = (($probeOutput -join [Environment]::NewLine) -match '^\(True,')
    } catch {
        $codexSummary.HermesRuntimeCanLaunchCli = $false
    }
}

$gatewayText = if ($gatewayStatusProbe) { $gatewayStatusProbe.Text } else { '' }

[pscustomobject]@{
    GeneratedAt = (Get-Date).ToString('s')
    Hermes = [ordered]@{
        Available = [bool]$hermesResolved
        FoundOnPath = [bool]($hermesResolved -and $hermesResolved.FoundOnPath)
        VersionDetected = [bool]($hermesVersionProbe -and $hermesVersionProbe.ExitCode -eq 0 -and $hermesVersionProbe.Text)
        GatewayStatusAvailable = [bool]$gatewayText
        GatewayRunning = $gatewayText -match 'Gateway process running|\bgateway\b.*\brunning\b'
        BackgroundStartupInstalled = $gatewayText -match 'login item installed|Scheduled Task|service.*installed'
        BackgroundStartupType = if ($gatewayText -match 'login item installed') { 'startup-login-item' } elseif ($gatewayText -match 'Scheduled Task') { 'scheduled-task' } elseif ($gatewayText -match 'service.*installed') { 'service' } else { $null }
        DataDirectoryExists = Test-Path -LiteralPath $hermesHome
        ConfiguredKeys = @($configuredKeys)
    }
    CodexCli = $codexSummary
    LarkCli = $larkSummary
    RecentEvents = $events
} | ConvertTo-Json -Depth 6
