<#
.SYNOPSIS
    Regression tests for the install, merge, sync and restore logic.

.DESCRIPTION
    Uses a throwaway copy of the repo and a throwaway Claude home under the
    temp directory; never touches the real ~/.claude. No dependencies beyond
    Windows PowerShell 5.1 or PowerShell 7. Exit code = number of failures.
#>
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scripts = Join-Path $repoRoot 'scripts'
Import-Module (Join-Path $scripts 'ClaudeConfig.psm1') -Force

$script:failed = 0
$script:passed = 0
function Check([string]$Name, [bool]$Condition) {
    if ($Condition) { $script:passed++; Write-Host "  [pass] $Name" -ForegroundColor Green }
    else { $script:failed++; Write-Host "  [FAIL] $Name" -ForegroundColor Red }
}

$work = Join-Path ([IO.Path]::GetTempPath()) ("claude-config-tests-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $work | Out-Null

function New-Sandbox([string]$Name) {
    $root = Join-Path $work $Name
    $fakeRepo = Join-Path $root 'repo'
    $home_ = Join-Path $root 'claude-home'
    New-Item -ItemType Directory -Path $fakeRepo -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $repoRoot 'claude') -Destination $fakeRepo -Recurse
    Copy-Item -LiteralPath (Join-Path $repoRoot 'standards') -Destination $fakeRepo -Recurse
    Copy-Item -LiteralPath (Join-Path $repoRoot 'VERSION') -Destination $fakeRepo
    return @{ Repo = $fakeRepo; Home = $home_ }
}
function Install($Sb, [switch]$Force) {
    return (Invoke-ClaudeConfigInstall -RepoRoot $Sb.Repo -ClaudeHome $Sb.Home -Force:$Force)
}
# Writes fake git, gh and claude .cmd shims (signed in, identity set) into $Dir
# and returns a PATH holding only them and System32, so tool checks are
# deterministic and no real tool is run.
function New-FakeTools([string]$Dir, [string]$ClaudeVersion = '9.9.9') {
    New-Item -ItemType Directory -Path $Dir -Force | Out-Null
    $shims = @{
        'claude.cmd' = @('@echo off', "if `"%~1`"==`"--version`" echo $ClaudeVersion Claude Code", 'if "%~1"=="auth" echo {"loggedIn":true}', 'exit /b 0')
        'gh.cmd'     = @('@echo off', 'if "%~1"=="--version" echo gh version 2.100.0', 'exit /b 0')
        'git.cmd'    = @('@echo off', 'if "%~1"=="--version" (echo git version 2.50.0& exit /b 0)', 'if "%~1"=="config" (echo Test User& exit /b 0)', 'exit /b 1')
    }
    foreach ($k in $shims.Keys) { Write-TextFile (Join-Path $Dir $k) (($shims[$k] -join "`r`n") + "`r`n") }
    return "$Dir;$(Join-Path $env:SystemRoot 'System32')"
}
# Runs $Block with environment variables temporarily set, then restores them.
function Invoke-WithEnv([hashtable]$Vars, [scriptblock]$Block) {
    $saved = @{}
    foreach ($k in $Vars.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k, 'Process'); [Environment]::SetEnvironmentVariable($k, $Vars[$k], 'Process') }
    try { & $Block } finally {
        foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k], 'Process') }
    }
}
# Adds shared preferences to a sandbox repo, as v1.0.0-rc.1 shipped them, so
# merge behaviour is tested independently of the current repo settings.
function Add-RepoPreferences($Sb) {
    $rs = Read-JsonFile (RepoFile $Sb 'settings.json')
    $rs['model'] = 'opus'; $rs['theme'] = 'dark-daltonized'; $rs['tui'] = 'fullscreen'
    $rs['statusLine'] = [ordered]@{ type = 'command'; command = 'echo shared' }
    $rs['permissions']['disableBypassPermissionsMode'] = 'disable'
    Write-JsonFile (RepoFile $Sb 'settings.json') $rs
}
function HomeFile($Sb, [string]$Rel) { return (Join-Path $Sb.Home (ConvertTo-NativeRel $Rel)) }
function RepoFile($Sb, [string]$Rel) { return (Join-Path (Join-Path $Sb.Repo 'claude') (ConvertTo-NativeRel $Rel)) }

