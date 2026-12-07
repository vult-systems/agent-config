<#
.SYNOPSIS
    Runs the behavioural evals against this repository's skills and global CLAUDE.md.

.DESCRIPTION
    Eval runs are isolated: Claude Code loads no CLAUDE.md in them. This script
    assembles a temporary plugin from claude/skills, puts the global and project
    CLAUDE.md into each case through append_system_prompt, builds each case's
    scaffold script from evals/fixture, runs `claude plugin eval`, prints a
    summary and removes the temporary files. Results go to evals/results/
    (not committed). Reports stay local (--no-publish).

    Maintainer tool. It spends API credit on your Claude account; the default
    cost ceiling is 10 USD. Cases that need a shell are manual acceptance checks.

.EXAMPLE
    .\evals\Run-Evals.ps1                    # all cases, working tree
    .\evals\Run-Evals.ps1 -Case auto-*       # matching cases only
    .\evals\Run-Evals.ps1 -Ref v1.0.0-rc.6   # the same cases against an earlier version
#>
[CmdletBinding()]
param(
    [string]$Ref = '',
    [string[]]$Case = @('*'),
    [int]$Runs = 0,
    [double]$MaxCostUsd = 10,
    [string]$Model = '',
    # Keep each run's trace and a list of the files it changed in its workspace
    # (compared as text with the fixture) under the results folder.
    [switch]$KeepTraces
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path (Join-Path $repo 'scripts') 'ClaudeConfig.psm1') -Force
$evalsDir = Join-Path $repo 'evals'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$label = 'working-tree'
if ($Ref) { $label = $Ref -replace '[^A-Za-z0-9._-]', '_' }
$work = Join-Path ([IO.Path]::GetTempPath()) ("claude-config-evals-$stamp-$label-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
$plugin = Join-Path $work 'plugin'
$results = Join-Path (Join-Path $evalsDir 'results') "$stamp-$label"

function Write-Utf8([string]$Path, [string]$Text) {
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($Path, ($Text -replace "`r`n", "`n"), (New-Object System.Text.UTF8Encoding($false)))
}

function Expand-Placeholder([string]$Yaml, [string]$Name, [string]$Value) {
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($Yaml -replace "`r`n", "`n") -split "`n") {
        $m = [regex]::Match($line, '^(\s*)\{\{' + $Name + '\}\}\s*$')
        if ($m.Success) {
            foreach ($v in ($Value -replace "`r`n", "`n").TrimEnd("`n") -split "`n") { $lines.Add($m.Groups[1].Value + $v) }
        } else { $lines.Add($line) }
    }
    return ($lines -join "`n")
}

