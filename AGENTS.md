# AGENTS.md

claude-config holds shared engineering standards for Windows workstations, Claude Code skills and security settings, and the PowerShell scripts that install and sync the Claude configuration. It's public (MIT) and meant to be used as is or forked by teams. The global standards apply. It changes other people's workstations, so script changes always get the regression tests, even when they look small.

## Commands

```
.\setup.cmd                             # full workstation setup (tools, PATH, sign-in, install, validate); -DryRun to preview
.\scripts\validate.ps1 -RepoOnly        # content checks, as CI runs them
.\tests\Run-Tests.ps1                   # regression tests; locally in powershell.exe, CI also runs pwsh
.\scripts\validate.ps1                  # plus this workstation's tools, sign-in and install drift
.\scripts\sync.ps1 -DryRun              # what an install would change here
.\evals\Run-Evals.ps1                   # behavioural evals (spends API credit); -Case <glob>, -Ref <git ref>
```

Tests use a temporary Claude home, fake tool shims and a scratch HKCU key; they never touch the real `~/.claude`, user PATH or installed tools.

CI (`.github/workflows/ci.yml`) runs on pull requests, pushes to `main` and manual dispatch. Every run validates content. The tests run on both editions in parallel only for pull requests that change more than `docs/`, root `*.md`, `LICENSE` or `VERSION`, and on manual runs. The always-running `validate` job is the required check.

## Layout

- `evals/`: behavioural eval cases for `claude plugin eval`, a fixture repository and `Run-Evals.ps1`, which injects the global `CLAUDE.md` (eval runs load none) and builds each case's scaffold. Results in `evals/results/` are not committed.
- `claude/` mirrors the Claude Code user directory: `CLAUDE.md` (installed as a managed block), `settings.json` (3-way merged), `skills/`.
- `install.ps1` at the root is the self-contained fresh-workstation entry point: users download and read it, and it gets Git, clones, and runs `setup.cmd`. Keep it short, readable and free of module dependencies.
- `README.md` is a short landing page (quick setup, everyday commands, how Claude works, skill tables). Details live in `docs/`, one topic per page: installation, configuration, skills, troubleshooting, team-setup.
- `scripts/ClaudeConfig.psm1` has the shared logic; `setup.ps1` (onboarding flow), `bootstrap.ps1` (configuration only), `sync.ps1`, `validate.ps1` and `restore.ps1` are entry points. `setup.cmd` at the root launches `setup.ps1` with Windows PowerShell 5.1 from any shell.

## Design decisions to preserve

- **Standard user only.** No admin, no elevation, no execution-policy changes, no machine PATH edits. Only `setup.ps1` installs software: per-user (`winget --scope user`, the native Claude Code installer), after asking. Other scripts report missing tools with install commands.
- **Native Claude Code.** WinGet/npm copies are detected and removed only after an explicit default-No confirmation (never under `-Yes` or `-NonInteractive`).
- **Idempotent setup.** Every `setup.ps1` step checks state before acting, so reruns and interrupted runs need no saved progress. Keep it that way rather than adding a progress file.
- **Copy, don't link.** Symlinks need admin or Developer Mode. Installed file hashes go in `claude-config.state.json` in the Claude home, so local edits are detected and never silently overwritten.
- **Preserve local configuration.** Text outside the `CLAUDE.md` managed block, settings keys outside the repo, and locally changed values are kept. Everything replaced is backed up first.
- **Windows PowerShell 5.1 compatible.** A fresh machine has no pwsh. Keep scripts ASCII-only and write UTF-8 without a BOM. Avoid PS 7-only syntax (`??`, ternaries, `-AsHashtable`, `Join-Path` with more than one child path). Avoid cmdlets that 5.1 loads from script modules (e.g. `Get-FileHash`): 5.1 started from a pwsh session inherits pwsh's `PSModulePath` and can't load them.
- **Shared settings grant nothing.** No `permissions.allow`, permissive `defaultMode`, credentials or machine paths. `validate.ps1` enforces this.
- **Shared settings are safeguards only.** Model, theme, layout and other preferences stay personal. When a top-level scalar key leaves the repo, the merge keeps each workstation's value instead of resetting it. Removed lists, objects and nested values (policy, e.g. under `permissions`) are retired if unchanged locally.
- **Public by design.** No personal data, usernames, machine paths or personal email addresses in content (`validate.ps1` checks). Git history is never rewritten: commits before the switch to public carry the account's commit email, kept by owner decision (#8); later commits use a GitHub noreply address. Org-specific values are limited to the repository URL and the `/vult-ship` name, which forks change (`docs/team-setup.md`).
- **Global vs project.** `standards/AGENTS.md` holds shared workstation standards. Project specifics belong in each repo's own `AGENTS.md`, which is never managed from here.

