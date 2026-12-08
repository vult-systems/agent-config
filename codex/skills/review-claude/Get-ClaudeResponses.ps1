<#
.SYNOPSIS
    Read the newest matching completed Claude response for this checkout.
#>
[CmdletBinding()]
param([Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Match)

$ErrorActionPreference = 'Stop'
if (-not $Match.Trim()) { throw 'Supply a task-specific search term.' }
$cwd = (Get-Location).ProviderPath
$projectPaths = @($cwd)
try {
    $gitRoot = & git --no-optional-locks rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -eq 0 -and $gitRoot) { $projectPaths += $gitRoot }
} catch {
    # Outside Git, limit the lookup to the current directory.
}
$projectPaths = @($projectPaths | ForEach-Object {
    [IO.Path]::GetFullPath($_).TrimEnd('\', '/')
} | Select-Object -Unique)
$claudeHome = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$claudeHome = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($claudeHome)
$projects = Join-Path $claudeHome 'projects'

function Test-PlainPath([string]$Path) {
    while ($Path) {
        $item = Get-Item -LiteralPath $Path -Force
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.LinkType -eq 'HardLink') {
            return $false
        }
        $Path = Split-Path -Parent $Path
    }
    return $true
}

$latest = $null
foreach ($project in $projectPaths) {
    $directory = Join-Path $projects ($project -replace '[^a-zA-Z0-9-]', '-')
    if (-not (Test-Path -LiteralPath $directory -PathType Container) -or -not (Test-PlainPath $directory)) { continue }
    foreach ($file in Get-ChildItem -LiteralPath $directory -File -Filter '*.jsonl') {
        # Direct UUID-named session files only. Exclude subagents and other logs.
        $session = [guid]::Empty
        if (-not [guid]::TryParseExact($file.BaseName, 'D', [ref]$session) -or -not (Test-PlainPath $file.FullName)) { continue }
        foreach ($line in [IO.File]::ReadLines($file.FullName)) {
            try { $event = ConvertFrom-Json -InputObject $line -ErrorAction Stop }
            catch { continue }
            if ($event.type -cne 'assistant' -or $event.isSidechain -ne $false -or
                $event.sessionId -ne $file.BaseName -or $event.message.role -cne 'assistant' -or
                $event.message.stop_reason -cne 'end_turn' -or -not $event.cwd) { continue }
            try {
                if (-not [IO.Path]::IsPathRooted($event.cwd) -or
                    [IO.Path]::GetFullPath($event.cwd).TrimEnd('\', '/') -ne $project) { continue }
            } catch { continue }
            if (-not $event.timestamp) { continue }
            try { $timestamp = [DateTimeOffset]$event.timestamp }
            catch { continue }
            if ($latest -and $timestamp -le $latest.Timestamp) { continue }
            $body = ($event.message.content | Where-Object { $_.type -ceq 'text' } |
                ForEach-Object { $_.text }) -join "`n"
            if ($body.IndexOf($Match, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
            $latest = @{ Timestamp = $timestamp; Body = $body }
        }
    }
}
if (-not $latest) { return }
# Suppress likely credentials before sending selected text back to Codex.
$body = $latest.Body -replace '(?s)-----BEGIN [^-]*PRIVATE KEY-----.*?(?:-----END [^-]*PRIVATE KEY-----|\z)', '[redacted]'
$body = $body -replace '(?im)^.*(?:authorization\s*:|\b(?:api[_ -]?key|token|secret|password)\s*[:=]|\b(?:sk-[\w-]{12,}|gh[pousr]_[\w]{12,}|github_pat_[\w]{12,})).*$', '[redacted]'
if ($body.Length -gt 12000) { $body = $body.Substring(0, 12000) + "`n[response truncated]" }
$latest.Timestamp.ToString('o')
$body
