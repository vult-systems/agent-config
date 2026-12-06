---
name: init-project
description: Bring a new or existing repository up to the standards, scaled to its maturity, collaboration and risk - project instructions that contributors without Claude Code can read, changelog, version source, .gitignore, change-aware CI, upstream policy for projects built on open-source software - without disturbing what already exists.
argument-hint: "[what the project is / its stack]"
disable-model-invocation: true
---

# /init-project

Set up the repository in the current directory. Context from the user: $ARGUMENTS

## 1. Inspect before changing anything

- `git status`, `git remote -v`, default branch, existing tags.
- Existing `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `README.md`, `CHANGELOG.md`, `.gitignore`, `.github/workflows/`, other tools' instruction files, issue labels (`gh label list`).
- Stack, setup/build/test/lint commands, and where the version lives (`package.json`, `pyproject.toml`, a constants file, ...).
- **Origin:** new, existing, or built on an upstream open-source project (a fork, vendored code, or a plugin or integration against its APIs). For upstream-based work, find the upstream repository, the release it tracks and how it is extended today.
- **Profile:** a personal prototype, a shared tool (several contributors), or production (deployed, people depend on it). Ask if it isn't clear; it decides what step 4 adds.

Report what exists, what's missing and the profile you assume. **Never overwrite an existing file**; propose edits to it instead.

## 2. Repository

- Not a git repo: ask before `git init -b main`.
- No GitHub remote: ask before `gh repo create <owner>/<name> --private --source . --remote origin`. Private by default.
- Everything after the initial commit goes on a branch, `chore/init-project`.

## 3. Project instructions

Keep three layers apart:

- **Global standards** come from each developer's own configuration. Don't copy them into the project.
- **Project requirements** everyone must follow (commands, design decisions, contribution workflow, upstream policy, production rules, current state) are version-controlled. For a shared tool, production project or upstream-based project, put them in `AGENTS.md` from [templates/AGENTS.md](templates/AGENTS.md), so contributors using other tools or none can read them, and add `CLAUDE.md` from [templates/CLAUDE.md](templates/CLAUDE.md), which imports it. A personal prototype can keep a single `CLAUDE.md`.
- **Personal preferences** stay out of the repository: the developer's user-level `CLAUDE.md`, or a gitignored `CLAUDE.local.md`.

In an existing repository with a `CLAUDE.md`, propose which parts move to `AGENTS.md`; don't move them without agreement. Fill in only commands you ran successfully, and keep the file project-specific.

## 4. Create only what's missing, scaled to the profile

Every project:
- `.gitignore` for the stack, including `.env`, `.env.*`, build outputs, caches, `.claude/settings.local.json` and `CLAUDE.local.md`.
- Setup that works from a clean clone with locked dependencies, as one documented command. Add a dev container or similar only if the team already uses one.

Shared tools add:
- `CHANGELOG.md` from [templates/CHANGELOG.md](templates/CHANGELOG.md) and one version source, reusing the stack's manifest if it has one. Record where it is in the instructions.
- `.github/workflows/ci.yml` from [templates/ci.yml](templates/ci.yml): docs-only PRs skip the tests, and the always-running `ci` job is the one required check. Fill in the project's own lint and test commands and dependency caching. Pin actions to SHAs: `gh api repos/actions/checkout/commits/<tag> --jq .sha`, written as `uses: actions/checkout@<sha> # <tag>`. Add an OS or version matrix only if the project has to support several.
- The Contributing section: branches, PRs, required checks, review.
- Labels, skipping any that exist: `bug`, `enhancement`, `documentation`, `tech-debt`, `release-blocker` (`gh label create <name>`).

Production projects add, on top of the shared-tool items:
- The Production section: environments, the deployment and configuration tooling used, who may deploy, health checks and rollback.
- `.env.example` naming each required setting without values. Secrets come from the environment or a secret store.

Upstream-based projects add:
- The Upstream section: upstream remote and tracked release, the extension points used, where any divergence lives and why, and how to update to a new upstream release.

Don't add frameworks, dependencies, tooling or structure the project doesn't need.

## 5. Verify and deliver

- Run the setup, test and lint commands from the instructions; fix what you introduced.
- Commit, push, and open one PR that lists what was created, the profile, and how it was verified.
- Report what's left for the user: branch protection (require a PR and the `ci` check; protection needs a public repository or a paid plan), secrets CI needs, and for upstream-based projects any divergence to review.