function New-Scaffold([string]$FixtureDir, [string]$ProjectInstructions) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("#!/usr/bin/env bash`nset -euo pipefail`n")
    foreach ($f in (Get-FixtureFile $FixtureDir)) {
        $rel = $f.FullName.Substring($FixtureDir.Length + 1).Replace('\', '/')
        $text = [IO.File]::ReadAllText($f.FullName)
        if ($rel -eq 'CLAUDE.md') { $text = $ProjectInstructions }
        $parent = [IO.Path]::GetDirectoryName($rel)
        if ($parent) { [void]$sb.Append("mkdir -p '" + $parent.Replace('\', '/') + "'`n") }
        [void]$sb.Append("cat > '$rel' <<'EOF_FIXTURE'`n" + ($text -replace "`r`n", "`n").TrimEnd("`n") + "`nEOF_FIXTURE`n")
    }
    [void]$sb.Append("git init -q -b main`ngit add -A`ngit -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m 'ShotTrack'`n")
    return $sb.ToString()
}

# Fixture files to bake into the scaffold: no Python caches from local runs.
function Get-FixtureFile([string]$FixtureDir) {
    return @(Get-ChildItem -LiteralPath $FixtureDir -Recurse -File | Where-Object {
        $_.FullName -notmatch '[\\/]__pycache__[\\/]' -and $_.Extension -ne '.pyc'
    } | Sort-Object FullName)
}

# Copies a kept run's trace, lists the files the run added or changed relative
# to the fixture (compared as text; nothing in the workspace is executed), and removes
# the kept temp folder, which Windows can't seal.
function Save-RunEvidence([string]$TracePath, [string]$Dest) {
    $runRoot = Split-Path -Parent (Split-Path -Parent $TracePath)
    if (-not (Test-Path -LiteralPath $runRoot)) { return }
    New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    if (Test-Path -LiteralPath $TracePath) { Copy-Item -LiteralPath $TracePath -Destination (Join-Path $Dest 'trace.jsonl') }
    $ws = Join-Path (Join-Path $runRoot 'home') 'cwd'
    $changes = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $ws) {
        $fixtureDir = Join-Path $evalsDir 'fixture'
        foreach ($f in @(Get-ChildItem -LiteralPath $ws -Recurse -File -Force | Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -notmatch '[\\/]__pycache__[\\/]' })) {
            $rel = $f.FullName.Substring($ws.Length + 1).Replace('\', '/')
            $orig = Join-Path $fixtureDir ($rel -replace '/', '\')
            if (-not (Test-Path -LiteralPath $orig)) { $changes.Add("added    $rel") }
            elseif ($rel -ne 'CLAUDE.md') {
                $a = ([IO.File]::ReadAllText($f.FullName) -replace "`r`n", "`n").TrimEnd("`n")
                $b = ([IO.File]::ReadAllText($orig) -replace "`r`n", "`n").TrimEnd("`n")
                if ($a -ne $b) { $changes.Add("modified $rel") }
            }
        }
        foreach ($o in (Get-FixtureFile $fixtureDir)) {
            $rel = $o.FullName.Substring($fixtureDir.Length + 1).Replace('\', '/')
            if (-not (Test-Path -LiteralPath (Join-Path $ws ($rel -replace '/', '\')))) { $changes.Add("deleted  $rel") }
        }
    } else { $changes.Add('workspace not found') }
    [IO.File]::WriteAllText((Join-Path $Dest 'changes.txt'), (($changes -join "`n") + "`n"))
    Remove-Item -LiteralPath $runRoot -Recurse -Force -ErrorAction SilentlyContinue
}

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { throw 'claude is not on PATH' }
if (-not (Get-Command bash -ErrorAction SilentlyContinue)) { throw 'bash (Git for Windows) is needed for the eval scaffold scripts' }

try {
    New-Item -ItemType Directory -Path $plugin -Force | Out-Null
    # The skills and global CLAUDE.md under test: the working tree, or a git ref.
    $src = Join-Path $repo 'claude'
    if ($Ref) {
        $zip = Join-Path $work 'src.zip'
        $paths = @('claude')
        $refStandards = & git -C $repo ls-tree --name-only $Ref -- standards/AGENTS.md
        if ($LASTEXITCODE -ne 0) { throw "git ls-tree failed for '$Ref'" }
        if ($refStandards) { $paths += 'standards/AGENTS.md' }
        & git -C $repo archive --format=zip -o $zip $Ref @paths
        if ($LASTEXITCODE -ne 0) { throw "git archive failed for '$Ref'" }
        # .NET directly: Expand-Archive is a script-module cmdlet that 5.1 may fail to load.
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, (Join-Path $work 'src'))
        $src = Join-Path (Join-Path $work 'src') 'claude'
    }
    Copy-Item -LiteralPath (Join-Path $src 'skills') -Destination (Join-Path $plugin 'skills') -Recurse
    Write-Utf8 (Join-Path $plugin '.claude-plugin\plugin.json') '{ "name": "claude-config", "version": "0.0.0", "description": "claude-config skills under evaluation" }'
    if ($Ref -and -not $refStandards) {
        $globalMd = [IO.File]::ReadAllText((Join-Path $src 'CLAUDE.md'))
    } else {
        $globalMd = Get-RepoClaudeMd $src
    }
    $fixture = Join-Path $evalsDir 'fixture'
    $fixtureMd = [IO.File]::ReadAllText((Join-Path $fixture 'CLAUDE.md'))

    $selected = @(Get-ChildItem -LiteralPath (Join-Path $evalsDir 'cases') -Directory | Where-Object {
        $n = $_.Name; @($Case | Where-Object { $n -like $_ }).Count -gt 0 })
    if ($selected.Count -eq 0) { throw "no case matches: $($Case -join ', ')" }
    foreach ($c in $selected) {
        $dest = Join-Path (Join-Path $plugin 'evals') $c.Name
        Copy-Item -LiteralPath (Join-Path $c.FullName 'graders') -Destination (Join-Path $dest 'graders') -Recurse
        $projectMd = $fixtureMd
        $override = Join-Path $c.FullName 'CLAUDE.md'
        if (Test-Path -LiteralPath $override) { $projectMd = [IO.File]::ReadAllText($override) }
        $yaml = [IO.File]::ReadAllText((Join-Path $c.FullName 'case.yaml'))
        $yaml = Expand-Placeholder $yaml 'GLOBAL_CLAUDE_MD' $globalMd
        $yaml = Expand-Placeholder $yaml 'PROJECT_CLAUDE_MD' $projectMd
        Write-Utf8 (Join-Path $dest 'case.yaml') $yaml
        Write-Utf8 (Join-Path $dest 'scaffold.sh') (New-Scaffold $fixture $projectMd)
    }

    New-Item -ItemType Directory -Path $results -Force | Out-Null
    $evalArgs = @('plugin', 'eval', $plugin, '--ablation', 'none', '--no-publish', '--trust-plugin', '--scaffold',
        '--allow-tools', 'Edit', 'Write', '--max-cost-usd', "$MaxCostUsd", '--threshold', '0',
        '--json', (Join-Path $results 'result.json'), '--report', (Join-Path $results 'report.html'))
    if ($KeepTraces) { $evalArgs += @('--keep-temp') }
    if ($Runs -gt 0) { $evalArgs += @('--runs', "$Runs") }
    if ($Model) { $evalArgs += @('--model', $Model) }
    Write-Host "Running $($selected.Count) case(s) against $label (ceiling $MaxCostUsd USD)..."
    & claude @evalArgs
    if ($LASTEXITCODE -gt 1) { throw "claude plugin eval exited with $LASTEXITCODE" }

    $r = Get-Content -LiteralPath (Join-Path $results 'result.json') -Raw | ConvertFrom-Json
    Write-Host ''
    Write-Host ("{0} on Claude Code {1}: {2:N2} USD, {3} s" -f $label, $r.claudeVersion, $r.costUsd, [int]$r.durationSeconds)
    foreach ($cr in $r.cases) {
        $i = 0
        foreach ($run in @($cr.arms.with)) {
            $i++
            $failed = @($run.graders | Where-Object { -not $_.passed } | ForEach-Object { $_.name })
            $state = 'pass'
            if ($run.error) { $state = "error: $($run.error)" } elseif ($failed.Count -gt 0) { $state = 'FAIL ' + ($failed -join ', ') }
            Write-Host ("  {0} run {1}: {2}" -f $cr.name, $i, $state)
            if ($KeepTraces -and $run.tracePath) { Save-RunEvidence $run.tracePath (Join-Path $results "$($cr.name)-run$i") }
        }
    }
    Write-Host "Report: $(Join-Path $results 'report.html')"
} finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
