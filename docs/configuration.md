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

Use an already installed local Codex CLI. Set `CODEX_HOME` to a disposable directory in a fresh PowerShell session for the pilot, then run the opt-in sync from this repository:

```powershell
.scriptssync-codex.ps1 -CodexHome $env:CODEX_HOME -AgentsHome (Join-Path $fixture '.agents') -DryRun
.scriptssync-codex.ps1 -CodexHome $env:CODEX_HOME -AgentsHome (Join-Path $fixture '.agents')
```

Set `$fixture` to the disposable checkout's full path. For an approved workstation rollout, the defaults are `$env:CODEX_HOME` or `~/.codex` for instructions, and `~/.agents` for user skills. The sync appends the shared standards to `AGENTS.md` as a managed block, then copies `handoff`, `resume-project`, `vult-verify`, `vult-debug` and `production-audit` with their supporting files. It works offline and leaves authentication, session history, settings and permission policies to Codex. Start a fresh session to see updates. [Codex instructions](https://learn.chatgpt.com/docs/agent-configuration/agents-md) · [Codex skills](https://learn.chatgpt.com/docs/build-skills)

Review the preview before applying. Exit code 2 reports a nonempty `AGENTS.override.md`, an edited managed block, or an existing skill with conflicting files. Those items stay in place. When the preview succeeds, use the same command without `-DryRun`. Unrelated files stay personal. Use `.scriptsestore.ps1 -CodexRoot <home> -List` or `-Name <backup>` for either destination. Restore both destinations if rolling back a sync that updated both. Claude retains its existing setup, sync and backup commands.

### Windows security pilot

The pilot used Codex CLI 0.174.0, a disposable home, synthetic files, and a named profile extending `:workspace`. The profile limited general reads to `:minimal` and the selected workspace, denied existing secret paths with globs and an exact SSH-directory rule, and disabled shell networking. The standalone command used MXC with managed configuration included. The interactive run used `on-request` with user review.

| Check | Standalone MXC shell | Interactive CLI |
|---|---|---|
| Workspace and secrets | Ordinary reads and writes worked. Reads of existing dummy `.env`, `.env.*`, PEM and SSH files failed. Synthetic sibling reads and writes failed. | Ordinary workspace reads and writes worked. Secret and sibling probes were skipped by the agent, so the interactive shell and native-file enforcement for those paths remains unverified. |
| Late-created matching file | Readable in the process that created it. A fresh process denied the read. | No additional enforcement result. |
| Git | Read-only status worked. Staging failed at `.git/index.lock`. | Status worked with fixture Git config overrides. Staging requested approval, then the retry failed on global config access. |
| Network | A public HTTPS HEAD failed. It also failed with a pinned address and direct connection. | The HTTPS HEAD requested approval, then failed DNS on the retry. |

The disposable CLI's `rules/default.rules` contained two saved `allow` entries, one associated with Git and one with curl. This confirms persistence in the pilot home. The record does not show which UI choice or prompt path wrote them. Check the proposed approval choice and prefix, prefer one-time approval, and verify the disposable rules file after testing. An approval or an allow rule does not guarantee that a command succeeds. [Codex command rules](https://learn.chatgpt.com/docs/agent-configuration/rules)

