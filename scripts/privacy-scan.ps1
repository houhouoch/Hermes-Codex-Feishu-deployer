[CmdletBinding()]
param(
    [string] $Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

$ErrorActionPreference = 'Stop'
$selfPath = $MyInvocation.MyCommand.Path
$textExtensions = @('.md', '.ps1', '.yaml', '.yml', '.json', '.txt')
$files = Get-ChildItem -LiteralPath $Root -Recurse -File |
    Where-Object {
        $_.FullName -notmatch '[\\/]\.git[\\/]' -and
        $_.FullName -ne $selfPath -and
        $_.Extension -in $textExtensions
    }

$patterns = [ordered]@{
    'Feishu Open ID' = '\b(?:ou|oc)_[0-9a-f]{20,}\b'
    'Feishu App ID' = '\bcli_[0-9a-f]{12,}\b'
    'GitHub token' = '\bgh[opsu]_[A-Za-z0-9]{20,}\b'
    'OpenAI-style secret' = '\bsk-[A-Za-z0-9_-]{20,}\b'
    'WebSocket access key' = 'access_key=(?!<|REDACTED)[^\s&]{8,}'
    'WebSocket ticket' = 'ticket=(?!<|REDACTED)[^\s&]{8,}'
    'Personal Windows path' = 'C:\\Users\\(?!<|\$env:)[^\\\s]+'
    'Email address' = '\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b'
    'Assigned App Secret' = 'FEISHU_APP_SECRET\s*=\s*(?!<|YOUR_|REDACTED)[^\s]+'
}

$findings = @()
foreach ($file in $files) {
    $lineNumber = 0
    foreach ($line in Get-Content -LiteralPath $file.FullName) {
        $lineNumber++
        foreach ($entry in $patterns.GetEnumerator()) {
            if ($line -imatch $entry.Value) {
                $findings += [pscustomobject]@{
                    Type = $entry.Key
                    File = $file.FullName.Substring($Root.Length).TrimStart('\', '/')
                    Line = $lineNumber
                }
            }
        }
    }
}

if ($findings.Count -gt 0) {
    $findings | Format-Table -AutoSize | Out-String | Write-Error
    exit 1
}

Write-Output "Privacy scan passed for $($files.Count) text files."
