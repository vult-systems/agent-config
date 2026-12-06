<#
.SYNOPSIS
    Counts skill use in this workstation's Claude Code transcripts: skills Claude
    started on its own (Skill tool calls) and commands you typed.

.DESCRIPTION
    Read-only. Reads the session transcripts (*.jsonl) under the Claude home's
    projects folder and prints counts, so automatic invocation in real work can
    be checked from traces instead of from Claude's reports. Prints counts and
    skill names only, never transcript content.

.EXAMPLE
    .\evals\Get-SkillUse.ps1              # last 14 days
    .\evals\Get-SkillUse.ps1 -Days 30
#>
[CmdletBinding()]
param([int]$Days = 14)
$ErrorActionPreference = 'Stop'

$claudeHome = $env:CLAUDE_CONFIG_DIR
if (-not $claudeHome) { $claudeHome = Join-Path $env:USERPROFILE '.claude' }
$projects = Join-Path $claudeHome 'projects'
if (-not (Test-Path -LiteralPath $projects)) { throw "no transcripts under $projects" }

$since = (Get-Date).AddDays(-$Days)
$files = @(Get-ChildItem -LiteralPath $projects -Recurse -Filter *.jsonl | Where-Object { $_.LastWriteTime -gt $since })
$auto = @{}
$typed = @{}
$toolUses = 0
foreach ($f in $files) {
    foreach ($m in (Select-String -LiteralPath $f.FullName -Pattern '"type":"tool_use","id":"[^"]+","name":"([A-Za-z_]+)"(,"input":\{"skill":"([^"]+)")?' -AllMatches)) {
        foreach ($g in $m.Matches) {
            $toolUses++
            if ($g.Groups[1].Value -eq 'Skill' -and $g.Groups[3].Success) { $k = $g.Groups[3].Value; $auto[$k] = 1 + [int]$auto[$k] }
        }
    }
    foreach ($m in (Select-String -LiteralPath $f.FullName -Pattern '<command-name>/([A-Za-z0-9:_-]+)</command-name>' -AllMatches)) {
        foreach ($g in $m.Matches) { $k = $g.Groups[1].Value; $typed[$k] = 1 + [int]$typed[$k] }
    }
}

Write-Host ("{0} session transcripts in the last {1} days, {2} tool calls" -f $files.Count, $Days, $toolUses)
Write-Host 'Skills Claude started on its own:'
if ($auto.Count -eq 0) { Write-Host '  none' }
$auto.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { Write-Host ('  {0,5}  {1}' -f $_.Value, $_.Key) }
Write-Host 'Commands you typed:'
if ($typed.Count -eq 0) { Write-Host '  none' }
$typed.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { Write-Host ('  {0,5}  /{1}' -f $_.Value, $_.Key) }
