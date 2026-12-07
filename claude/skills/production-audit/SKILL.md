---
name: production-audit
description: Read-only audit of a repository against the standards, scaled to the project - CI, tests, versioning, builds, security, architecture, upstream divergence and docs - with ranked findings and evidence. Use before a major release or when adopting an existing project.
argument-hint: "[focus area]"
---

# /production-audit

Claude invocation arguments: $ARGUMENTS

Audit the current repository. In Codex, use the focus stated after the skill mention. Ignore an unexpanded Claude argument placeholder.

**Read-only.** Don't edit files, change git state, or write to GitHub. You may run the project's tests, lint and build when they are safe and local. Check local evidence first, obtain authorization for external GitHub checks, and report unavailable information as unverified.

Read the project's `CLAUDE.md` or `AGENTS.md` first and audit against it as well as the global standards. Judge findings by the project's risk: an internal tool doesn't need what a published product does. Back every finding with evidence: `file:line`, a command and its output, or a URL.

## Checks

1. **Repository**: `git --no-optional-locks -c core.fsmonitor=false status --short --branch`; default branch; stale branches; branch protection if authorized. An inaccessible GitHub response does not establish whether protection exists.
2. **Secrets**: `git ls-files` for `.env`, keys, credential files, `settings.local.json`; grep tracked files for tokens and private keys; `.gitignore` coverage.
3. **CI**: runs on PRs and the default branch without duplicate push and PR runs; change-aware, with a required gate check that path filtering can't leave pending; actions pinned to SHAs; least-privilege `permissions:`; recent runs on the default branch (`gh run list --branch <default> -L 5`).
4. **Tests**: a suite exists and passes (run it); recent fixes have regression tests where practical.
5. **Versioning and releases**: one version source; semver tags; `CHANGELOG.md` with `## Unreleased` and a section per release; release artifacts built by CI.
6. **Builds and deployment**: locked dependencies; no hardcoded usernames or absolute paths; works without admin; clear failure messages.
7. **Docs**: README covers setup and usage; the commands in `CLAUDE.md` and README work.
8. **Dependencies**: unused or unjustified ones. Don't install new scanners to check.
9. **Architecture**: duplicated controls or helpers, modules with several unrelated responsibilities, and custom infrastructure that a native capability or mature library already provides. Report the cost of keeping each, not only that it exists.
10. **Upstream divergence**, for projects built on open-source software: how far the code has drifted from the upstream release it tracks (`git diff <upstream-tag> --stat` on vendored or forked code), which changes could use official extension points instead, and which belong upstream.
11. **Project instructions**: `AGENTS.md` or `CLAUDE.md` exists and its commands work; contribution steps are readable by people who don't use Claude Code.
12. **Issues**: open `release-blocker` issues.

## Report

1. Findings table, most severe first: severity (`blocker` / `high` / `medium` / `low`), area, evidence, recommended fix.
2. What passed, briefly.
3. What you couldn't verify, and why.

Then offer to file `blocker` and `high` findings via the issue workflow, grouped where related. Only file after the user confirms.
