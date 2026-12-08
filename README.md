# agent-config

Shared development standards and skills for Windows workstations. Claude Code support is stable. Codex support is experimental and opt-in. Real-project use requires owner approval. [Codex setup and known runtime limitation](docs/configuration.md#codex-instructions-pilot)

[Codex Advisor](docs/configuration.md#codex-advisor) provides an optional read-only launcher and four advisory skills. The owner verified the authenticated workflow in Render Queue.

- Works as a standard user: no admin rights, no execution policy changes.
- Safe to rerun. Your own settings and edits are kept, and anything replaced is backed up first.
- Use it as is, or fork it as your team's shared configuration ([team setup](docs/team-setup.md)).

## New workstation setup

Open **Windows PowerShell** as yourself (not as administrator; PowerShell 7 isn't needed). Change to your home folder, since the terminal may start in a folder you can't write to such as `C:\Windows\System32`, then download the installer, read it, and run it:

```powershell
cd $HOME
curl.exe -fsSLo .\install.ps1 https://raw.githubusercontent.com/vult-systems/agent-config/main/install.ps1
notepad .\install.ps1
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1
```

In Command Prompt, start with `cd /d "%USERPROFILE%"` instead; the other lines are the same.

The installer gets Git, clones to `%USERPROFILE%\repos\agent-config` on new workstations, and runs `setup.cmd`. Setup asks before it installs or removes anything, then signs you in to GitHub and Claude Code where needed. Existing checkouts can stay where they are. See [updating an existing checkout](docs/installation.md#update-an-existing-checkout).

When it finishes, open a new terminal, start `claude` and type `/` to see the skills. Options, sign-in details and what each step does are in [Installation](docs/installation.md).

## Everyday use

Run these from the repository folder:

```powershell
.\scripts\sync.ps1            # pull the latest shared config and install it
.\scripts\validate.ps1        # check tools, sign-in and local drift
.\scripts\restore.ps1 -Latest # undo the last install
```

Add `-DryRun` to `sync.ps1` to preview changes. How sync treats your local edits and settings is in [Configuration and sync](docs/configuration.md).

## How Claude works

Ask in plain words. Claude matches the rigor to the risk: a visual tweak gets a quick preview from source, a hard bug gets reproduced and investigated, a consequential change gets a plan and a review, and shipping gets the checks the project needs. Say "quick prototype" or "be careful, this ships" to steer it. Security settings and project rules (such as a feature freeze) always apply, Claude asks before consequential or destructive steps, and work reaches the default branch through a PR. See [Skills and workflow](docs/skills.md).

## Skills

**Engineering**

| Skill | What it does | Example |
|---|---|---|
| `/vult-debug` | Reproduces a non-obvious bug with a fast pass/fail loop, finds the root cause, and verifies the fix. Measures before optimising. | `/vult-debug brush strokes lag on the second monitor` |
| `/vult-verify` | Checks work against evidence before calling it done: approved requirements for multi-part work, screenshots against the reference design for visual work. | `/vult-verify the settings dialog against the approved mock` |

**Start and track work**

| Skill | What it does | Example |
|---|---|---|
| `/prompt` | Turns a rough request into a clear prompt grounded in the repository, for you to review, edit and run. Reads the code; never starts the work. | `/prompt add a folder watcher so new renders show up` |
| `/init-project` | Adds project instructions (`AGENTS.md` for every contributor, `CLAUDE.md` for Claude), changelog, version file, CI and labels, scaled to the project and without overwriting anything. Covers projects built on open-source upstreams. | `/init-project Maya shelf tools in Python` |
| `/issue` | Checks for duplicates, then files a well-formed bug, feature, tech-debt or acceptance issue. | `/issue playblast export ignores frame range` |
| `/production-audit` | Read-only audit of a repository against the standards, with ranked findings. | `/production-audit tests` |

**Ship and release**

| Skill | What it does | Example |
|---|---|---|
| `/vult-ship` | Validation in proportion to the change, PR, required checks, merge and branch cleanup. | `/vult-ship 42` |
| `/hotfix` | Smallest safe fix for a released bug, with a regression test and a patch release. | `/hotfix 57` |
| `/release-candidate` | For releases that need real-environment checks first: `vX.Y.Z-rc.N` tag, pre-release, acceptance checklist. | `/release-candidate 1.2.0` |
| `/promote-stable` | Stable `vX.Y.Z`: promotes an accepted release candidate, or releases the default branch directly. | `/promote-stable 1.2.0` |

**Continue work in a new session**

| Skill | What it does | Example |
|---|---|---|
| `/handoff` | Defaults to a local note or pasteable Markdown. Specify `remote` to prepare a remote handoff and approve its Git and GitHub actions separately. | `/handoff local finish the export dialog` |
| `/resume-project` | Inspects the checkout and the applicable saved or pasted handoff before proposing any repository changes. | `/resume-project` |

The engineering skills are optional procedures: Claude may start them when a task calls for one, but type them when you want them. The safeguards that must always hold are in the global instructions and settings, not in skills ([how this works](docs/skills.md#instructions-skills-and-enforcement)). `/prompt` and the skills that push, merge, tag or release only run when you type them. Typing `/vult-ship` approves its push, PR and merge; tags and releases are confirmed first. Planning, code review, simplification and launching the app use Claude Code's built-ins: plan mode, `/code-review`, `/security-review`, `/simplify` and `/run`.

## Documentation

- [Installation](docs/installation.md): installer and setup options, sign-in, exit codes
- [Configuration and sync](docs/configuration.md): what gets installed, local edits, personal settings, backups
- [Skills and workflow](docs/skills.md): how rigor is chosen, handoffs, a typical workflow, upgrading from the modes
- [Troubleshooting](docs/troubleshooting.md): common errors and fixes
- [Team setup](docs/team-setup.md): forking and customizing for your team

Contributions are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities through [SECURITY.md](SECURITY.md). Release history is in [CHANGELOG.md](CHANGELOG.md). Licensed under the [MIT License](LICENSE).
