<#
.SYNOPSIS
    List or restore backups made by bootstrap.ps1 / sync.ps1.

.DESCRIPTION
    Every install copies the files it replaces into
    <Claude home>/backups/claude-config/<timestamp>/. Restoring puts those
    files back and removes files that the install created. The current
    versions are backed up first, so a restore can itself be undone.

    After restoring, sync.ps1 treats the restored files as installed by that
    earlier run; run it again only when you want the repo version back.

.PARAMETER Name
    Backup folder name to restore (see -List).

.PARAMETER Latest
    Restore the most recent backup.

.PARAMETER List
    List available backups (default when no other option is given).

.PARAMETER CodexRoot
    Use the Codex backup namespace in the specified instructions or skills home.
#>
[CmdletBinding()]
param(
    [string]$Name,
    [switch]$Latest,
    [switch]$List,
    [string]$CodexRoot
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'ClaudeConfig.psm1') -Force

$claudeHome = Get-ClaudeHome
$scope = 'claude-config'
if ($CodexRoot) {
    $claudeHome = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($CodexRoot)
    $scope = 'claude-config-codex'
    Assert-CodexSyncPath (Get-BackupRoot $claudeHome $scope)
}
$backups = @(Get-Backups $claudeHome $scope)

if ($List -or (-not $Name -and -not $Latest)) {
    if ($backups.Count -eq 0) { Write-CcInfo "No backups in $(Get-BackupRoot $claudeHome $scope)"; exit 0 }
    Write-CcStep "Backups in $(Get-BackupRoot $claudeHome $scope) (newest first)"
    foreach ($b in $backups) {
        $m = Join-Path $b.FullName 'claude-config-backup.json'
        if ($CodexRoot) { Assert-CodexSyncPath $m }
        $summary = ''
        if (Test-Path -LiteralPath $m) {
            $j = Read-JsonFile $m
            $summary = "$($j['reason']): $(@($j['backedUp']).Count) replaced, $(@($j['created']).Count) created"
        }
        Write-CcInfo "$($b.Name)  $summary"
    }
    if ($CodexRoot) { Write-CcInfo 'Use the same -CodexRoot when restoring.' }
    Write-CcInfo 'Restore with: restore.ps1 -Name <name>   or   restore.ps1 -Latest'
    exit 0
}

if ($Latest) {
    if ($backups.Count -eq 0) { Write-CcFail 'No backups to restore'; exit 1 }
    $target = $backups[0]
} else {
    $target = $backups | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
    if (-not $target) { Write-CcFail "Backup not found: $Name"; exit 1 }
}

$manifestPath = Join-Path $target.FullName 'claude-config-backup.json'
if ($CodexRoot) { Assert-CodexSyncPath $manifestPath }
if (-not (Test-Path -LiteralPath $manifestPath)) { Write-CcFail "Backup has no manifest: $($target.FullName)"; exit 1 }
$manifest = Read-JsonFile $manifestPath
$backedUp = @($manifest['backedUp'] | Where-Object { $_ })
$created = @($manifest['created'] | Where-Object { $_ })
if ($CodexRoot) {
    foreach ($rel in ($backedUp + $created)) {
        if ($rel -notmatch '^(AGENTS\.md|codex-config\.state\.json|skills/(handoff|resume-project|vult-debug|vult-verify|production-audit)/(SKILL\.md|ATTRIBUTION\.md|agents/openai\.yaml))$' -and
            $rel -notmatch '^skills/(?:(advise|review-claude|prompt|review-push)/(SKILL\.md|agents/openai\.yaml)|review-claude/Get-ClaudeResponses\.ps1)$') {
            throw "Unexpected path in Codex backup: $rel"
        }
        Assert-CodexSyncPath (Join-Path $claudeHome (ConvertTo-NativeRel $rel))
    }
    foreach ($rel in $backedUp) {
        Assert-CodexSyncPath (Join-Path $target.FullName (ConvertTo-NativeRel $rel))
    }
}

Write-CcStep "Restoring $($target.Name)"
$ctx = New-InstallContext -ClaudeHome $claudeHome -DryRun $false -BackupScope $scope
foreach ($rel in ($backedUp + $created)) { Save-Backup $ctx $rel }
Complete-Backup $ctx "pre-restore of $($target.Name)"

foreach ($rel in $backedUp) {
    $src = Join-Path $target.FullName (ConvertTo-NativeRel $rel)
    $dest = Join-Path $claudeHome (ConvertTo-NativeRel $rel)
    New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
    Copy-Item -LiteralPath $src -Destination $dest -Force
    Write-CcInfo "restored $rel"
}
foreach ($rel in $created) {
    $dest = Join-Path $claudeHome (ConvertTo-NativeRel $rel)
    if (Test-Path -LiteralPath $dest) {
        Remove-Item -LiteralPath $dest -Force
        Remove-EmptyParents -ClaudeHome $claudeHome -Path $dest
        Write-CcInfo "removed  $rel"
    }
}
if ($ctx.BackupDir) { Write-CcInfo "Previous state saved as $(Split-Path -Leaf $ctx.BackupDir)" }
Write-CcOk 'Restore complete'
exit 0