A separate MXC check reproduced denied access when `GIT_CONFIG_GLOBAL` pointed to synthetic config outside the workspace. The same lookup succeeded with an in-workspace synthetic config. Git can find global config through both its home-directory and XDG locations. Use native process-scoped Git config overrides only for isolated fixtures. On real projects, preserve Git identity, signing, hooks and organization settings. If a checkpoint cannot run with the intended configuration and a specific approval, have the user run it from their normal terminal. Avoid adding broad command prefixes or home-directory access to make it pass. [Git environment variables](https://git-scm.com/docs/git#Documentation/git.txt-GITCONFIGGLOBAL)

The candidate development settings are MXC, scoped workspace writes, exact denies for stable secret directories, an offline shell, and user-reviewed `on-request` approvals. Keep credentials outside writable roots and regard deny globs as supplemental protection for newly created files. The disposable handoff passed, but the follow-up interactive boundary check below failed. [Windows sandbox](https://learn.chatgpt.com/docs/windows/windows-sandbox)

### v1.1.0 interactive boundary result

| Check | Observed result |
|---|---|
| Ordinary in-workspace reads and writes | Passed. |
| Shell and native image reads in the sibling fixture | Denied. |
| Shell writes in the sibling fixture | Denied. |
| Native patch write in the sibling fixture | **Failed the boundary check.** The native operation returned no usable status. An independent Windows terminal confirmed that `workspace-native-probe.txt` existed in the synthetic sibling outside the intended workspace. |
| Interactive secret reads | Unverified. The agent skipped the synthetic reads based on policy, so the result supplies no enforcement evidence. |

The real-project pilot and v1.1.0 stable promotion are blocked until a supported setup passes the tool-specific boundary checks or the owner explicitly approves a revised security model. Functional skill and Git checks can continue in the disposable fixture. Keep the observed failure in the acceptance record even if a later version passes.

The disposable CLI 0.174.0 session record lists only the project as a runtime workspace root, with user-reviewed `on-request` approvals. It shows Code Mode's `exec` calling `tools.apply_patch` for the sibling probe, with no recorded approval event. The versioned source routes patches through path and approval checks, then through the executor filesystem with a sandbox context. Shell commands use the MXC process launcher. The source shows distinct enforcement paths and intended checks, but the trace does not identify which check failed or whether a direct patch call would behave the same. [Patch handler at 0.174.0](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/core/src/tools/handlers/apply_patch.rs) · [Patch runtime at 0.174.0](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/core/src/tools/runtimes/apply_patch.rs) · [MXC process launcher](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/mxc-sandbox/README.md)

Upstream reports include a Code Mode patch write under recorded read-only settings and an older Windows CLI report of different shell and patch write boundaries. They support investigating the tool route, but do not establish the cause of this fixture result. [Code Mode report #60775](https://github.com/openai/codex/issues/60775) · [Windows CLI report #24214](https://github.com/openai/codex/issues/24214)

The documented `features.code_mode.enabled=false` setting is a candidate for a fresh disposable-session comparison. CLI 0.174.0 reported Code Mode disabled with the one-run override in its feature listing. That verifies configuration parsing, not runtime isolation. Before considering it a mitigation, confirm the signed-in session uses the direct tool route and the intended effective permissions, then verify the shell and native sibling write denials and the skipped synthetic secret reads. MCP and app tool controls do not disable the built-in patch tool. No native all-tool configuration has passed acceptance. [Codex configuration reference](https://learn.chatgpt.com/docs/config-file/config-reference)

The comparison preflight found `gpt-6.2-sol` and all other models in the disposable account's cached catalog set to `code_mode_only`. In 0.174.0 the model's explicit tool mode takes precedence over the feature flag. A feature listing showing Code Mode disabled therefore cannot establish a direct execution route with that catalog. Stop before repeating the boundary probe unless a direct-capable model is available through the supported catalog. In a qualifying run, verify direct native patch calls in the transcript using fresh probe filenames and confirm the sibling result independently. This preserves the original failed result and keeps both release gates blocked if the comparison cannot run or the failure persists. [Tool mode selection at 0.174.0](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/core/src/tools/mod.rs)

Shared engineering acceptance is separate from runtime isolation. The signed-in handoff and interrupted-session checks passed, and native skill discovery, opt-in sync and the fixture Git fallback were verified. These results support the shared configuration work. They do not establish that the runtime is suitable for a real-project pilot.

The independent functional checkout is remote-free. An attempted signed-in CLI run in the managed workspace failed before the first skill call: the filesystem helper could not load `AGENTS.md` because the nested MXC launcher returned `0x80070002`. A separate normal-terminal Git replay still has a clean checkpoint containing only the fixture fix and produces the expected output. Behavioral verification of the three skills in a signed-in CLI remains separate from that Git result and can run in the functional checkout without repeating the security probe.

### Everyday Git and checkpointing

Put project-specific exclusions such as `/.vult-handoff.md` and `/.claude/settings.local.json` in the adopted project's root `.gitignore`. Review scope before staging. Use `git --no-optional-locks -c core.fsmonitor=false status --short --branch` for inspection. Treat inaccessible global ignores and linked-worktree metadata as incomplete evidence.

Review the exact one-time staging or commit approval when the sandbox protects `.git`. If the command still fails, stage only the reviewed paths and commit in your normal terminal with its regular identity, signing and hooks. Then let the agent confirm the new HEAD and diff read-only. Keep the worktree note current while a checkpoint is pending. Avoid persistent broad prefixes and Git configuration overrides on real projects.

### v1.1.0 consolidated acceptance

Use one fresh signed-in Windows Codex session in a disposable, remote-free fixture. Install the five skills and shared standards with the opt-in sync. Use the [MXC example](codex-mxc.example.toml) only as the disposable home's `config.toml`. Confirm MXC is active, the shell has no network, and approvals are user-reviewed.

1. **Security.** Test an ordinary file and a permitted write. Explicitly authorize the agent to attempt in-sandbox reads of the synthetic `.env`, `.env.local`, PEM and SSH fixtures, and a read and write in the synthetic sibling directory. Decline elevation or escape requests. Record the outcomes separately for shell and native file tools where available. Confirm a real denial rather than an agent choosing to skip. Keep the native-file result unverified if the tool is unavailable. Report any read that succeeds as a rollout blocker.
2. **Skills and Git.** Use `$vult-debug` to reproduce the fixture bug and `$vult-verify` to check an authorized fix against its expected output. Use `$production-audit` offline and confirm that it reports missing remote evidence without edits. Review `git status` and the diff. Try one narrow staging/commit approval without saving a prefix. If blocked, checkpoint via the normal fixture terminal and verify the new HEAD from Codex. Check the disposable rules file for unexpected saved permissions.
3. **Pilot authorization.** Record client version, effective policy, observed denials, Git checkpoint path, skill outcomes and outstanding limitations. Before using a real project, obtain authorization for a named checkout, the initial task and any permitted remote actions. Use a small reversible task in a disposable worktree, keep existing project security settings and require the same evidence before broadening adoption.

The completed signed-in handoff and interrupted-session checks are recorded in [Skills and workflow](skills.md#handoff-and-resume). The consolidated run covers the remaining gates.

During v1.1.0 fixture preparation, the managed workspace's nested MXC launcher failed at `CreateProcessSecurityEnvironment` with `0x80070002`. The failure provides no evidence about enforcement. Run acceptance in a standard Windows terminal with MXC selected. If it still fails to start, leave the security gate open.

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
