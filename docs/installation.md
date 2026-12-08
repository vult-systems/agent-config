# Installation

The quick start is in the [README](../README.md#new-workstation-setup). This page covers what the installer and setup do, their options, and sign-in.

## install.ps1

`install.ps1` is the fresh-workstation entry point. It is short so you can read it before running it, and it needs nothing preinstalled (`curl.exe` ships with Windows 10 and 11). It:

1. Uses Git if it's present, or offers to install Git for Windows for your user only.
2. Clones this repository to `%USERPROFILE%\repos\agent-config`. If that folder is absent, it reuses an existing official clone at `%USERPROFILE%\repos\claude-config`. Both official HTTPS URLs are accepted. It never deletes or overwrites a folder.
3. Runs `setup.cmd` from the clone.

| Option | Effect |
|---|---|
| `-Path <folder>` | Clone somewhere else. |
| `-Repository <url>` | Clone a fork instead (see [Team setup](team-setup.md)). |
| `-DryRun` | Report what would be installed or cloned, change nothing. |
| `-Yes`, `-NonInteractive`, `-NoInstall` | Same meaning as for setup (below), and passed on to it. |

Any other option, such as `-SkipAuth` or `-Force`, is passed to setup. To review the whole repository first, clone it yourself (`git clone https://github.com/vult-systems/agent-config`) and run `setup.cmd` from the clone.

## Update an existing checkout

In PowerShell, enter your existing checkout. Check that it is on a clean `main` tracking `origin/main` before updating. For a direct clone of the official repository, set the canonical remote and update with a fast-forward:

```powershell
Set-Location (Join-Path $HOME 'repos\claude-config')
git status --short --branch
git remote -v
```

Use your actual checkout path if it differs. On a fork, keep the fork's remote. On a clean official checkout, run:

```powershell
git remote set-url origin https://github.com/vult-systems/agent-config.git
git pull --ff-only
.\scripts\sync.ps1 -NoPull -DryRun
.\scripts\sync.ps1 -NoPull
```

Stop if the pull fails or the preview reports conflicts, and review local changes before applying. If you already opted into Codex sync, run `.\scripts\sync-codex.ps1 -DryRun` and then `.\scripts\sync-codex.ps1`. If you use Codex Advisor, add `-Advisor` to both Codex commands. Start a fresh session to pick up the updated instructions.

### Optionally rename the checkout folder

Close sessions and tools using the checkout. From its parent directory, run `Rename-Item -LiteralPath .\claude-config -NewName agent-config` after confirming `agent-config` is absent. Replace absolute references to the old folder in shortcuts, scheduled jobs, and PowerShell profile functions or aliases, especially calls to `scripts\codex-advisor.ps1`. In both Windows PowerShell and PowerShell 7, use `$PROFILE | Format-List * -Force` to list profile paths. Edit only references to the checkout directory and open a fresh shell to verify the launcher resolves. Installed state and backups stay in their existing locations.

## setup.cmd

`setup.cmd` runs `scripts\setup.ps1` with Windows PowerShell 5.1, from Command Prompt, Windows Terminal or PowerShell. Each step checks the current state and does only what's missing:

1. **Tools**: offers to install Git for Windows and GitHub CLI for your user (`winget --scope user`), and Claude Code with the official native installer. On a new Windows profile where winget isn't set up yet, it registers App Installer for your user first.
2. **One Claude Code**: standardizes on the native install, which updates itself. A copy installed with WinGet or npm shadows it on `PATH` and goes stale, so setup offers to remove it. Nothing is removed unless you answer yes (the default is No).
3. **PATH**: adds `%USERPROFILE%\.local\bin` to your user `PATH` if needed and refreshes the running session. The machine `PATH` is never edited.
4. **Sign-in**, only where needed (see [Sign-in](#sign-in)).
5. **Configuration**: backs up anything it replaces, installs the configuration and validates it.

If setup is interrupted or a step fails, fix the problem and run it again. Finished steps are skipped.

| Option | Effect |
|---|---|
| `-DryRun` | Show what would happen without changing anything. |
| `-NoInstall` | Only report: install or remove no software and leave `PATH` alone. |
| `-SkipAuth` | Skip the sign-in and git identity steps. |
| `-NonInteractive` | Never prompt. Steps that need an answer are skipped and the commands to run are printed. |
| `-Yes` | Accept install and sign-in prompts. Removals still ask. |
| `-Force` | Replace managed files you edited locally, after backing them up. |

**Exit codes**: 0 when done, 1 when something still needs fixing, 2 when it finished with warnings. `install.ps1` returns setup's exit code, or 1 if Git or the clone isn't available.

**Permissions**: setup never elevates, changes the execution policy or grants Claude Code permissions. `-ExecutionPolicy RemoteSigned` applies to that one process only, and it can't override a Group Policy (don't try to). PowerShell 7 is optional: everything runs on Windows PowerShell 5.1.

## bootstrap.ps1

`scripts\bootstrap.ps1` installs the configuration only. It checks tools and sign-in without installing anything or prompting, then installs and validates. Options: `-DryRun`, `-Force`, and `-SkipToolCheck` to install even when required tools are missing.

## Sign-in

| Tool | Sign in | Check | Credentials live in |
|---|---|---|---|
| GitHub CLI | `gh auth login --web` | `gh auth status` | Windows Credential Manager |
| git over HTTPS | Git Credential Manager (browser, on first clone) or `gh auth setup-git` | `git ls-remote https://github.com/vult-systems/agent-config` | Windows Credential Manager |
| Claude Code | `claude auth login` (or `/login` in a session) | `claude auth status` | your Claude home, outside this repo |

Setup offers `gh auth setup-git` only if git can't already reach GitHub. For your git `user.name` and `user.email`, it suggests your GitHub name and your private `...@users.noreply.github.com` address, which keeps your email out of public commit history. Use your own identity.

If `claude auth status` fails or prints something setup can't read, setup and `validate.ps1` warn "Could not check Claude Code sign-in" with the error, and setup doesn't start a sign-in. Run `claude auth status` to see the full output.

Credentials are never copied into the repository, and `validate.ps1` fails if credential files, tokens, private keys or history files are committed.
