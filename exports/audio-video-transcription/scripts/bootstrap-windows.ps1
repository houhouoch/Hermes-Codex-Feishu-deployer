[CmdletBinding()]
param(
    [ValidatePattern('^[a-z0-9][a-z0-9_-]{0,63}$')]
    [string]$ProfileName = 'audio-video-transcription'
)

$ErrorActionPreference = 'Stop'

$hermes = Get-Command hermes -ErrorAction Stop
$profileRoot = Join-Path $env:LOCALAPPDATA "hermes\profiles\$ProfileName"
$bundleRoot = Split-Path -Parent $PSScriptRoot

if (Test-Path -LiteralPath $profileRoot) {
    throw "Profile already exists: $profileRoot. This script will not overwrite it."
}

$description = '音视频转录 Agent：专用于音频和视频内容转录、整理与后续处理；具体角色能力、执行规则和工具配置待用户补充。'
& $hermes.Source profile create $ProfileName --description $description
if ($LASTEXITCODE -ne 0) {
    throw "hermes profile create failed with exit code $LASTEXITCODE"
}

Copy-Item -LiteralPath (Join-Path $bundleRoot 'SOUL.md') -Destination (Join-Path $profileRoot 'SOUL.md') -Force
Copy-Item -LiteralPath (Join-Path $bundleRoot 'profile.yaml') -Destination (Join-Path $profileRoot 'profile.yaml') -Force
Copy-Item -LiteralPath (Join-Path $bundleRoot 'config.portable.yaml') -Destination (Join-Path $profileRoot 'config.yaml') -Force

$wrapper = Join-Path $HOME ".local\bin\$ProfileName.bat"

Write-Host "Profile created: $profileRoot"
Write-Host "Wrapper: $wrapper"
Write-Host ''
Write-Host 'Next steps (credentials are intentionally not migrated):'
Write-Host "  $ProfileName auth add openai-codex"
Write-Host "  $ProfileName model"
Write-Host "  $ProfileName gateway setup"
Write-Host "  $ProfileName gateway install --start-now --start-on-login"
Write-Host "  $ProfileName gateway status --deep"