## Changes

- Keep the rendered Claude managed block short: it loads in every session of every project. Procedure belongs in the skill that uses it.
- Skills stay concise and procedural. A skill that pushes, merges, tags, releases or sets up a repository, or another user-directed workflow such as `/prompt`, has `disable-model-invocation: true` and is listed in `$userOnlySkills` in `validate.ps1`. Obtain explicit authorization for destructive or external actions.
- Adding or renaming a skill: update `$expectedSkills` in `validate.ps1`, the README skill tables and the list in `claude/CLAUDE.md` (validate checks the last two).
- External skills are adapted and vendored into `claude/skills/` only when a real project needs them, with an `ATTRIBUTION.md` giving the source URL, upstream revision and licence. Don't copy share-alike (CC-BY-SA) text into this MIT repository, and don't install whole collections. Names must not match a built-in Claude Code command or alias (`$reservedNames` in `validate.ps1`); prefer the `vult-` prefix for generic verbs. When re-validating on a newer Claude Code, check for new built-ins: compare the `slash_commands` in a headless `--output-format stream-json --verbose` init event, and search the binary for `aliases:[` and `name:"<skill>"`.
- Version in `VERSION`; `CHANGELOG.md` section `## vX.Y.Z` must match it (validate checks).
- After changing the scripts, run the tests in Windows PowerShell 5.1; CI covers PowerShell 7. Docs-only changes need only `validate.ps1 -RepoOnly`.
- Evals are optional and manual, never CI: they cost API credit, vary run to run and run with optimistic conditions (instructions in the system prompt, fewer competing skills). Run them only when a change's effect is uncertain and worth the cost, compare against `-Ref main`, and judge outcomes, not tool sequences or wording. Behaviour that needs a shell (tests, timing, git, handoffs) is checked in real use; don't add WSL or other infrastructure to automate it (#27).
- **Instructions, skills, enforcement.** Mandatory safeguards go in the shared standards (persistent) or in deterministic enforcement (permissions, branch protection, `validate.ps1`), never only in a skill: in 34 real sessions (6,115 tool calls) Claude started no skill on its own. Skills are optional procedures. Keep an instruction only if it changes behaviour beyond what the base model already does; delete it otherwise. No hooks or enforcement framework without an owner decision (#27).
- Tested against Claude Code `2.1.337` (`$TestedClaudeVersion` in the module). Bump it after re-validating on a newer version.

## Current state

- **v1.2.1** refines Codex Advisor's development guidance. The owner validated it in real development discussions.
- **v1.2.0** adds optional Codex Advisor. The owner verified the authenticated launcher, four native skills and project-scoped transcript retrieval in Render Queue. The v1.1.0 Windows runtime limitations and real-project approval requirement remain in force.
- **v1.1.0** added experimental opt-in Codex sync, shared standards and five skills. The Windows native-patch boundary check failed and interactive secret enforcement remains unverified.
- **v1.0.0**, the first stable release: rc.6 plus the work planned as v1.1.0 (#27), released directly by owner decision without another RC. Deletion-first refinement against rc.6, `/prompt`, checkpoint commits, provisional `/code-review` trigger, `AGENTS.md` support, optional evals. Decisions and eval findings are in #27.
- Post-release: the remaining manual checks from #2 run in #28, with the risk accepted by the owner. A regression gets a patch release (`/hotfix`) with its own issue and a regression test. A passive two-week observation with `evals/Get-SkillUse.ps1` decides whether the `/code-review` trigger and checkpoint commits stay.
- **v1.0.0-rc.6**: lean standards, an approved exception to the freeze. Removes the session modes and `production-reviewer`, shortens the global `CLAUDE.md` (rigor follows risk), adds `/vult-debug`, `/vult-verify` and local handoffs. Also ships the README install fix (#24) and the develop/validate/ship separation (#25).
- **v1.0.0-rc.5**: proportional standards (#22), change-aware CI, optional release candidates. Also ships the README restructure (#20).
- **v1.0.0-rc.4** (`7f65486`): session modes (#16). **rc.3** (`6f73223`): the #12 sign-in fix. **rc.2** (`4004607`): public repository and onboarding. rc.1 was never tagged.
- The v1.0.0 feature freeze has ended; normal development resumes on the `## Unreleased` changelog section. #5, #6, #8, #12, #16 and #22 stay open until #28 verifies them (#12 needs a real `claude update`).
- Repository settings: `main` protected (PR required with 0 approvals, `validate` check required, conversations resolved, no force-push or deletion), merged branches auto-deleted, private vulnerability reporting enabled (SECURITY.md).
