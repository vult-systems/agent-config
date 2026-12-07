# Configuration and sync

## What gets installed

Files go to your Claude home: `%USERPROFILE%\.claude`, or `$env:CLAUDE_CONFIG_DIR` if set.

| Repo path | Installed to | How |
|---|---|---|
| `standards/AGENTS.md` and `claude/CLAUDE.md` | `CLAUDE.md` | Shared standards followed by Claude guidance in the existing managed block. Text outside the block is yours and is kept. |
| `claude/settings.json` | `settings.json` | 3-way merge of the shared security safeguards (a deny list for `.env`, `*.pem` and `~/.ssh`). Your other keys and locally changed values are kept. |
| `claude/skills/` | `skills/` | Copied. Edited copies are detected and not overwritten. |

Files are copied, not linked, and their hashes are recorded so local edits are detected.

## Where instructions belong

| Layer | Where | Who sees it |
|---|---|---|
| Global engineering standards | Authored in `standards/AGENTS.md`. Installed into the Claude managed block or added to Codex's user instructions by opt-in. | Everyone using these standards, in every project |
| Project requirements: commands, design decisions, contribution workflow, upstream policy, production rules, current state | The repository's `AGENTS.md`, imported by its `CLAUDE.md` with `@AGENTS.md` (or `CLAUDE.md` alone for a personal prototype) | Every contributor and coding tool, including people who don't use Claude Code or this configuration |
| Personal preferences | Your user `CLAUDE.md` outside the managed block, or a gitignored `CLAUDE.local.md` in a project | Only you |

Project instructions take precedence over the global standards and are never managed from here. Claude Code reads `AGENTS.md` on its own only when a project has no `CLAUDE.md`, which is why the template's `CLAUDE.md` imports it. `/init-project` sets this up, scaled to the project.

### Codex instructions pilot

Use an already installed local Codex CLI and a disposable `CODEX_HOME` for the pilot. Copy `standards/AGENTS.md` to `AGENTS.md` in that disposable home, then start a fresh session in the fixture or this repository. Verify that Codex can identify both the global standards and the project commands. Each pilot setup uses the current canonical file. Claude setup and sync continue to target only Claude's configuration.

For an approved rollout to an existing Codex home, keep personal instructions when adding the shared text. Check for a nonempty `AGENTS.override.md` first because Codex loads it in preference to the user `AGENTS.md`. Codex permissions and session history remain in Codex's own configuration and storage.

## Personal settings

Model, theme, layout and extra permissions aren't shared. New installs use Claude Code's defaults, and you choose yours with `/config` or by editing `settings.json`. Sync keeps local values, and when the repo stops sharing a preference, your current value stays. Project permissions belong in each project's `.claude/settings.local.json`, which is never shared.

## Syncing workstations

```powershell
.\scripts\sync.ps1            # fast-forward from GitHub, then install
.\scripts\sync.ps1 -DryRun    # preview
.\scripts\sync.ps1 -NoPull    # install the working tree without fetching
.\scripts\validate.ps1        # tools, sign-in, and drift between the repo and your Claude home
```

`sync.ps1` only fast-forwards. With uncommitted changes in the repo, it installs your working tree without pulling. If the branch has diverged, it stops and asks you to resolve it.

`validate.ps1` exits 1 on failures. With `-Strict` it also exits 2 when there are warnings. `-RepoOnly` checks the repository content only, as CI does.

## Changing shared configuration

Edit the repo, then run `.\tests\Run-Tests.ps1` and `.\scripts\validate.ps1 -RepoOnly`. Commit (on a branch with a PR for anything non-trivial), push, and run `sync.ps1` on each workstation.

If you edited a skill or the `CLAUDE.md` managed block directly in your Claude home, run `sync.ps1 -Capture` to copy those edits into the repo and review `git diff`. Capture splits the block at the `## Claude Code` heading. If that boundary is missing or the installed baseline differs from the current source, transfer the instruction edits by hand. Settings changes belong in `claude/settings.json`. After committing, run `sync.ps1 -NoPull` to record the new baseline locally.

To discard a local edit and take the repo version instead, run `sync.ps1 -Force`. The edited file is backed up first.

## Backups and restore

Every install that changes something first copies the old files to `backups\claude-config\<timestamp>\` in your Claude home. The newest 20 are kept.

```powershell
.\scripts\restore.ps1 -List
.\scripts\restore.ps1 -Latest          # or -Name <timestamp>
```

A restore backs up the current state first, so it can be undone.
