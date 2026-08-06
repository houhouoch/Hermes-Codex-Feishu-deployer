[CmdletBinding()]
param()

$ErrorActionPreference = 'SilentlyContinue'

function Get-CommandVersion {
    param(
        [Parameter(Mandatory)] [string] $Name,
        [string[]] $Arguments = @('--version')
    )

    $command = Get-Command $Name -ErrorAction SilentlyContinue
    if (-not $command) {
        return [pscustomobject]@{ Name = $Name; Installed = $false; Runnable = $false; Version = $null }
    }

    try {
        $global:LASTEXITCODE = 0
        $text = (& $command.Source @Arguments 2>&1 | Select-Object -First 1) -as [string]
        [pscustomobject]@{
            Name = $Name
            Installed = $true
            Runnable = ($LASTEXITCODE -eq 0)
            Version = if ($text) { $text.Trim() } else { $null }
        }
    } catch {
        [pscustomobject]@{ Name = $Name; Installed = $true; Runnable = $false; Version = $null }
    }
}

$results = @(
    Get-CommandVersion -Name 'git'
    Get-CommandVersion -Name 'pwsh'
    Get-CommandVersion -Name 'hermes'
    Get-CommandVersion -Name 'node'
    Get-CommandVersion -Name 'npm'
    Get-CommandVersion -Name 'codex'
    Get-CommandVersion -Name 'lark-cli'
    Get-CommandVersion -Name 'uv'
    Get-CommandVersion -Name 'rg'
    Get-CommandVersion -Name 'ffmpeg'
)

$codexAppServerAvailable = $false
$codexCommand = Get-Command codex -ErrorAction SilentlyContinue
if ($codexCommand) {
    try {
        $global:LASTEXITCODE = 0
        & $codexCommand.Source app-server --help *> $null
        $codexAppServerAvailable = ($LASTEXITCODE -eq 0)
    } catch {
        $codexAppServerAvailable = $false
    }
}

$hermesHome = Join-Path $env:LOCALAPPDATA 'hermes'
$envPath = Join-Path $hermesHome '.env'
$configPath = Join-Path $hermesHome 'config.yaml'
$configuredKeys = @()

if (Test-Path -LiteralPath $envPath) {
    $configuredKeys = Get-Content -LiteralPath $envPath |
        Where-Object { $_ -match '^(FEISHU_APP_ID|FEISHU_APP_SECRET|FEISHU_CONNECTION_MODE|HTTPS_PROXY|NO_PROXY)=' } |
        ForEach-Object { ($_ -split '=', 2)[0] }
}

[pscustomobject]@{
    Platform = [Environment]::OSVersion.VersionString
    IsWindows = $IsWindows -or ($env:OS -eq 'Windows_NT')
    HermesHomeExists = Test-Path -LiteralPath $hermesHome
    HermesEnvExists = Test-Path -LiteralPath $envPath
    HermesConfigExists = Test-Path -LiteralPath $configPath
    CodexAppServerAvailable = $codexAppServerAvailable
    ConfiguredKeys = @($configuredKeys)
    Commands = $results
} | ConvertTo-Json -Depth 5