try {
    Write-Host '== fresh install'
    $sb = New-Sandbox 'fresh'
    $r = Install $sb
    Check 'no conflicts' ($r.Conflicts.Count -eq 0)
    Check 'skills installed' (Test-Path (HomeFile $sb 'skills/vult-ship/SKILL.md'))
    Check 'handoff explicit-invocation metadata travels with the skill' ((Read-TextFile (HomeFile $sb 'skills/handoff/agents/openai.yaml')) -match 'allow_implicit_invocation: false')
    Check 'skill templates installed' (Test-Path (HomeFile $sb 'skills/init-project/templates/CLAUDE.md'))
    Check 'adapted skill installed with attribution' ((Test-Path (HomeFile $sb 'skills/vult-verify/SKILL.md')) -and (Test-Path (HomeFile $sb 'skills/vult-verify/ATTRIBUTION.md')))
    $md = Read-TextFile (HomeFile $sb 'CLAUDE.md')
    Check 'CLAUDE.md has managed block' ($null -ne (Get-ManagedBlock $md))
    $shared = (ConvertTo-Lf (Read-TextFile (Join-Path $sb.Repo 'standards\AGENTS.md'))).TrimEnd()
    $claude = (ConvertTo-Lf (Read-TextFile (RepoFile $sb 'CLAUDE.md'))).TrimEnd()
    Check 'managed block includes shared and Claude instructions once' ((Get-ManagedBlock $md).TrimEnd() -ceq "$shared`n`n$claude")
    $settings = Read-JsonFile (HomeFile $sb 'settings.json')
    Check 'settings.json equals repo settings' (Test-JsonEqual $settings (Read-JsonFile (RepoFile $sb 'settings.json')))
    Check 'settings.json written without BOM' ([IO.File]::ReadAllBytes((HomeFile $sb 'settings.json'))[0] -eq [byte][char]'{')
    Check 'state file written' (Test-Path (Get-StatePath $sb.Home))
    $backupsBefore = @(Get-Backups $sb.Home).Count

    Write-Host '== rerun is idempotent'
    $r = Install $sb
    Check 'no changes on rerun' ($r.Changes.Count -eq 0)
    Check 'no new backup on rerun' (@(Get-Backups $sb.Home).Count -eq $backupsBefore)
    Check 'drift all ok' (@(Get-InstallDrift -RepoRoot $sb.Repo -ClaudeHome $sb.Home | Where-Object { $_.Status -ne 'ok' }).Count -eq 0)
    Write-TextFile (Join-Path $sb.Repo 'VERSION') "9.9.9`n"
    $r = Install $sb
    Check 'version-only change: no changes reported' ($r.Changes.Count -eq 0)
    Check 'version-only change: no backup' (@(Get-Backups $sb.Home).Count -eq $backupsBefore)
    Check 'version-only change: state updated' ((Read-State $sb.Home)['version'] -eq '9.9.9')

    Write-Host '== existing configuration is preserved'
    $sb = New-Sandbox 'existing'
    Add-RepoPreferences $sb
    New-Item -ItemType Directory -Path $sb.Home | Out-Null
    Write-TextFile (HomeFile $sb 'CLAUDE.md') "# My notes`r`nKeep this line.`r`n"
    Write-JsonFile (HomeFile $sb 'settings.json') ([ordered]@{
            theme       = 'light'
            statusLine  = [ordered]@{ type = 'command'; command = 'echo hi' }
            permissions = [ordered]@{ allow = @('Bash(npm test)'); deny = @('Read(./secret.txt)') }
        })
    New-Item -ItemType Directory -Path (Split-Path -Parent (HomeFile $sb 'skills/vult-ship/SKILL.md')) -Force | Out-Null
    Write-TextFile (HomeFile $sb 'skills/vult-ship/SKILL.md') "my own ship skill`n"
    $r = Install $sb
    $md = Read-TextFile (HomeFile $sb 'CLAUDE.md')
    Check 'user CLAUDE.md content kept' ($md -match 'Keep this line\.')
    Check 'managed block appended' ($null -ne (Get-ManagedBlock $md))
    $s = Read-JsonFile (HomeFile $sb 'settings.json')
    Check 'local theme kept' ($s['theme'] -eq 'light')
    Check 'theme divergence reported' (@($r.Notes | Where-Object { $_ -match 'settings\.theme' }).Count -eq 1)
    Check 'unrelated key kept' ($s['statusLine']['command'] -eq 'echo hi')
    Check 'local allow kept, none added' ((@($s['permissions']['allow']) -join ',') -eq 'Bash(npm test)')
    Check 'deny lists unioned' (@($s['permissions']['deny']).Count -eq 5)
    Check 'repo model added' ($s['model'] -eq 'opus')
    Check 'unmanaged skill not overwritten' ((Read-TextFile (HomeFile $sb 'skills/vult-ship/SKILL.md')) -eq "my own ship skill`n")
    Check 'unmanaged skill reported' (@($r.Conflicts | Where-Object { $_ -match 'skills/vult-ship/SKILL.md' }).Count -eq 1)
    $bk = @(Get-Backups $sb.Home)
    Check 'originals backed up' ($bk.Count -eq 1 -and (Test-Path (Join-Path $bk[0].FullName 'settings.json')) -and (Test-Path (Join-Path $bk[0].FullName 'CLAUDE.md')))

    Write-Host '== -Force replaces with backup'
    $r = Install $sb -Force
    Check 'forced skill replaced' ((Get-FileHashHex (HomeFile $sb 'skills/vult-ship/SKILL.md')) -eq (Get-FileHashHex (RepoFile $sb 'skills/vult-ship/SKILL.md')))
    Check 'forced original in backup' ((Read-TextFile (Join-Path $r.BackupDir 'skills\vult-ship\SKILL.md')) -eq "my own ship skill`n")
    Check 'force does not override local settings' ((Read-JsonFile (HomeFile $sb 'settings.json'))['theme'] -eq 'light')

    Write-Host '== local edits survive updates'
    $sb = New-Sandbox 'edits'
    [void](Install $sb)
    Add-Content -LiteralPath (HomeFile $sb 'skills/issue/SKILL.md') -Value 'local tweak'
    Add-Content -LiteralPath (RepoFile $sb 'skills/hotfix/SKILL.md') -Value 'repo update'
    $r = Install $sb
    Check 'locally edited skill kept' ((Read-TextFile (HomeFile $sb 'skills/issue/SKILL.md')) -match 'local tweak')
    Check 'edit reported as conflict' (@($r.Conflicts | Where-Object { $_ -match 'skills/issue' }).Count -eq 1)
    Check 'unmodified skill updated' ((Read-TextFile (HomeFile $sb 'skills/hotfix/SKILL.md')) -match 'repo update')
    $drift = Get-InstallDrift -RepoRoot $sb.Repo -ClaudeHome $sb.Home
    Check 'drift shows modified' (@($drift | Where-Object { $_.Item -eq 'skills/issue/SKILL.md' -and $_.Status -eq 'modified' }).Count -eq 1)

    Write-Host '== settings updates propagate unless changed locally'
    $sb = New-Sandbox 'settings'
    Add-RepoPreferences $sb
    [void](Install $sb)
    $rs = Read-JsonFile (RepoFile $sb 'settings.json')
    $rs['model'] = 'sonnet'
    $rs['permissions']['deny'] = @($rs['permissions']['deny'] | Where-Object { $_ -ne 'Read(**/*.pem)' })
    $rs.Remove('tui')
    $rs.Remove('statusLine')
    $rs['permissions'].Remove('disableBypassPermissionsMode')
    Write-JsonFile (RepoFile $sb 'settings.json') $rs
    $local = Read-JsonFile (HomeFile $sb 'settings.json')
    $local['theme'] = 'light'
    Write-JsonFile (HomeFile $sb 'settings.json') $local
    $r = Install $sb
    $s = Read-JsonFile (HomeFile $sb 'settings.json')
    Check 'unchanged scalar updated' ($s['model'] -eq 'sonnet')
    Check 'locally changed scalar kept' ($s['theme'] -eq 'light')
    Check 'removed array item removed' (@($s['permissions']['deny']) -notcontains 'Read(**/*.pem)')
    Check 'removed object key removed' (-not $s.Contains('statusLine'))
    Check 'removed scalar released, value kept' ($s['tui'] -eq 'fullscreen')
    Check 'released scalar reported' (@($r.Notes | Where-Object { $_ -match 'settings\.tui is no longer shared' }).Count -eq 1)
    Check 'removed nested policy scalar retired' (-not $s['permissions'].Contains('disableBypassPermissionsMode'))

    Write-Host '== rc.1 preferences survive the move to security-only settings (#8)'
    $sb = New-Sandbox 'prefs'
    Add-RepoPreferences $sb
    [void](Install $sb)
    $local = Read-JsonFile (HomeFile $sb 'settings.json')
    $local['theme'] = 'light'
    Write-JsonFile (HomeFile $sb 'settings.json') $local
    Copy-Item -LiteralPath (Join-Path (Join-Path $repoRoot 'claude') 'settings.json') -Destination (RepoFile $sb 'settings.json') -Force
    $r = Install $sb
    $s = Read-JsonFile (HomeFile $sb 'settings.json')
    Check 'unchanged model kept' ($s['model'] -eq 'opus')
    Check 'unchanged tui kept' ($s['tui'] -eq 'fullscreen')
    Check 'locally changed theme kept' ($s['theme'] -eq 'light')
    Check 'security deny list still applied' (@($s['permissions']['deny']).Count -eq 4)
    $r = Install $sb
    Check 'second run quiet' ($r.Changes.Count -eq 0 -and $r.Notes.Count -eq 0)
    $fresh = New-Sandbox 'prefs-fresh'
    [void](Install $fresh)
    $s = Read-JsonFile (HomeFile $fresh 'settings.json')
    Check 'fresh install gets Claude Code defaults' (-not ($s.Contains('model') -or $s.Contains('theme') -or $s.Contains('tui')))

    Write-Host '== removed skill is uninstalled'
    $sb = New-Sandbox 'removed'
    [void](Install $sb)
    Remove-Item -LiteralPath (Split-Path -Parent (RepoFile $sb 'skills/handoff/SKILL.md')) -Recurse
    $r = Install $sb
    Check 'skill file removed' (-not (Test-Path (HomeFile $sb 'skills/handoff/SKILL.md')))
    Check 'empty skill folder removed' (-not (Test-Path (Split-Path -Parent (HomeFile $sb 'skills/handoff/SKILL.md'))))
    Check 'skills folder kept' (Test-Path (Join-Path $sb.Home 'skills'))

    Write-Host '== renamed skill migrates (ship -> vult-ship, #3)'
    $sb = New-Sandbox 'rename'
    Rename-Item -LiteralPath (Split-Path -Parent (RepoFile $sb 'skills/vult-ship/SKILL.md')) -NewName 'ship'
    [void](Install $sb)
    Check 'old name installed first' (Test-Path (HomeFile $sb 'skills/ship/SKILL.md'))
    Rename-Item -LiteralPath (Split-Path -Parent (RepoFile $sb 'skills/ship/SKILL.md')) -NewName 'vult-ship'
    $r = Install $sb
    Check 'rename: no conflicts' ($r.Conflicts.Count -eq 0)
    Check 'rename: old skill folder removed' (-not (Test-Path (Split-Path -Parent (HomeFile $sb 'skills/ship/SKILL.md'))))
    Check 'rename: new skill installed' (Test-Path (HomeFile $sb 'skills/vult-ship/SKILL.md'))
    Check 'rename: state tracks only new name' (-not (Read-State $sb.Home)['files'].Contains('skills/ship/SKILL.md'))

    Write-Host '== upgrade from rc.5 retires mode skills and the review agent'
    $sb = New-Sandbox 'retire'
    foreach ($m in @('vult-fast', 'vult-dev', 'vult-prod')) {
        New-Item -ItemType Directory -Path (Split-Path -Parent (RepoFile $sb "skills/$m/SKILL.md")) | Out-Null
        Write-TextFile (RepoFile $sb "skills/$m/SKILL.md") "---`nname: $m`ndescription: old mode`ndisable-model-invocation: true`n---`n"
    }
    New-Item -ItemType Directory -Path (Split-Path -Parent (RepoFile $sb 'agents/production-reviewer.md')) | Out-Null
    Write-TextFile (RepoFile $sb 'agents/production-reviewer.md') "---`nname: production-reviewer`ndescription: old agent`n---`n"
    [void](Install $sb)
    Check 'old layout installed first' ((Test-Path (HomeFile $sb 'skills/vult-fast/SKILL.md')) -and (Test-Path (HomeFile $sb 'agents/production-reviewer.md')))
    Write-TextFile (HomeFile $sb 'agents/my-agent.md') "---`nname: my-agent`ndescription: mine`n---`n"
    Add-Content -LiteralPath (HomeFile $sb 'skills/vult-prod/SKILL.md') -Value 'my local edit'
    foreach ($m in @('vult-fast', 'vult-dev', 'vult-prod')) { Remove-Item -LiteralPath (Split-Path -Parent (RepoFile $sb "skills/$m/SKILL.md")) -Recurse }
    Remove-Item -LiteralPath (Split-Path -Parent (RepoFile $sb 'agents/production-reviewer.md')) -Recurse
    $r = Install $sb
    Check 'retire: unchanged mode skills removed' (-not (Test-Path (Split-Path -Parent (HomeFile $sb 'skills/vult-fast/SKILL.md'))) -and -not (Test-Path (HomeFile $sb 'skills/vult-dev/SKILL.md')))
    Check 'retire: review agent removed' (-not (Test-Path (HomeFile $sb 'agents/production-reviewer.md')))
    Check 'retire: own agent kept' (Test-Path (HomeFile $sb 'agents/my-agent.md'))
    Check 'retire: locally edited skill kept and reported' ((Test-Path (HomeFile $sb 'skills/vult-prod/SKILL.md')) -and @($r.Conflicts | Where-Object { $_ -match 'vult-prod' }).Count -eq 1)
    Check 'retire: removed files backed up' (@(Get-ChildItem -LiteralPath (Get-BackupRoot $sb.Home) -Recurse -Filter 'production-reviewer.md').Count -ge 1)
    Check 'retire: new skills installed' ((Test-Path (HomeFile $sb 'skills/vult-debug/SKILL.md')) -and (Test-Path (HomeFile $sb 'skills/vult-verify/SKILL.md')))
    Check 'retire: state no longer tracks retired files' (-not (Read-State $sb.Home)['files'].Contains('agents/production-reviewer.md'))

    Write-Host '== invalid settings.json is left alone'
    $sb = New-Sandbox 'invalid'
    New-Item -ItemType Directory -Path $sb.Home | Out-Null
    Write-TextFile (HomeFile $sb 'settings.json') '{ not json'
    $r = Install $sb
    Check 'invalid settings untouched' ((Read-TextFile (HomeFile $sb 'settings.json')) -eq '{ not json')
    Check 'invalid settings reported' (@($r.Conflicts | Where-Object { $_ -match 'not valid JSON' }).Count -eq 1)

    Write-Host '== CLAUDE.md block updates in place'
    $sb = New-Sandbox 'block'
    [void](Install $sb)
    $legacyBlock = "# Global development standards`n`nLegacy managed instructions."
    $legacyText = (Set-ManagedBlock "My leading note`n" $legacyBlock) + "`nMy trailing note`n"
    Write-TextFile (HomeFile $sb 'CLAUDE.md') $legacyText
    $legacyState = Read-State $sb.Home
    $legacyState['claudeMdHash'] = Get-TextHash $legacyBlock
    Write-JsonFile (Get-StatePath $sb.Home) $legacyState
    Add-Content -LiteralPath (Join-Path $sb.Repo 'standards\AGENTS.md') -Value 'New global rule.'
    $r = Install $sb
    $md = Read-TextFile (HomeFile $sb 'CLAUDE.md')
    Check 'legacy block upgrades without force' ($r.Conflicts.Count -eq 0)
    Check 'block updated' ((Get-ManagedBlock $md) -match 'New global rule\.')
    Check 'text before block kept' ($md -match 'My leading note')
    Check 'text after block kept' ($md -match 'My trailing note')
    Check 'single block' (([regex]::Matches($md, 'BEGIN claude-config')).Count -eq 1)
    Check 'legacy file backed up' ((Read-TextFile (Join-Path $r.BackupDir 'CLAUDE.md')) -ceq $legacyText)

    Write-Host '== dry run writes nothing'
    $sb = New-Sandbox 'dryrun'
    $r = Invoke-ClaudeConfigInstall -RepoRoot $sb.Repo -ClaudeHome $sb.Home -DryRun
    Check 'dry run lists changes' ($r.Changes.Count -gt 0)
    Check 'dry run created nothing' (-not (Test-Path $sb.Home))

    Write-Host '== restore.ps1 and sync.ps1 -Capture (end to end)'
    $sb = New-Sandbox 'e2e'
    New-Item -ItemType Directory -Path $sb.Home | Out-Null
    Write-JsonFile (HomeFile $sb 'settings.json') ([ordered]@{ theme = 'light' })
    Copy-Item -LiteralPath $scripts -Destination $sb.Repo -Recurse
    $oldHome = $env:CLAUDE_CONFIG_DIR
    $env:CLAUDE_CONFIG_DIR = $sb.Home
    try {
        $ps = (Get-Process -Id $PID).Path
        [void](Install $sb)
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $sb.Repo 'scripts\restore.ps1') -Latest | Out-Null
        Check 'restore exit code 0' ($LASTEXITCODE -eq 0)
        Check 'restore brought back original settings' (Test-JsonEqual (Read-JsonFile (HomeFile $sb 'settings.json')) ([ordered]@{ theme = 'light' }))
        Check 'restore removed created files' (-not (Test-Path (HomeFile $sb 'skills/vult-ship/SKILL.md')))
        Check 'restore kept a pre-restore backup' (@(Get-Backups $sb.Home).Count -eq 2)

        [void](Install $sb -Force)
        Add-Content -LiteralPath (HomeFile $sb 'skills/vult-ship/SKILL.md') -Value 'captured edit'
        $mdPath = HomeFile $sb 'CLAUDE.md'
        $md = Read-TextFile $mdPath
        $block = (Get-ManagedBlock $md).Replace('## Claude Code', "Shared captured edit.`n`n## Claude Code`n`nClaude captured edit.")
        Write-TextFile $mdPath (Set-ManagedBlock $md $block)
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $sb.Repo 'scripts\sync.ps1') -Capture -DryRun | Out-Null
        Check 'capture dry run leaves instruction sources alone' ($LASTEXITCODE -eq 0 -and (Get-RepoClaudeMd (Join-Path $sb.Repo 'claude')) -notmatch 'captured edit')
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $sb.Repo 'scripts\sync.ps1') -Capture | Out-Null
        Check 'capture exit code 0' ($LASTEXITCODE -eq 0)
        Check 'capture copied edit into repo' ((Read-TextFile (RepoFile $sb 'skills/vult-ship/SKILL.md')) -match 'captured edit')
        $shared = Read-TextFile (Join-Path $sb.Repo 'standards\AGENTS.md')
        $claude = Read-TextFile (RepoFile $sb 'CLAUDE.md')
        Check 'capture routes edits to their instruction sources' ($shared -match 'Shared captured edit' -and $shared -notmatch 'Claude captured edit' -and $claude -match 'Claude captured edit' -and $claude -notmatch 'Shared captured edit')
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $sb.Repo 'scripts\sync.ps1') -NoPull | Out-Null
        Check 'sync after capture is clean' ($LASTEXITCODE -eq 0)
        Write-TextFile $mdPath (Set-ManagedBlock $md '# Unsplit legacy edit')
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $sb.Repo 'scripts\sync.ps1') -Capture | Out-Null
        Check 'capture leaves an unsplittable block and both sources untouched' ($LASTEXITCODE -eq 2 -and
            (Get-ManagedBlock (Read-TextFile $mdPath)).TrimEnd() -eq '# Unsplit legacy edit' -and
            (Read-TextFile (Join-Path $sb.Repo 'standards\AGENTS.md')) -ceq $shared -and
            (Read-TextFile (RepoFile $sb 'CLAUDE.md')) -ceq $claude)
    } finally {
        $env:CLAUDE_CONFIG_DIR = $oldHome
    }

    Write-Host '== opt-in Codex sync and restore'
    $sb = New-Sandbox 'codex'
    Copy-Item -LiteralPath $scripts -Destination $sb.Repo -Recurse
    $codexHome = Join-Path (Split-Path -Parent $sb.Repo) 'codex-home'
    $agentsHome = Join-Path (Split-Path -Parent $sb.Repo) 'agents-home'
    $ps = (Get-Process -Id $PID).Path
    $codexArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $sb.Repo 'scripts\sync-codex.ps1'),
        '-CodexHome', $codexHome, '-AgentsHome', $agentsHome)
    $scope = 'claude-config-codex'
    & $ps @codexArgs -DryRun | Out-Null
    Check 'Codex preview creates neither home' ($LASTEXITCODE -eq 0 -and -not (Test-Path $codexHome) -and -not (Test-Path $agentsHome))
    $personal = "# Personal instructions`nKeep this.`n"
    $instructions = Join-Path $codexHome 'AGENTS.md'
    $settings = Join-Path $codexHome 'config.toml'
    $unrelated = Join-Path $agentsHome 'skills\personal\SKILL.md'
    Write-TextFile $instructions $personal
    Write-TextFile $settings 'personal settings'
    Write-TextFile $unrelated 'personal skill'
    & $ps @codexArgs | Out-Null
    Check 'Codex fresh sync succeeds' ($LASTEXITCODE -eq 0)
    $initialInstructions = Read-TextFile $instructions
    $initialBlock = Get-ManagedBlock $initialInstructions
    Check 'Codex gets canonical instructions and keeps the personal text' (
        (ConvertTo-Lf $initialBlock).TrimEnd() -ceq (ConvertTo-Lf (Read-TextFile (Join-Path $sb.Repo 'standards\AGENTS.md'))).TrimEnd() -and
        $initialInstructions.StartsWith($personal.TrimEnd()))
    $skills = @(Get-ChildItem -LiteralPath (Join-Path $agentsHome 'skills') -Directory | Select-Object -ExpandProperty Name)
    Check 'only the five approved skills are added' ($skills.Count -eq 6 -and
        @('handoff', 'resume-project', 'vult-verify', 'vult-debug', 'production-audit', 'personal').Where({ $_ -notin $skills }).Count -eq 0)
    Check 'Codex keeps skill attribution and handoff policy' ((Test-Path (Join-Path $agentsHome 'skills\vult-verify\ATTRIBUTION.md')) -and
        (Test-Path (Join-Path $agentsHome 'skills\handoff\agents\openai.yaml')))
    & $ps @codexArgs | Out-Null
    Check 'repeat Codex sync creates no backup' ($LASTEXITCODE -eq 0 -and
        @(Get-Backups $codexHome $scope).Count -eq 1 -and @(Get-Backups $agentsHome $scope).Count -eq 1)

    $debugSkill = Join-Path $agentsHome 'skills\vult-debug\SKILL.md'
    $debugText = Read-TextFile $debugSkill
    Write-TextFile $debugSkill ($debugText + "`nLocal debug edit.`n")
    Write-TextFile $instructions (Set-ManagedBlock $initialInstructions ($initialBlock.TrimEnd() + "`nLocal block edit."))
    & $ps @codexArgs | Out-Null
    Check 'Codex sync preserves managed-block and skill edits' ($LASTEXITCODE -eq 2 -and
        (Read-TextFile $instructions) -match 'Local block edit' -and (Read-TextFile $debugSkill) -match 'Local debug edit')
    Write-TextFile $instructions $initialInstructions
    Write-TextFile $debugSkill $debugText
    $override = Join-Path $codexHome 'AGENTS.override.md'
    Write-TextFile $override 'Personal override'
    $standards = Join-Path $sb.Repo 'standards\AGENTS.md'
    Write-TextFile $standards ((Read-TextFile $standards) + "`nNew shared rule.`n")
    & $ps @codexArgs | Out-Null
    Check 'Codex sync reports a user override without editing it or AGENTS.md' ($LASTEXITCODE -eq 2 -and
        (Read-TextFile $override) -ceq 'Personal override' -and (Read-TextFile $instructions) -ceq $initialInstructions)
    Remove-Item -LiteralPath $override
    $debugSource = RepoFile $sb 'skills/vult-debug/SKILL.md'
    Write-TextFile $debugSource ($debugText + "`nUpdated debug skill.`n")
    & $ps @codexArgs | Out-Null
    Check 'Codex sync updates both managed destinations' ($LASTEXITCODE -eq 0 -and
        (Read-TextFile $instructions) -match 'New shared rule' -and (Read-TextFile $debugSkill) -match 'Updated debug skill')
    $restore = Join-Path $sb.Repo 'scripts\restore.ps1'
    & $ps -NoProfile -ExecutionPolicy Bypass -File $restore -CodexRoot $codexHome -Latest | Out-Null
    Check 'Codex instructions restore reinstates previous block' ($LASTEXITCODE -eq 0 -and (Read-TextFile $instructions) -ceq $initialInstructions)
    & $ps -NoProfile -ExecutionPolicy Bypass -File $restore -CodexRoot $agentsHome -Latest | Out-Null
    Check 'Codex skills restore reinstates previous skill and preserves personal files' ($LASTEXITCODE -eq 0 -and
        (Read-TextFile $debugSkill) -ceq $debugText -and (Read-TextFile $unrelated) -ceq 'personal skill' -and
        (Read-TextFile $settings) -ceq 'personal settings')
    & $ps @codexArgs | Out-Null
    Check 'Codex sync updates cleanly after restore' ($LASTEXITCODE -eq 0 -and
        (Read-TextFile $instructions) -match 'New shared rule' -and (Read-TextFile $debugSkill) -match 'Updated debug skill')
    Check 'Codex sync leaves the disposable Claude home absent' (-not (Test-Path $sb.Home))

    Write-Host '== optional Codex Advisor'
    Copy-Item -LiteralPath (Join-Path $repoRoot 'codex') -Destination $sb.Repo -Recurse
    $advisorLauncher = Join-Path $sb.Repo 'scripts\codex-advisor.ps1'
    $advisorBin = Join-Path (Split-Path -Parent $sb.Repo) 'advisor-bin'
    Write-TextFile (Join-Path $advisorBin 'codex.cmd') "@echo off`r`necho %*`r`nexit /b 0`r`n"
    $launch = Invoke-WithEnv @{ PATH = $advisorBin } { & $ps -NoProfile -ExecutionPolicy Bypass -File $advisorLauncher }
    $advisorInstructions = [IO.File]::ReadAllText((Join-Path $sb.Repo 'codex\advisor.md')).Trim() -replace '\s+', ' '
    Check 'Advisor launcher starts Codex with fixed read-only options and instructions' ($LASTEXITCODE -eq 0 -and
        $launch -match '--no-daemon --sandbox read-only --ask-for-approval never' -and
        ($launch -join "`n").Contains("developer_instructions=$advisorInstructions"))
    $advisorSkill = Join-Path $agentsHome 'skills\review-claude'
    & $ps @codexArgs -Advisor -DryRun | Out-Null
    Check 'Advisor preview leaves skills absent' ($LASTEXITCODE -eq 0 -and -not (Test-Path $advisorSkill))
    & $ps @codexArgs -Advisor | Out-Null
    $advisorExit = $LASTEXITCODE
    $installedPolicies = @('advise', 'review-claude', 'prompt', 'review-push') | ForEach-Object {
        $dir = Join-Path $agentsHome "skills\$_"
        (Test-Path (Join-Path $dir 'SKILL.md')) -and
            ((Read-TextFile (Join-Path $dir 'agents\openai.yaml')) -match 'allow_implicit_invocation: false')
    }
    Check 'Advisor sync installs four explicit skills and preserves Codex settings' ($advisorExit -eq 0 -and
        $false -notin $installedPolicies -and (Read-TextFile $settings) -ceq 'personal settings')
    $reader = Join-Path $advisorSkill 'Get-ClaudeResponses.ps1'
    Check 'Fresh Advisor install has no transcript script' (-not (Test-Path -LiteralPath $reader))

    & $ps -NoProfile -ExecutionPolicy Bypass -File $restore -CodexRoot $agentsHome -Latest | Out-Null
    Check 'Advisor skills roll back through existing Codex restore' ($LASTEXITCODE -eq 0 -and
        -not (Test-Path (Join-Path $advisorSkill 'SKILL.md')) -and (Test-Path $debugSkill))

    $legacySource = Join-Path $sb.Repo 'codex\skills\review-claude\Get-ClaudeResponses.ps1'
    Write-TextFile $legacySource '# previous reader'
    & $ps @codexArgs -Advisor | Out-Null
    Check 'Legacy Advisor fixture installed the reader' ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $reader))
    Remove-Item -LiteralPath $legacySource
    $previewReader = & $ps @codexArgs -Advisor -DryRun 6>&1
    Check 'Advisor preview reports retirement and keeps the reader' ($LASTEXITCODE -eq 0 -and
        (Test-Path -LiteralPath $reader) -and ($previewReader -join "`n") -match 'remove skills/review-claude/Get-ClaudeResponses\.ps1')
    Write-TextFile $reader '# personal reader edit'
    & $ps @codexArgs -Advisor | Out-Null
    Check 'Advisor preserves a locally changed reader' ($LASTEXITCODE -eq 2 -and
        (Read-TextFile $reader) -ceq '# personal reader edit')
    Write-TextFile $reader '# previous reader'
    & $ps @codexArgs -Advisor | Out-Null
    Check 'Advisor upgrade retires the unchanged reader' ($LASTEXITCODE -eq 0 -and -not (Test-Path -LiteralPath $reader))
    & $ps -NoProfile -ExecutionPolicy Bypass -File $restore -CodexRoot $agentsHome -Latest | Out-Null
    Check 'Advisor rollback restores the retired reader' ($LASTEXITCODE -eq 0 -and
        (Read-TextFile $reader) -ceq '# previous reader')

    Write-Host '== validate rejects skills named after built-in commands (#3)'
    $vr = Join-Path $work 'validate-repo'
    New-Item -ItemType Directory -Path $vr | Out-Null
    # Copy only what git would publish (tracked, plus untracked files that aren't
    # ignored), as CI sees it: local ignored files such as eval results must not
    # reach validate's content checks.
    $published = Invoke-Git -RepoRoot $repoRoot -Arguments @('ls-files', '--cached', '--others', '--exclude-standard')
    foreach ($rel in @($published.Output | Where-Object { $_ })) {
        $srcFile = Join-Path $repoRoot (ConvertTo-NativeRel $rel)
        if (-not (Test-Path -LiteralPath $srcFile -PathType Leaf)) { continue }
        $dstFile = Join-Path $vr (ConvertTo-NativeRel $rel)
        $dstDir = Split-Path -Parent $dstFile
        if (-not (Test-Path -LiteralPath $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
        Copy-Item -LiteralPath $srcFile -Destination $dstFile
    }
    Check 'the validate copy leaves out gitignored files' (-not (Test-Path -LiteralPath (Join-Path $vr 'evals\results')))
    $ps = (Get-Process -Id $PID).Path
    & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly | Out-Null
    Check 'validate passes on a clean copy' ($LASTEXITCODE -eq 0)
    $noteRepo = Join-Path $work 'note-publish'
    Copy-Item -LiteralPath $vr -Destination $noteRepo -Recurse
    $git = Invoke-Git -RepoRoot $noteRepo -Arguments @('init', '--quiet', '--template=')
    if ($git.Code -ne 0) { throw "Could not initialize note fixture: $($git.Output -join ' ')" }
    Write-TextFile (Join-Path $noteRepo '.vult-handoff.md') '<!-- handoff -->'
    $git = Invoke-Git -RepoRoot $noteRepo -Arguments @('check-ignore', '-q', '--', '.vult-handoff.md')
    Check 'the per-worktree note is ignored' ($git.Code -eq 0)
    $git = Invoke-Git -RepoRoot $noteRepo -Arguments @('add', '--force', '--', '.vult-handoff.md')
    if ($git.Code -ne 0) { throw "Could not stage note in fixture: $($git.Output -join ' ')" }
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $noteRepo 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate rejects a force-added handoff note' ($LASTEXITCODE -eq 1 -and $out -match '\.vult-handoff\.md must not be committed')
    $shipDir = Join-Path $vr 'claude\skills\ship'
    New-Item -ItemType Directory -Path $shipDir | Out-Null
    Write-TextFile (Join-Path $shipDir 'SKILL.md') "---`nname: ship`ndescription: clashes with a built-in`n---`n"
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate fails on a built-in name' ($LASTEXITCODE -eq 1)
    Check 'failure names the conflict' ($out -match 'skills/ship: conflicts with a built-in')
    Remove-Item -LiteralPath $shipDir -Recurse -Force

    Write-Host '== validate keeps side-effect skills user-invoked and documented'
    $shipSkill = Join-Path $vr 'claude\skills\vult-ship\SKILL.md'
    $shipText = Read-TextFile $shipSkill
    Write-TextFile $shipSkill ($shipText -replace 'disable-model-invocation: true\r?\n', '')
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate fails on a model-invocable side-effect skill' ($LASTEXITCODE -eq 1 -and $out -match "skills/vult-ship: skills with side effects need 'disable-model-invocation: true'")
    Write-TextFile $shipSkill $shipText
    $globalMd = Join-Path $vr 'claude\CLAUDE.md'
    $globalMdText = Read-TextFile $globalMd
    Write-TextFile $globalMd ($globalMdText.Replace('`/resume-project`', 'resume-project'))
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate fails on a skill missing from the global CLAUDE.md' ($LASTEXITCODE -eq 1 -and $out -match 'claude/CLAUDE.md does not list /resume-project')
    Write-TextFile $globalMd ($globalMdText + ("`n- padding line" * 40))
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate fails when the rendered instructions outgrow their line budget' ($LASTEXITCODE -eq 1 -and $out -match 'Rendered Claude instructions have \d+ lines \(limit \d+\)')
    Write-TextFile $globalMd $globalMdText
    $promptSkill = Join-Path $vr 'claude\skills\prompt\SKILL.md'
    $promptText = Read-TextFile $promptSkill
    Write-TextFile $promptSkill ($promptText -replace 'disable-model-invocation: true\r?\n', '')
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate keeps /prompt user-invoked' ($LASTEXITCODE -eq 1 -and $out -match "skills/prompt: skills with side effects need")
    Write-TextFile $promptSkill $promptText
    & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly | Out-Null
    Check 'validate passes again after restoring' ($LASTEXITCODE -eq 0)

    Write-Host '== validate rejects personal email addresses (#8)'
    $mailFile = Join-Path $vr 'docs-note.md'
    Write-TextFile $mailFile ("Contact jane.doe" + "@acme-corp.net for access.`n")
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly 6>&1 2>&1 | Out-String
    Check 'validate fails on a personal email' ($LASTEXITCODE -eq 1 -and $out -match 'docs-note.md: contains an email address')
    Check 'the address is masked in the output' ($out -notmatch 'jane\.doe')
    Write-TextFile $mailFile ("Commits: 1+someone" + "@users.noreply.github.com, tests: a" + "@example.com, b" + "@docs.example.org`n" +
        "SSH: git" + "@github.com:owner/repo.git, placeholder: c" + "@contoso.test, d" + "@host.invalid, asset: icon" + "@2x.png`n")
    & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -RepoOnly | Out-Null
    Check 'noreply, example, reserved, SSH and asset names are allowed' ($LASTEXITCODE -eq 0)
    Remove-Item -LiteralPath $mailFile

    Write-Host '== validate counts every warning it prints (#5)'
    # Fake tools on a controlled PATH: claude is older than the tested version,
    # pwsh and winget are absent (optional, so information only).
    $fake = New-FakeTools (Join-Path $work 'fake-old') -ClaudeVersion '2.0.0'
    $sb = New-Sandbox 'warncount'
    [void](Install $sb)
    $out = Invoke-WithEnv @{ Path = $fake; CLAUDE_CONFIG_DIR = $sb.Home; LOCALAPPDATA = (Join-Path $work 'empty'); APPDATA = (Join-Path $work 'empty') } {
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') 6>&1 2>&1 | Out-String
    }
    $code = $LASTEXITCODE
    $printed = ([regex]::Matches($out, '\[warn\]')).Count
    Check 'old Claude Code is a warning' ($out -match 'older than the tested version')
    # (PowerShell 7 puts its own folder on PATH, so check winget, absent in both.)
    Check 'missing optional tool is information, not a warning' ($out -match 'winget not found \(optional\)' -and $out -notmatch '\[warn\][^\n]*(pwsh|winget)')
    Check 'summary counts the printed warnings' ($out -match 'passed with 1 warning\(s\)' -and $printed -eq 2)
    Check 'warnings alone exit 0' ($code -eq 0)
    Invoke-WithEnv @{ Path = $fake; CLAUDE_CONFIG_DIR = $sb.Home; LOCALAPPDATA = (Join-Path $work 'empty'); APPDATA = (Join-Path $work 'empty') } {
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') -Strict | Out-Null
    }
    Check '-Strict exits 2 on warnings' ($LASTEXITCODE -eq 2)

    Write-Host '== Claude Code sign-in check tolerates extra output (#12)'
    Check 'plain JSON, signed in' ((Get-ClaudeLoggedIn '{"loggedIn":true}') -eq $true)
    Check 'plain JSON, signed out' ((Get-ClaudeLoggedIn '{"loggedIn":false}') -eq $false)
    Check 'notice before the JSON' ((Get-ClaudeLoggedIn "Update installed, restart to apply`n{`n  `"loggedIn`": true`n}") -eq $true)
    Check 'notice after the JSON' ((Get-ClaudeLoggedIn "{`"loggedIn`":true}`nA new version is available") -eq $true)
    Check 'malformed JSON is unreadable' ($null -eq (Get-ClaudeLoggedIn '{"loggedIn":'))
    Check 'JSON without loggedIn is unreadable' ($null -eq (Get-ClaudeLoggedIn '{"authMethod":"none"}'))
    Check 'non-boolean loggedIn is unreadable' ($null -eq (Get-ClaudeLoggedIn '{"loggedIn":"true"}'))
    Check 'plain text is unreadable' ($null -eq (Get-ClaudeLoggedIn 'Not logged in. Run claude auth login to authenticate.'))
    Check 'empty output is unreadable' ($null -eq (Get-ClaudeLoggedIn ''))

    # Each shim is a fake claude.cmd. It answers `auth status` only when --json
    # is passed (otherwise text, as Claude Code does), so the flag is covered too.
    $authCases = @{
        'stderr-notice' = @('echo Update installed, restart to apply 1>&2', 'echo {"loggedIn":true}', 'exit /b 0')
        'stdout-notice' = @('echo Claude Code has been updated.', 'echo {"loggedIn":true}', 'exit /b 0')
        'signed-out'    = @('echo {"loggedIn":false,"authMethod":"none"}', 'exit /b 1')
        'malformed'     = @('echo {"loggedIn":', 'exit /b 0')
        'crash'         = @('echo Error: cannot read configuration 1>&2', 'exit /b 1')
        'silent'        = @('exit /b 3')
    }
    $authPath = @{}
    foreach ($k in $authCases.Keys) {
        $d = Join-Path (Join-Path $work 'fake-auth') $k
        [void](New-FakeTools $d)
        $body = @('@echo off', 'if "%~1"=="--version" (echo 9.9.9 Claude Code& exit /b 0)', 'if not "%~3"=="--json" (echo Signed in with text output& exit /b 0)') + $authCases[$k]
        Write-TextFile (Join-Path $d 'claude.cmd') (($body -join "`r`n") + "`r`n")
        $authPath[$k] = "$d;$(Join-Path $env:SystemRoot 'System32')"
    }
    $authOf = { param([string]$Case) Invoke-WithEnv @{ Path = $authPath[$Case] } { Get-ClaudeAuthStatus } }
    Check 'stderr notice with loggedIn true: signed in' ((& $authOf 'stderr-notice').State -eq 'signed-in')
    Check 'Test-ClaudeAuth true despite a stderr notice' ((Invoke-WithEnv @{ Path = $authPath['stderr-notice'] } { Test-ClaudeAuth }) -eq $true)
    Check 'stdout notice with loggedIn true: signed in' ((& $authOf 'stdout-notice').State -eq 'signed-in')
    Check 'loggedIn false with exit 1: signed out' ((& $authOf 'signed-out').State -eq 'signed-out')
    $st = & $authOf 'malformed'
    Check 'malformed output: unknown, not signed out' ($st.State -eq 'unknown' -and $st.Detail -eq 'exit code 0, output not readable')
    Check 'malformed output: stdout is not quoted' ($st.Detail -notmatch 'loggedIn')
    $st = & $authOf 'crash'
    Check 'command failure: unknown with the error' ($st.State -eq 'unknown' -and $st.Detail -match 'exit code 1: Error: cannot read configuration')
    $st = & $authOf 'silent'
    Check 'no output: unknown with the exit code' ($st.State -eq 'unknown' -and $st.Detail -eq 'exit code 3, no output')
    Check 'Test-ClaudeAuth false when the check fails' (-not (Invoke-WithEnv @{ Path = $authPath['crash'] } { Test-ClaudeAuth }))

    foreach ($case in @(
            @{ Name = 'stderr-notice'; Expect = 'Claude Code signed in'; Warns = 0 },
            @{ Name = 'signed-out'; Expect = 'Claude Code not signed in'; Warns = 1 },
            @{ Name = 'crash'; Expect = 'Could not check Claude Code sign-in \(exit code 1: Error: cannot read configuration\)'; Warns = 1 })) {
        $out = Invoke-WithEnv @{ Path = $authPath[$case.Name]; CLAUDE_CONFIG_DIR = $sb.Home; LOCALAPPDATA = (Join-Path $work 'empty'); APPDATA = (Join-Path $work 'empty') } {
            & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') 6>&1 2>&1 | Out-String
        }
        $summary = 'Validation passed \(0 warnings\)'
        if ($case.Warns -gt 0) { $summary = "passed with $($case.Warns) warning\(s\)" }
        Check "validate, $($case.Name): reports '$($case.Expect -replace '\\', '')'" ($out -match $case.Expect)
        Check "validate, $($case.Name): counts $($case.Warns) warning(s)" ($out -match $summary)
    }

    Write-Host '== PATH helpers (#6)'
    Check 'adds a missing entry' ((Add-PathEntry 'C:\a;C:\b' 'C:\c') -eq 'C:\a;C:\b;C:\c')
    Check 'adds to an empty PATH' ((Add-PathEntry '' 'C:\c') -eq 'C:\c')
    Check 'drops empty segments when adding' ((Add-PathEntry 'C:\a;;C:\b;' 'C:\c') -eq 'C:\a;C:\b;C:\c')
    Check 'case and trailing slash are equivalent' ((Add-PathEntry 'C:\A\Bin\;C:\b' 'c:\a\bin') -eq 'C:\A\Bin\;C:\b')
    Check '%VAR% entries match their expansion' (Test-PathContains '%USERPROFILE%\.local\bin' (Join-Path $env:USERPROFILE '.local\bin'))
    $key = "HKCU:\Software\claude-config-tests\$([guid]::NewGuid().ToString('N'))"
    try {
        New-Item -Path $key -Force | Out-Null
        New-ItemProperty -LiteralPath $key -Name Path -Value '%SystemRoot%\x;C:\y' -PropertyType ExpandString | Out-Null
        Check 'user PATH add reports a change' (Add-UserPathEntry -Entry 'C:\z' -RegistryKey $key)
        Check 'user PATH keeps %VAR% unexpanded' ((Get-UserPathRaw $key) -eq '%SystemRoot%\x;C:\y;C:\z')
        Check 'user PATH stays REG_EXPAND_SZ' ((Get-Item -LiteralPath $key).GetValueKind('Path') -eq 'ExpandString')
        Check 'user PATH add is idempotent' (-not (Add-UserPathEntry -Entry 'C:\Z\' -RegistryKey $key))
        Check 'dry run reports without writing' ((Add-UserPathEntry -Entry 'C:\w' -RegistryKey $key -DryRun $true) -and (Get-UserPathRaw $key) -notmatch 'w$')
        $oldPath = $env:Path
        try {
            $env:Path = 'C:\session-only'
            Update-SessionPath $key
            Check 'session refresh keeps session entries first' ($env:Path.StartsWith('C:\session-only;'))
            Check 'session refresh adds user entries' ($env:Path -match [regex]::Escape('C:\z'))
        } finally { $env:Path = $oldPath }
    } finally { Remove-Item -LiteralPath (Split-Path -Parent $key) -Recurse -Force -ErrorAction SilentlyContinue }

    Write-Host '== attached commands (#6)'
    Check 'plain arguments unquoted' ((ConvertTo-ArgumentString @('auth', '--web')) -eq 'auth --web')
    Check 'spaces quoted' ((ConvertTo-ArgumentString @('a b')) -eq '"a b"')
    Check 'trailing backslash doubled inside quotes' ((ConvertTo-ArgumentString @('C:\a b\')) -eq '"C:\a b\\"')
    Check 'embedded quote escaped' ((ConvertTo-ArgumentString @('say "hi"')) -eq '"say \"hi\""')
    $fakeGit = Join-Path (Join-Path $work 'fake-old') 'git.cmd'
    Check 'attached command returns exit 0' ((Invoke-Attached $fakeGit @('--version')) -eq 0)
    Check 'attached command returns non-zero exit' ((Invoke-Attached $fakeGit @('nope')) -eq 1)

    Write-Host '== Claude Code installation detection (#6)'
    $fx = Join-Path $work 'detect'
    $fxProfile = Join-Path $fx 'profile'; $fxLocal = Join-Path $fx 'local'; $fxRoaming = Join-Path $fx 'roaming'; $fxPf = Join-Path $fx 'pf'
    foreach ($d in @($fxProfile, $fxLocal, $fxRoaming, $fxPf)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    $detect = { Find-ClaudeInstallations -UserProfile $fxProfile -LocalAppData $fxLocal -AppData $fxRoaming -ProgramFiles $fxPf }
    Check 'nothing installed: nothing found' (@(& $detect).Count -eq 0)
    New-Item -ItemType Directory -Path (Join-Path $fxProfile '.local\bin') -Force | Out-Null
    Write-TextFile (Join-Path $fxProfile '.local\bin\claude.exe') 'x'
    $found = @(& $detect)
    Check 'native install found' ($found.Count -eq 1 -and $found[0].Kind -eq 'native')
    New-Item -ItemType Directory -Path (Join-Path $fxLocal 'Microsoft\WinGet\Packages\Anthropic.ClaudeCode_Microsoft.Winget.Source_8wekyb3d8bbwe') -Force | Out-Null
    $found = @(& $detect)
    Check 'winget package folder found (user)' (@($found | Where-Object { $_.Kind -eq 'winget' -and $_.Scope -eq 'user' }).Count -eq 1)
    New-Item -ItemType Directory -Path (Join-Path $fxLocal 'Microsoft\WinGet\Links') -Force | Out-Null
    Write-TextFile (Join-Path $fxLocal 'Microsoft\WinGet\Links\claude.exe') 'x'
    $found = @(& $detect)
    Check 'winget link preferred and not duplicated' (@($found | Where-Object { $_.Kind -eq 'winget' }).Count -eq 1 -and @($found | Where-Object { $_.Kind -eq 'winget' })[0].Path -match 'Links')
    New-Item -ItemType Directory -Path (Join-Path $fxPf 'WinGet\Links') -Force | Out-Null
    Write-TextFile (Join-Path $fxPf 'WinGet\Links\claude.exe') 'x'
    New-Item -ItemType Directory -Path (Join-Path $fxRoaming 'npm') -Force | Out-Null
    Write-TextFile (Join-Path $fxRoaming 'npm\claude.cmd') 'x'
    $found = @(& $detect)
    Check 'machine winget and npm found' (@($found | Where-Object { $_.Scope -eq 'machine' }).Count -eq 1 -and @($found | Where-Object { $_.Kind -eq 'npm' }).Count -eq 1)
    New-Item -ItemType Directory -Path (Join-Path $fxLocal 'Microsoft\WinGet\Packages\Other.Tool_x') -Force | Out-Null
    Check 'unrelated winget package ignored' (@(& $detect).Count -eq 4)

    Write-Host '== validate warns about a WinGet copy of Claude Code (#6)'
    $fakeNew = New-FakeTools (Join-Path $work 'fake-new')
    $out = Invoke-WithEnv @{ Path = $fakeNew; CLAUDE_CONFIG_DIR = $sb.Home; LOCALAPPDATA = $fxLocal; APPDATA = (Join-Path $work 'empty') } {
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $vr 'scripts\validate.ps1') 6>&1 2>&1 | Out-String
    }
    Check 'winget copy reported' ($out -match 'also installed via winget')
    Check 'winget copy counted' ($out -match 'passed with 1 warning\(s\)')

    Write-Host '== setup.cmd end to end (#6)'
    # Fake tools that are installed and signed in, a fake native Claude Code in
    # a scratch profile, and a scratch registry key instead of the user PATH.
    # setup.cmd always runs Windows PowerShell 5.1, so under PowerShell 7 this
    # also covers starting 5.1 from a 7 session.
    $sx = Join-Path $work 'setup'
    $sxProfile = Join-Path $sx 'profile'; $sxLocal = Join-Path $sx 'local'
    New-Item -ItemType Directory -Path (Join-Path $sxProfile '.local\bin') -Force | Out-Null
    New-Item -ItemType Directory -Path $sxLocal -Force | Out-Null
    Write-TextFile (Join-Path $sxProfile '.local\bin\claude.exe') 'placeholder'
    $sxHome = Join-Path $sx 'claude-home'
    $sxKey = "HKCU:\Software\claude-config-tests\$([guid]::NewGuid().ToString('N'))"
    $elevated = Test-IsElevated
    $okCode = 0; if ($elevated) { $okCode = 2 }   # running elevated is a warning (CI runners are)
    $setupEnv = @{ Path = $fakeNew; CLAUDE_CONFIG_DIR = $sxHome; USERPROFILE = $sxProfile; LOCALAPPDATA = $sxLocal; APPDATA = (Join-Path $work 'empty') }
    $runSetup = {
        param([string[]]$Extra)
        $argList = @('/c', (Join-Path $vr 'setup.cmd'), '-NonInteractive', '-PathRegistryKey', $sxKey) + $Extra
        Invoke-WithEnv $setupEnv { & cmd.exe @argList 2>&1 | Out-String }
    }
    try {
        $out = & $runSetup @('-DryRun')
        Check 'dry run exits 0' ($LASTEXITCODE -eq 0)
        Check 'dry run installs nothing' (-not (Test-Path $sxHome))
        Check 'dry run leaves PATH alone' (-not (Test-Path $sxKey))
        Check 'dry run says what it would add' ($out -match '\(dry run\) added .*\.local\\bin to your user PATH')

        $out = & $runSetup @()
        Check "setup exits $okCode" ($LASTEXITCODE -eq $okCode)
        Check 'setup installed the configuration' (Test-Path (Join-Path $sxHome 'skills\vult-ship\SKILL.md'))
        Check 'setup added the native bin to user PATH' (Test-PathContains (Get-UserPathRaw $sxKey) (Join-Path $sxProfile '.local\bin'))
        Check 'setup reports sign-in state' ($out -match 'GitHub CLI signed in' -and $out -match 'Claude Code signed in' -and $out -match 'git identity configured')
        Check 'setup validated' ($out -match 'Validation passed')
        $warnLines = @([regex]::Matches($out, '\[warn\][^\r\n]*') | ForEach-Object { $_.Value } | Where-Object { $_ -notmatch 'administrator|finished with' })
        Check 'setup has no unexpected warnings' ($warnLines.Count -eq 0)
        if ($warnLines.Count -gt 0) { Write-Host ($warnLines -join "`n") }

        $out = & $runSetup @()
        Check "rerun exits $okCode" ($LASTEXITCODE -eq $okCode)
        Check 'rerun changes nothing' ($out -match 'Already up to date' -and $out -notmatch 'to your user PATH')
        Check 'rerun does not duplicate the PATH entry' (@((Get-UserPathRaw $sxKey) -split ';' | Where-Object { $_ -like '*.local\bin' }).Count -eq 1)

        # Claude Code sign-in states in setup (#12): signed out is reported with
        # the sign-in command; a failed check is reported as such, never as
        # signed out, and no sign-in is offered for it.
        foreach ($case in @(
                @{ Name = 'signed-out'; Expect = 'Claude Code not signed in\. Run: claude auth login'; Absent = 'Could not check' },
                @{ Name = 'crash'; Expect = 'Could not check Claude Code sign-in \(exit code 1: Error: cannot read configuration\)'; Absent = 'not signed in|Sign in to Claude Code' })) {
            $caseEnv = $setupEnv.Clone(); $caseEnv['Path'] = $authPath[$case.Name]
            $argList = @('/c', (Join-Path $vr 'setup.cmd'), '-NonInteractive', '-NoInstall', '-PathRegistryKey', $sxKey)
            $out = Invoke-WithEnv $caseEnv { & cmd.exe @argList 2>&1 | Out-String }
            Check "setup, $($case.Name): exits 2 with the warning" ($LASTEXITCODE -eq 2 -and $out -match $case.Expect)
            Check "setup, $($case.Name): no other Claude sign-in message" ($out -notmatch $case.Absent)
        }

        New-Item -ItemType Directory -Path (Join-Path $sxLocal 'Microsoft\WinGet\Links') -Force | Out-Null
        Write-TextFile (Join-Path $sxLocal 'Microsoft\WinGet\Links\claude.exe') 'x'
        $out = & $runSetup @()
        Check 'conflict: exits 2' ($LASTEXITCODE -eq 2)
        Check 'conflict: reported with the remove command' ($out -match 'winget uninstall --id Anthropic.ClaudeCode')
        Check 'conflict: nothing removed without confirmation' (Test-Path (Join-Path $sxLocal 'Microsoft\WinGet\Links\claude.exe'))

        $out = & $runSetup @('-Yes')
        Check '-Yes: removal still not done without an explicit answer' ((Test-Path (Join-Path $sxLocal 'Microsoft\WinGet\Links\claude.exe')) -and $out -match 'was kept|Remove it with')

        $out = & $runSetup @('-NoInstall', '-SkipAuth')
        Check '-NoInstall -SkipAuth runs without prompting' ($LASTEXITCODE -eq 2 -and $out -match 'Sign-in \(skipped\)')
        Remove-Item -LiteralPath $sxKey -Recurse -Force
        $out = & $runSetup @('-NoInstall', '-SkipAuth')
        Check '-NoInstall reports PATH instead of changing it' ((-not (Test-Path $sxKey)) -and $out -match 'is not on your user PATH')
    } finally {
        Remove-Item -LiteralPath (Split-Path -Parent $sxKey) -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host '== install.ps1 end to end (#8)'
    # Clones a throwaway git repo built from this working tree with real git;
    # the other tools are the signed-in fakes, minus the fake git.
    $src = Join-Path $work 'install-src'
    Copy-Item -LiteralPath $vr -Destination $src -Recurse
    # Prefer Git's cmd launcher; its internal binaries need sibling folders on PATH.
    $gits = @(Get-Command git -All -CommandType Application)
    $realGit = @($gits | Where-Object { $_.Source -like '*\cmd\git.exe' } | Select-Object -First 1)
    if ($realGit.Count -eq 0) { $realGit = @($gits | Select-Object -First 1) }
    $realGit = $realGit[0].Source
    foreach ($a in @(@('init', '-q'), @('add', '-A'), @('-c', 'user.name=test', '-c', 'user.email=test@example.com', 'commit', '-q', '-m', 'snapshot'))) {
        [void](Invoke-Exe -FilePath $realGit -Arguments (@('-C', $src) + $a))
    }
    $noGit = Join-Path $work 'fake-nogit'
    [void](New-FakeTools $noGit)
    Remove-Item -LiteralPath (Join-Path $noGit 'git.cmd')
    $ix = Join-Path $work 'install'
    $ixProfile = Join-Path $ix 'profile'
    New-Item -ItemType Directory -Path (Join-Path $ixProfile '.local\bin') -Force | Out-Null
    Write-TextFile (Join-Path $ixProfile '.local\bin\claude.exe') 'placeholder'
    $ixClone = Join-Path $ix 'repos\claude-config'
    $ixKey = "HKCU:\Software\claude-config-tests\$([guid]::NewGuid().ToString('N'))"
    $ixEnv = @{ Path = "$noGit;$(Split-Path -Parent $realGit);$(Join-Path $env:SystemRoot 'System32')"; CLAUDE_CONFIG_DIR = (Join-Path $ix 'claude-home'); USERPROFILE = $ixProfile; LOCALAPPDATA = (Join-Path $work 'empty'); APPDATA = (Join-Path $work 'empty') }
    $runInstall = {
        param([string]$Target, [string[]]$Extra, [string]$Repository = $src)
        $argList = @('-NoProfile', '-ExecutionPolicy', 'RemoteSigned', '-File', (Join-Path $src 'install.ps1'), '-NonInteractive')
        if ($Target) { $argList += @('-Path', $Target) }
        if ($Repository) { $argList += @('-Repository', $Repository) }
        $argList += $Extra
        # git writes progress to stderr; under 5.1 with Stop, 2>&1 would throw on it.
        $ErrorActionPreference = 'Continue'
        Invoke-WithEnv $ixEnv { & $ps @argList 2>&1 | Out-String }
    }
    try {
        $out = & $runInstall $ixClone @('-DryRun')
        Check 'install dry run exits 0 and clones nothing' ($LASTEXITCODE -eq 0 -and -not (Test-Path $ixClone) -and $out -match '\(dry run\) would run: git clone')

        $out = & $runInstall $ixClone @('-SkipAuth', '-PathRegistryKey', $ixKey)
        $ixCode = $LASTEXITCODE
        Check "install exits with setup's code ($okCode)" ($ixCode -eq $okCode)
        Check 'install cloned the repo' (Test-Path (Join-Path $ixClone '.git'))
        Check 'install ran setup with passed-through arguments' ($out -match 'Sign-in \(skipped\)' -and $out -match 'Setup (complete|finished)')
        Check 'install left configuration installed' (Test-Path (Join-Path $ix 'claude-home\skills\vult-ship\SKILL.md'))

        $out = & $runInstall $ixClone @('-SkipAuth', '-PathRegistryKey', $ixKey)
        Check 'install rerun reuses the clone' ($LASTEXITCODE -eq $okCode -and $out -match 'Using the existing clone' -and $out -notmatch '==> Cloning')

        $other = Join-Path $ix 'occupied'
        New-Item -ItemType Directory -Path $other | Out-Null
        Write-TextFile (Join-Path $other 'keep.txt') 'mine'
        $out = & $runInstall $other @()
        Check 'install refuses a non-empty folder' ($LASTEXITCODE -eq 1 -and $out -match 'is not an agent-config clone' -and (Test-Path (Join-Path $other 'keep.txt')))

        $partial = Join-Path $ix 'partial'
        New-Item -ItemType Directory -Path (Join-Path $partial '.git') -Force | Out-Null
        $out = & $runInstall $partial @()
        Check 'install reports an unreadable clone with git''s reason' ($LASTEXITCODE -eq 1 -and $out -match 'git cannot read the clone')

        $foreign = Join-Path $ix 'foreign'
        [void](Invoke-Exe -FilePath $realGit -Arguments @('clone', '-q', $src, $foreign))
        [void](Invoke-Exe -FilePath $realGit -Arguments @('-C', $foreign, 'remote', 'set-url', 'origin', 'https://example.com/someone-else/repo.git'))
        $out = & $runInstall $foreign @()
        Check 'install refuses a clone of another repository' ($LASTEXITCODE -eq 1 -and $out -match 'is a clone of' -and $out -notmatch 'Running ')

        $out = & $runInstall $ixClone @('-NoInstall', '-SkipAuth', '-PathRegistryKey', $ixKey)
        Check 'install passes -NoInstall on to setup' ($out -match 'setup.cmd.*-NoInstall')

        $newUrl = 'https://github.com/vult-systems/agent-config.git'
        $oldUrl = 'https://github.com/vult-systems/claude-config.git'
        $preferredClone = Join-Path $ixProfile 'repos\agent-config'
        $legacyClone = Join-Path $ixProfile 'repos\claude-config'
        $out = & $runInstall '' @('-DryRun') ''
        Check 'install previews the new URL and checkout directory on a fresh profile' ($LASTEXITCODE -eq 0 -and
            $out.Contains("git clone $newUrl `"$preferredClone`"") -and -not (Test-Path $preferredClone))

        New-Item -ItemType Directory -Path (Split-Path -Parent $legacyClone) | Out-Null
        [void](Invoke-Exe -FilePath $realGit -Arguments @('clone', '-q', $src, $legacyClone))
        [void](Invoke-Exe -FilePath $realGit -Arguments @('-C', $legacyClone, 'remote', 'set-url', 'origin', $oldUrl))
        $out = & $runInstall '' @('-DryRun', '-NoInstall', '-SkipAuth') ''
        Check 'install reuses the legacy default clone with its old URL' ($LASTEXITCODE -eq 0 -and
            $out -match 'Using the existing clone' -and $out.Contains((Join-Path $legacyClone 'setup.cmd')) -and -not (Test-Path $preferredClone))

        [void](Invoke-Exe -FilePath $realGit -Arguments @('clone', '-q', $src, $preferredClone))
        [void](Invoke-Exe -FilePath $realGit -Arguments @('-C', $preferredClone, 'remote', 'set-url', 'origin', $newUrl))
        $out = & $runInstall '' @('-DryRun', '-NoInstall', '-SkipAuth') $oldUrl
        Check 'install prefers the new checkout and accepts the old URL for it' ($LASTEXITCODE -eq 0 -and
            $out -match 'Using the existing clone' -and $out.Contains((Join-Path $preferredClone 'setup.cmd')))
    } finally {
        Remove-Item -LiteralPath (Split-Path -Parent $ixKey) -Recurse -Force -ErrorAction SilentlyContinue
    }
} catch {
    $script:failed++
    Write-Host "  [FAIL] unexpected error: $($_.Exception.Message)`n$($_.ScriptStackTrace)" -ForegroundColor Red
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "PowerShell $($PSVersionTable.PSVersion): $($script:passed) passed, $($script:failed) failed"
exit $script:failed
