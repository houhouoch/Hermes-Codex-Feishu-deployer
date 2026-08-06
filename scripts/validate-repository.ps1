[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$required = @(
    'README.md',
    'DEPLOY_PROMPT.md',
    'SECURITY.md',
    'LICENSE',
    'docs/images/codex-security-toggle.png',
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

$contentChecks = @(
    @{ Path = 'README.md'; Pattern = '/codex-runtime auto'; Message = 'README must restore the Gateway runtime to auto.' },
    @{ Path = 'README.md'; Pattern = 'docs/images/codex-security-toggle.png'; Message = 'README must include the device authorization setting screenshot.' },
    @{ Path = 'DEPLOY_PROMPT.md'; Pattern = 'openai_runtime: auto'; Message = 'Deployment prompt must verify the steady-state auto runtime.' },
    @{ Path = 'skills/setup-hermes-codex-feishu/SKILL.md'; Pattern = 'steady-state Gateway runtime for this workflow is `auto`'; Message = 'Skill must define auto as the steady-state Gateway runtime.' }
)

foreach ($check in $contentChecks) {
    $path = Join-Path $root $check.Path
    $content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
    if ($content -notmatch [regex]::Escape($check.Pattern)) {
        throw $check.Message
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
