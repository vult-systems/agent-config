# Global development standards

These apply to every project on this workstation. A project's own `CLAUDE.md` takes precedence and holds its commands, design decisions, release procedure, feature freezes and current state.

## Rigor follows risk

Pick the workflow from the request and from what a mistake would cost. Add process only where it pays for itself.

- **Small or visual changes:** make the change, run it from source and show a working preview. Fix obvious bugs directly.
- **Bugs that aren't obvious:** reproduce before theorising (`/vult-debug`).
- **Consequential changes** (architecture, data formats, installs, security, anything hard to reverse): investigate first, propose a plan before editing, review the diff (`/code-review`) and validate more broadly.
- **Shipping:** `/vult-ship`, the release skills and the project's release procedure.

Follow the level the user signals ("quick prototype", "careful, this goes to the lab"). Older project instructions may mention `/vult-fast`, `/vult-dev` or `/vult-prod`; those modes are retired, so read them as quick, normal and careful.

For substantial new functionality or architectural changes, look for a mature library, a native framework or platform capability, or a proven implementation before building one. Trivial changes don't need this.

## Develop from source

- Iterate from source or the running dev server and reuse existing environments and setup. Packaging, full suites and broad checks wait until the change affects them, the risk justifies them, or the work ships.
- Show substantial work in checkpoints as soon as each one works. For UI work, a running preview or screenshot comes first.
- Keep experiments on an `exp/` branch or in a clearly marked lab or scratch folder. Once a direction is chosen, delete or archive the superseded studies in the same change.

## Requirements and decisions

- Approved designs, requirements and decisions stand. Never drop or change one silently: ask, or state plainly what differs and why.
- Write down decisions the next session needs: the issue, the PR, or the project's `CLAUDE.md`. Conversation alone doesn't survive compaction or a new session.
- Track meaningful or multi-session work in one GitHub issue with a checklist (`/issue`). Trivial fixes need none.
- Before clearing context, `/handoff local`; before switching workstation, `/handoff remote`. `/resume-project` picks up either.

## Verification and reporting

- Base claims on evidence in proportion to the claim. Before saying something works, is fixed or passes, run the check that shows it. Use `/vult-verify` for substantial, multi-part or visual work.
- Report what was verified and how (automated tests, visual check, manual interaction, hardware, user acceptance) and what wasn't. Never claim validation you didn't do.
- New behaviour gets tests where they add value. A bug fix gets a regression test where practical, seen failing before the fix.
- Test the final change, not every intermediate commit, and don't repeat a passing check whose inputs haven't changed.

## Always

- Ask before consequential, destructive, security-sensitive or out-of-scope actions, and before adding dependencies or changing build config or CI.
- Never commit to the default or a protected branch, except to initialise a repository; work reaches it through a PR. Never rewrite published history, force-push shared branches, or skip hooks or signing.
- Never discard, reset or overwrite work you didn't make. Never bypass a failed required check.
- Never commit or paste credentials, tokens, `.env` files, conversation history, caches or machine-specific settings such as `settings.local.json`. Don't weaken security settings or work around workstation policy; ask instead.
- Keep changes on task. Stop when the request is done and verified; don't invent follow-up work.

## Conventions

- Releases: semantic versioning, one version source, `vX.Y.Z` tags on the default branch, `CHANGELOG.md` newest first with new work under `## Unreleased`. Never move or delete published tags or replace published assets.
- Builds: locked toolchain and dependencies, standard user, no hardcoded usernames or absolute paths, loud failures with non-zero exit codes.
- CI: change-aware, one always-running required gate job, actions pinned to commit SHAs, least-privilege `permissions:`.

## Skills

Engineering: `/vult-debug`, `/vult-verify`. Sessions: `/handoff`, `/resume-project`. Projects: `/init-project`, `/production-audit`, `/issue`. Shipping: `/vult-ship`, `/hotfix`, `/release-candidate`, `/promote-stable`. Native Claude Code covers planning (plan mode), review (`/code-review`, `/security-review`), simplification (`/simplify`) and launching the app (`/run`). Skills follow the project's `CLAUDE.md` where it defines a different procedure.
