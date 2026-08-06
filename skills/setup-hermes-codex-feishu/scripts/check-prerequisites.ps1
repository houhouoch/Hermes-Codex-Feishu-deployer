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
        return [pscustomobject]@{ Name = $Name; Installed = $false; Version = $null }
    }

    $text = (& $command.Source @Arguments 2>&1 | Select-Object -First 1) -as [string]
    [pscustomobject]@{ Name = $Name; Installed = $true; Version = $text.Trim() }
}

$results = @(
    Get-CommandVersion -Name 'git'
    Get-CommandVersion -Name 'pwsh'
    Get-CommandVersion -Name 'hermes'
    Get-CommandVersion -Name 'node'
    Get-CommandVersion -Name 'npm'
    Get-CommandVersion -Name 'lark-cli'
    Get-CommandVersion -Name 'uv'
    Get-CommandVersion -Name 'rg'
    Get-CommandVersion -Name 'ffmpeg'
)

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
    ConfiguredKeys = @($configuredKeys)
    Commands = $results
} | ConvertTo-Json -Depth 5
