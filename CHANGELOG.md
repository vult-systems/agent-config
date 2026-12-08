# Changelog

Notable changes, newest first. Versions follow [Semantic Versioning](https://semver.org/).

## Unreleased

### Changed

- Rename the project to agent-config. New installations prefer the new checkout folder, and the installer continues to recognize existing official checkouts and both repository URLs.
- Codex Advisor uses project-scoped transcript retrieval compatible with constrained PowerShell. Reviews preserve complete command blocks, non-secret operational values and inventory items, separate owner and Claude responsibilities, and order owner steps by dependencies and location. Retrieval failures are reported separately from repository findings.

### Verification

- Read-only CLI replays of real handoffs verified exact command preservation, the no-owner-action case and current-workstation-first ordering. The owner also confirmed improved retrieval and easier-to-read numbered steps in interactive use.

### Known limitations

- Long Advisor handoffs can still be verbose and hard to scan. Transcript secret detection is best-effort.

## v1.2.1

### Changed

- Codex Advisor weighs project goals and practical alternatives, distinguishes blockers from deferrable improvements, and drafts implementation prompts only on request.

### Verification

- The owner confirmed the updated guidance behaved as intended in real development discussions.

## v1.2.0

### Added

- Optional Codex Advisor launcher and four explicit native skills for technical advice, Claude review, prompt drafting and push readiness. Install and update with `sync-codex.ps1 -Advisor`.
- Project-scoped lookup of completed Claude responses uses read-only shell commands under the workstation's existing PowerShell policy.

### Verification

- The owner verified the signed-in launcher and all four skills in Render Queue, including automatic transcript retrieval. The [Windows runtime limitations](docs/configuration.md#v110-interactive-boundary-result) from v1.1.0 still apply.

## v1.1.0

Stable Claude Code support with experimental, opt-in Codex support. Codex is for disposable fixtures pending separate approval for real-project use.

### Acceptance

- All three Codex functional skills passed in the remote-free fixture; total.cmd produced 6, the audit was offline and read-only, and the change stayed limited to total.cmd.
- Codex CLI 0.174.0 native patch wrote outside the intended Windows MXC workspace. Interactive secret enforcement remains unverified. See [security acceptance record](docs/configuration.md#v110-interactive-boundary-result).

### Added

- Experimental, opt-in Codex sync and rollback for the shared standards and five skills. Claude Code setup stays the default.
- Canonical project instructions in `AGENTS.md` and one source for workstation engineering standards, with Claude's managed block and opt-in Codex instructions.
- An opt-in, ignored note per worktree that carries handoffs and substantial-task checkpoints. Resume reconciles it with current changes when a session ends unexpectedly.

### Changed

- `/prompt` also considers whether independent delegation (subagents) would improve research, context efficiency, implementation or verification, when the work partitions without coordination overhead. It stays an optional consideration for the user to accept, based on a transcript audit of subagent use.
- Handoffs default to local, support pasteable Markdown in Claude Code and Codex, and require explicit approval for remote actions. Resume inspects the checkout before proposing any changes.

### Known limitations

- A Codex CLI 0.174.0 native patch created a file outside the intended Windows MXC workspace in a disposable test. Interactive secret enforcement remains unverified, and real-project Codex use requires separate owner approval. [Security acceptance record](docs/configuration.md#v110-interactive-boundary-result)

## v1.0.0

The first stable release. It contains everything in the release candidates below plus the changes listed here, which were planned as v1.1.0 and folded into v1.0.0 by owner decision, so there is one stable release instead of two. Installs follow the default branch, and the install, setup, sync and restore scripts are unchanged since rc.6. The remaining manual acceptance checks from #2 run after release in #28, by owner decision; regressions get patch releases.

A deletion-first refinement (#27). Behavioural evals against rc.6 showed the base model already reproduces slow bugs, audits on request, builds on existing code and respects upstream extension points, so instructions that only restated that were dropped. Real transcripts showed Claude starting no skill on its own (34 sessions, 6,115 tool calls), so mandatory safeguards now live in the global instructions or in deterministic checks, and skills are optional procedures.

### Added

- `/prompt <rough request>`: turns shorthand into a clear prompt for review, grounded in the repository (branch, project instructions, related issues, existing code). It keeps requirements apart from suggestions, scales its depth to the request, adds scope, acceptance criteria and the considerations worth knowing first, and never edits anything or starts the work. Typed by the user only.
- Standing permission for local checkpoint commits: Claude works on a branch and commits each meaningful working step without asking. Pushing still goes through `/vult-ship`, `/handoff remote` or an explicit request.
- Global standards: features and multi-file changes get `/code-review` before Claude reports them done. Provisional: a two-week observation with `Get-SkillUse` decides whether it stays.
- `/init-project` scales to the project (personal prototype, shared tool, production) and covers projects built on open-source upstreams. Shared projects get an `AGENTS.md` that contributors without Claude Code can read, imported by `CLAUDE.md`, plus Contributing, Production and Upstream sections where they apply, and `.env.example` for production configuration.
- `/production-audit` checks architecture (duplicated controls, overloaded modules, custom infrastructure a mature library already provides), upstream divergence and project instructions.
- `evals/`: optional behavioural eval cases for `claude plugin eval`, run manually with `Run-Evals.ps1` (`-Ref` compares against an earlier version, `-KeepTraces` keeps traces and workspace changes), and `Get-SkillUse.ps1`, which counts skill use in local transcripts.
- `validate.ps1` keeps the managed `CLAUDE.md` within 65 lines.

### Changed

- `/vult-ship` reviews every code change with `/code-review` and squash-merges by default, keeping a merge commit when each commit matters on its own. `CONTRIBUTING.md` says the same.
- Skills and docs read the project's `AGENTS.md` as well as `CLAUDE.md`, and the docs explain where global standards, project requirements and personal preferences belong, and which safeguards are instructions, skills or enforcement.
- The README no longer says Claude starts the engineering skills on its own; type them when you want them.
- Re-validated on Claude Code 2.1.337, with its new built-in command names reserved.

### Removed

- From the managed `CLAUDE.md`: the retired-mode note, the release conventions and the CI gate-job convention (they live in the release skills, `/production-audit` and the `/init-project` template), and the pointer to `/vult-verify` that never triggered it. The rule to run the check behind every claim stays, and so do the CI safeguards (pinned actions, least-privilege permissions) and the rule against moving tags or replacing release assets.

### Fixed

- The regression tests copied gitignored local files (such as eval results) into their scratch repository, where validate's content checks failed on them. They now copy only what git would publish.

## v1.0.0-rc.6

An approved exception to the v1.0.0 freeze: a smaller configuration that picks its rigor from the request instead of a session mode.

### Added

- `/vult-debug`: reproduce a non-obvious bug with a fast pass/fail loop, find the root cause, measure before optimising, and verify the actual fix. Obvious fixes skip it. Adapted from mattpocock/skills and obra/superpowers (MIT, attribution in the skill folder).
- `/vult-verify`: evidence in proportion to the claim. It reconciles multi-part work against the approved requirements and compares visual work with the reference designs using screenshots, and the report separates automated, visual, manual, hardware and user-acceptance checks. Adapted from obra/superpowers (MIT).
- `/handoff local` saves a note in `.git/claude-handoff.md` for a context reset without committing, pushing or touching a PR. `/handoff remote` (the default, as before) also posts it on the draft PR. Notes now record approved decisions, reference artifacts, Git state, verification status and running processes.

### Changed

- The managed `CLAUDE.md` is shorter (54 lines instead of 90) and drops the mode and validation tables. Claude chooses rigor from the request and its risk: quick previews from source for small and visual changes, reproduction for hard bugs, a plan and `/code-review` for consequential changes. It looks for existing solutions before building substantial new functionality, keeps approved requirements and decisions in writing, cleans up superseded experiments, and reports what was and wasn't verified. Shipping, release and CI procedure moved into the skills that use it.
- `/vult-ship` validates in proportion to the change and uses the built-in `/code-review` and `/security-review` for risky diffs.
- `/resume-project` reads the newer of the local and remote handoff notes, compares it with the actual repository state, and checks whether noted processes still run.

### Removed

- The session modes `/vult-fast`, `/vult-dev` and `/vult-prod`. Sync removes them, keeping locally edited copies. Project instructions that still mention them keep working, read as quick, normal and careful. Upgrade notes are in `docs/skills.md`.
- The `production-reviewer` agent, replaced by Claude Code's `/code-review` and `/security-review`.

### Fixed

- The README install commands now start with `cd $HOME` and run the installer by explicit path, so they work when the terminal opens in a folder you can't write to, such as `C:\Windows\System32`. Troubleshooting covers the resulting `curl.exe` write error. Documentation only. (#2)

## v1.0.0-rc.5

Proportional standards, by owner decision during the v1.0.0 freeze. The freeze applies again from this release.

### Changed

- Shared standards scale process with risk, scope and impact. Each mode has a clear level of planning, validation, issues, docs, review and a soft time budget, and validation follows what changed: docs edits get docs checks, not the full test suite. Fast and dev mode no longer need plan approval for routine, reversible work, and fast mode no longer keeps a list of deferred housekeeping. The managed `CLAUDE.md` is shorter and drops rules that duplicated or contradicted each other. (#22)
- `/vult-ship` works at the current mode instead of applying full production standards to everything. It keeps working commit history, reuses validation already run on the final change, merges once required checks pass without a second confirmation, and deletes the merged branch. (#22)
- Releases: release candidates and acceptance checklists are for releases that need real-environment checks. `/promote-stable X.Y.Z` releases the default branch directly, and both release skills skip their release PR when the version and changelog were already bumped in the work's PR. `/hotfix` ships a patch release directly unless the fix needs field checks. (#22)
- `/issue` steers related work into one issue with a checklist; `/production-audit`, `production-reviewer` and `/init-project` judge in proportion to the project's risk. `/init-project` proposes fewer labels and a change-aware CI workflow from a new `templates/ci.yml`. (#22)
- CI runs on pull requests, pushes to `main` and manual dispatch instead of every branch push plus the PR. Docs-only pull requests skip the regression tests, the two PowerShell editions test in parallel, and pushes to `main` re-check content only. The required `validate` check is now an always-running gate job, so skipped tests never leave it pending. (#22)
- The README is now a short landing page: quick setup, everyday commands, modes and the skills grouped by purpose with examples. Installation options, sign-in, configuration and sync, troubleshooting and team setup moved to pages under `docs/`. Documentation only.

## v1.0.0-rc.4

The one feature added during the v1.0.0 freeze, by owner decision. The freeze applies again from this release.

### Added

- Session modes: `/vult-fast` (direct implementation on a local experimental branch, smoke tests, housekeeping deferred), `/vult-dev` (the default) and `/vult-prod` (all production standards). The global `CLAUDE.md` lists the rules that hold in every mode, and `/vult-ship` brings experimental work up to the full standards before it reaches the default branch. (#16)
- Mode-aware planning in the shared standards: fast mode implements directly, development mode plans non-trivial work when needed, production mode plans before every multi-file or non-trivial edit. Personal preferences outside the managed block may adjust this but don't relax the rules that hold in every mode. (#16)
- `validate.ps1` requires mode skills to be user-invoked only (`disable-model-invocation: true`) and every shipped skill to be listed in `claude/CLAUDE.md` and the README skill table. (#16)

## v1.0.0-rc.3

### Fixed

- `validate.ps1`, `bootstrap.ps1` and `setup` could report "Claude Code not signed in" while it was signed in, for example right after `claude update`. The check parsed all of `claude auth status` output, stderr included, as one JSON document, so any extra line made it fail. It now passes `--json`, reads stdout only and finds the JSON object in it. A check that fails or can't be read is reported as "Could not check Claude Code sign-in" with the error, separately from a real signed-out state, and setup no longer offers a browser sign-in in that case. (#12)

## v1.0.0-rc.2

### Added

- `setup.cmd` / `scripts/setup.ps1`: one-step, rerunnable workstation setup. Each step checks first and does only what's missing: it installs Git, GitHub CLI and native Claude Code per user without admin rights (asking first), keeps `PATH` up to date for the user and the running session, signs in to GitHub and Claude and sets the git identity only when needed, then installs the configuration and validates. It runs from Command Prompt, Windows Terminal or PowerShell on Windows PowerShell 5.1 or PowerShell 7. (#6)
- `install.ps1`: a fresh-workstation installer to download, read, then run from Windows PowerShell or Command Prompt. It installs Git for the user if missing, clones (or reuses a clone), and runs `setup.cmd`. It never overwrites a folder and is safe to rerun. (#8)
- Detection of Claude Code installed with WinGet or npm alongside the native install. `validate.ps1` warns about it, and `setup` removes it only after you confirm. (#6)
- `validate.ps1` rejects personal email addresses in repository content (noreply and `example.com` addresses are allowed), and masks the address in its output. (#8)
- MIT `LICENSE`, `CONTRIBUTING.md` and `SECURITY.md`. The README explains how a team forks and customizes the repository, including renaming `/vult-ship`. (#8)

### Changed

- New-workstation setup is now download, review, run with `install.ps1` from Windows PowerShell or Command Prompt, replacing the manual install, sign-in, clone and bootstrap steps. (#6, #8)
- Shared settings now hold only the security safeguards (the `.env`/`*.pem`/`~/.ssh` deny list). `model`, `theme` and `tui` are no longer shared, so new installs use Claude Code's defaults. Workstations that already have them keep their current values: when the repo stops sharing a preference, sync keeps your value instead of resetting it. (#8)

### Fixed

- Install and validate failed with "The term 'Get-FileHash' is not recognized" when Windows PowerShell 5.1 was started from a PowerShell 7 session, because 5.1 inherited PowerShell 7's `PSModulePath`. Files are now hashed with .NET directly, and `setup.cmd` clears the inherited path. (#6)
- `validate.ps1` now counts every warning it prints. The tool check printed warnings that were left out of the summary, so it could say "0 warning(s)" under visible warnings. A missing PowerShell 7 or winget is now information, since both are optional. `validate.ps1 -Strict` exits 2 on warnings, and `bootstrap.ps1` uses it, so it no longer reports "Done" after warnings. (#5)

## v1.0.0-rc.1

### Added

- Global development standards (`claude/CLAUDE.md`), installed as a managed block in the user `CLAUDE.md`, so existing text outside the block is kept.
- Shared user settings, 3-way merged into `settings.json`. Local keys and locally changed values are kept, and the settings grant no permissions; they only deny reads of `.env`, `*.pem` and `~/.ssh`.
- Skills: `/init-project`, `/production-audit`, `/issue`, `/hotfix`, `/vult-ship`, `/release-candidate`, `/promote-stable`, `/handoff`, `/resume-project`.
- Agent: `production-reviewer`, a read-only reviewer for diffs and PRs.
- Non-admin scripts: `bootstrap.ps1` (tool and sign-in checks, install, validate), `sync.ps1` (fast-forward pull and install, or `-Capture` local edits back into the repo), `validate.ps1` (content, security and drift checks), `restore.ps1` (list and restore timestamped backups).
- Regression tests for install, merge, drift, removal, dry run, restore and capture, run on Windows PowerShell 5.1 and PowerShell 7 in CI.
