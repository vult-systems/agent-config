<#
.SYNOPSIS
    Opt in to shared Codex instructions and skills, or preview changes.
.DESCRIPTION
    Uses Codex's native user directories. Updates only managed content, backs
    up changes and preserves local edits. No network, install or settings changes.
#>
[CmdletBinding()]
param(
    [string]$CodexHome = $(if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }),
    [string]$AgentsHome = (Join-Path $HOME '.agents'),
    [switch]$Advisor,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'ClaudeConfig.psm1') -Force

$repo = Get-RepoRoot
$standards = (ConvertTo-Lf (Read-TextFile (Join-Path $repo 'standards\AGENTS.md'))).TrimEnd()
if (-not $standards) { throw 'Shared standards are empty.' }
$skills = @('handoff', 'resume-project', 'vult-verify', 'vult-debug', 'production-audit')
$advisorSkills = @('advise', 'review-claude', 'prompt', 'review-push')
if ($Advisor) { $skills += $advisorSkills }
$stateName = 'codex-config.state.json'
$scope = 'claude-config-codex'
$CodexHome = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($CodexHome)
$AgentsHome = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($AgentsHome)
$claudeHome = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath((Get-ClaudeHome))
$roots = @($CodexHome, $AgentsHome, $claudeHome) | ForEach-Object {
    $_.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
}
for ($i = 0; $i -lt $roots.Count; $i++) {
    for ($j = $i + 1; $j -lt $roots.Count; $j++) {
        if ($roots[$i].StartsWith($roots[$j], [StringComparison]::OrdinalIgnoreCase) -or
            $roots[$j].StartsWith($roots[$i], [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Codex instructions, agent skills and Claude require non-overlapping roots.'
        }
    }
}

$override = Join-Path $CodexHome 'AGENTS.override.md'
$instructions = Join-Path $CodexHome 'AGENTS.md'
$skillFiles = [ordered]@{}
$skillSources = @{}
$retiredReader = 'skills/review-claude/Get-ClaudeResponses.ps1'
foreach ($skill in $skills) {
    $source = if ($skill -in $advisorSkills) { Join-Path $repo 'codex' } else { Join-Path $repo 'claude' }
    $skillSources[$skill] = $source
    $relative = "skills/$skill"
    $dir = Join-Path $source (ConvertTo-NativeRel $relative)
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'SKILL.md') -PathType Leaf)) {
        throw "Missing shared skill $skill."
    }
    $skillFiles[$skill] = @(Get-ChildItem -LiteralPath $dir -File -Recurse | Sort-Object FullName | ForEach-Object {
        ConvertTo-PortableRel ("$relative/" + $_.FullName.Substring($dir.Length + 1))
    })
}
# Validate both destinations before updating either.
foreach ($path in @($override, $instructions) + @($skillFiles.Values | ForEach-Object { $_ } | ForEach-Object {
    Join-Path $AgentsHome (ConvertTo-NativeRel $_)
})) { Assert-CodexSyncPath $path }
if ($Advisor) { Assert-CodexSyncPath (Join-Path $AgentsHome (ConvertTo-NativeRel $retiredReader)) }
foreach ($root in $CodexHome, $AgentsHome) {
    Assert-CodexSyncPath (Join-Path $root $stateName)
    Assert-CodexSyncPath (Get-BackupRoot $root $scope)
}

$conflicts = 0
foreach ($root in $CodexHome, $AgentsHome) {
    Write-CcStep "Codex sync at $root"
    $ctx = New-InstallContext -ClaudeHome $root -DryRun ([bool]$DryRun) -BackupScope $scope
    $statePath = Join-Path $root $stateName
    $state = [ordered]@{}
    if (Test-Path -LiteralPath $statePath) { $state = Read-JsonFile $statePath }
    $before = ConvertTo-JsonText $state
    try {
        if ($root -eq $CodexHome) {
            $text = ''
            if (Test-Path -LiteralPath $instructions) { $text = Read-TextFile $instructions }
            if ((Test-Path -LiteralPath $override) -and (Read-TextFile $override).Trim()) {
                $ctx.Conflicts.Add('AGENTS.override.md takes precedence; review it before enabling shared instructions.')
            } elseif ([regex]::Matches($text, '<!-- BEGIN claude-config:').Count -gt 1 -or
                [regex]::Matches($text, '<!-- END claude-config -->').Count -gt 1 -or
                ($text -match '<!-- (BEGIN|END) claude-config\b' -and $null -eq (Get-ManagedBlock $text))) {
                $ctx.Conflicts.Add('AGENTS.md has ambiguous managed markers; left unchanged.')
            } else {
                $hash = Install-ClaudeMd -Ctx $ctx -Inner $standards -PrevHash (Get-StateValue $state 'instructions') -Force $false -FileName 'AGENTS.md'
                if ($hash) { $state['instructions'] = $hash }
            }
        } else {
            $previous = Get-StateValue $state 'files'
            if ($null -eq $previous) { $previous = [ordered]@{} }
            foreach ($skill in $skills) {
                $source = $skillSources[$skill]
                $changed = @($skillFiles[$skill] | Where-Object {
                    $rel = ConvertTo-NativeRel $_
                    $dest = Join-Path $root $rel
                    if (Test-Path -LiteralPath $dest) {
                        $hash = Get-FileHashHex $dest
                        $hash -ne (Get-StateValue $previous $_) -and $hash -ne (Get-FileHashHex (Join-Path $source $rel))
                    }
                })
                if ($changed.Count) {
                    $ctx.Conflicts.Add("$skill has unmanaged or locally edited files; left the skill unchanged: $($changed -join ', ')")
                    continue
                }
                foreach ($rel in $skillFiles[$skill]) {
                    $previous[$rel] = Install-ManagedFile -Ctx $ctx -SourceDir $source -Rel $rel -PrevHashes $previous -Force $false
                }
                if ($skill -eq 'review-claude' -and $retiredReader -notin $skillFiles[$skill] -and
                    (Get-StateValue $previous $retiredReader)) {
                    Remove-StaleFile -Ctx $ctx -Rel $retiredReader -PrevHash $previous[$retiredReader] -Force $false
                    if (-not (Test-Path -LiteralPath (Join-Path $root (ConvertTo-NativeRel $retiredReader)))) {
                        $previous.Remove($retiredReader)
                    }
                }
            }
            if ($previous.Count) { $state['files'] = $previous }
        }
        if (-not $DryRun -and (ConvertTo-JsonText $state) -cne $before) {
            Save-Backup $ctx $stateName
            Write-JsonFile $statePath $state
        }
    } finally {
        Complete-Backup $ctx 'Codex sync'
    }
    Write-InstallResult $ctx ([bool]$DryRun)
    $conflicts += $ctx.Conflicts.Count
}
if ($conflicts) { exit 2 }
exit 0
