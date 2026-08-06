[CmdletBinding()]
param()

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
        $text = ($output | ForEach-Object { "$_" } | Where-Object { $_ } | Select-Object -First 1)
        return [pscustomobject]@{
            ExitCode = $exitCode
            FirstLine = if ($text) { $text.Trim() } else { $null }
            Text = ($output | ForEach-Object { "$_" }) -join [Environment]::NewLine
        }
    } catch {
        return [pscustomobject]@{ ExitCode = -1; FirstLine = $null; Text = '' }
    } finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
}

function Get-CommandVersion {
    param(
        [Parameter(Mandatory)] [string] $Name,
        [string[]] $Arguments = @('--version'),
        [string] $FallbackPath
    )

    $resolved = Resolve-CommandCandidate -Name $Name -FallbackPath $FallbackPath
    if (-not $resolved) {
        return [pscustomobject]@{
            Name = $Name
            Installed = $false
            Runnable = $false
            FoundOnPath = $false
            Version = $null
        }
    }

    $probe = Invoke-ResolvedCommand -Resolved $resolved -Arguments $Arguments
    [pscustomobject]@{
        Name = $Name
        Installed = $true
        Runnable = ($probe.ExitCode -eq 0)
        FoundOnPath = [bool]$resolved.FoundOnPath
        Version = $probe.FirstLine
    }
}

function Test-LocalTcpEndpoint {
    param([string] $HostName, [int] $Port)

    if (-not $HostName -or $Port -le 0) {
        return $null
    }

    $isLocal = $HostName -in @('localhost', '127.0.0.1', '::1')
    if (-not $isLocal) {
        return $null
    }

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect($HostName, $Port, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne(750)) {
            return $false
        }
        $client.EndConnect($async)
        return $true
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

$hermesHome = Join-Path $env:LOCALAPPDATA 'hermes'
$hermesFallback = Join-Path $hermesHome 'hermes-agent\venv\Scripts\hermes.exe'
$envPath = Join-Path $hermesHome '.env'
$configPath = Join-Path $hermesHome 'config.yaml'

$results = @(
    Get-CommandVersion -Name 'git'
    Get-CommandVersion -Name 'hermes' -FallbackPath $hermesFallback
    Get-CommandVersion -Name 'node'
    Get-CommandVersion -Name 'npm'
    Get-CommandVersion -Name 'codex'
    Get-CommandVersion -Name 'lark-cli'
    Get-CommandVersion -Name 'uv'
    Get-CommandVersion -Name 'rg'
    Get-CommandVersion -Name 'ffmpeg'
)

$codexAppServerAvailable = $false
$codexResolved = Resolve-CommandCandidate -Name 'codex'
if ($codexResolved) {
    $codexProbe = Invoke-ResolvedCommand -Resolved $codexResolved -Arguments @('app-server', '--help')
    $codexAppServerAvailable = ($codexProbe.ExitCode -eq 0)
}

$configuredKeys = @()
$envLines = @()
if (Test-Path -LiteralPath $envPath) {
    $envLines = @(Get-Content -LiteralPath $envPath -Encoding UTF8)
    $configuredKeys = $envLines |
        Where-Object { $_ -match '^(FEISHU_APP_ID|FEISHU_APP_SECRET|FEISHU_CONNECTION_MODE|HTTPS_PROXY|NO_PROXY)=' } |
        ForEach-Object { ($_ -split '=', 2)[0] }
}

$runtime = $null
if (Test-Path -LiteralPath $configPath) {
    $runtimeMatch = Select-String -LiteralPath $configPath -Pattern '^\s*openai_runtime:\s*([^\s#]+)' | Select-Object -First 1
    if ($runtimeMatch -and $runtimeMatch.Matches.Count -gt 0) {
        $runtime = $runtimeMatch.Matches[0].Groups[1].Value
    }
}

$proxyConfigured = $false
$localProxyListening = $null
$proxyLine = $envLines | Where-Object { $_ -match '^HTTPS_PROXY=' } | Select-Object -First 1
if ($proxyLine) {
    $proxyConfigured = $true
    try {
        $proxyUri = [Uri](($proxyLine -split '=', 2)[1])
        $localProxyListening = Test-LocalTcpEndpoint -HostName $proxyUri.Host -Port $proxyUri.Port
    } catch {
        $localProxyListening = $null
    }
}

$noProxyLine = $envLines | Where-Object { $_ -match '^NO_PROXY=' } | Select-Object -First 1
$feishuNoProxyConfigured = [bool]($noProxyLine -and $noProxyLine -match 'feishu\.cn' -and $noProxyLine -match 'larksuite\.com')

$gatewayStatusAvailable = $false
$gatewayRunning = $false
$backgroundStartupInstalled = $false
$hermesResolved = Resolve-CommandCandidate -Name 'hermes' -FallbackPath $hermesFallback
if ($hermesResolved) {
    $gatewayProbe = Invoke-ResolvedCommand -Resolved $hermesResolved -Arguments @('gateway', 'status')
    $gatewayStatusAvailable = ($gatewayProbe.ExitCode -eq 0 -or [bool]$gatewayProbe.Text)
    $gatewayRunning = $gatewayProbe.Text -match 'Gateway process running|\bgateway\b.*\brunning\b'
    $backgroundStartupInstalled = $gatewayProbe.Text -match 'login item installed|Scheduled Task|service.*installed'
}

[pscustomobject]@{
    Platform = [Environment]::OSVersion.VersionString
    IsWindows = ($env:OS -eq 'Windows_NT')
    PowerShell = [ordered]@{
        Version = $PSVersionTable.PSVersion.ToString()
        Edition = if ($PSVersionTable.PSEdition) { $PSVersionTable.PSEdition } else { 'Desktop' }
    }
    HermesHomeExists = Test-Path -LiteralPath $hermesHome
    HermesEnvExists = Test-Path -LiteralPath $envPath
    HermesConfigExists = Test-Path -LiteralPath $configPath
    CurrentRuntime = $runtime
    CodexAppServerAvailable = $codexAppServerAvailable
    FeishuConfigured = ($configuredKeys -contains 'FEISHU_APP_ID' -and $configuredKeys -contains 'FEISHU_APP_SECRET')
    ConfiguredKeys = @($configuredKeys)
    Network = [ordered]@{
        HttpsProxyConfigured = $proxyConfigured
        LocalProxyListening = $localProxyListening
        FeishuNoProxyConfigured = $feishuNoProxyConfigured
    }
    Gateway = [ordered]@{
        StatusAvailable = $gatewayStatusAvailable
        Running = $gatewayRunning
        BackgroundStartupInstalled = $backgroundStartupInstalled
    }
    Commands = $results
} | ConvertTo-Json -Depth 6
