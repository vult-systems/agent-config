<#
.SYNOPSIS
    Start an interactive Codex Advisor in the current project.
#>
$ErrorActionPreference = 'Stop'
if ($args.Count) { throw 'Start Codex Advisor from the project directory without arguments.' }
$instructions = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\codex\advisor.md')).Trim() -replace '\s+', ' '
# Prefer the native command or npm shim over a PowerShell script shim.
$codex = Get-Command codex.exe, codex.cmd -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1
if (-not $codex) { throw 'Install and sign in to the Codex CLI before starting Advisor.' }
& $codex.Source --no-daemon --sandbox read-only --ask-for-approval never `
    --disable apps --disable hooks --disable goals -c "developer_instructions=$instructions"
exit $LASTEXITCODE
