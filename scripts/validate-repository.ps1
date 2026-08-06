[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$required = @(
    'README.md',
    'DEPLOY_PROMPT.md',
    'SECURITY.md',
    'LICENSE',
    'skills/setup-hermes-codex-feishu/SKILL.md',
    'skills/setup-hermes-codex-feishu/agents/openai.yaml',
    'skills/setup-hermes-codex-feishu/scripts/check-prerequisites.ps1',
    'skills/setup-hermes-codex-feishu/scripts/diagnose-connections.ps1'
)

foreach ($relative in $required) {
    $path = Join-Path $root $relative
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Missing required file: $relative"
    }
}

$parseErrors = @()
Get-ChildItem -LiteralPath $root -Recurse -Filter '*.ps1' |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' } |
    ForEach-Object {
        $tokens = $null
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$tokens, [ref]$errors) | Out-Null
        foreach ($error in $errors) {
            $parseErrors += "$($_.FullName): $($error.Message)"
        }
    }

if ($parseErrors.Count -gt 0) {
    throw ($parseErrors -join [Environment]::NewLine)
}

& (Join-Path $PSScriptRoot 'privacy-scan.ps1') -Root $root
Write-Output 'Repository validation passed.'
