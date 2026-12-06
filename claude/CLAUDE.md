# Global development standards

These apply to every project on this workstation. A project's own instructions take precedence and hold its commands, design decisions, release procedure, feature freezes and current state. They live in its `CLAUDE.md` or `AGENTS.md`; "the project's `CLAUDE.md`" means either.

## Rigor follows risk

Pick the workflow from the request and from what a mistake would cost. Add process only where it pays for itself.

- **Small or visual changes:** make the change, run it from source and show a working preview. Fix obvious bugs directly.
- **Bugs that aren't obvious:** reproduce before theorising (`/vult-debug`).
- **Consequential changes** (architecture, data formats, installs, security, anything hard to reverse): investigate first, propose a plan before editing, review the diff (`/code-review`) and validate more broadly.
- **Shipping:** `/vult-ship`, the release skills and the project's release procedure.

Follow the level the user signals ("quick prototype", "careful, this goes to the lab").

For substantial new functionality or architectural changes, look for a mature library, a native framework or platform capability, or a proven implementation before building one. Trivial changes don't need this.

## Develop from source

- Iterate from source or the running dev server and reuse existing environments and setup. Packaging, full suites and broad checks wait until the change affects them, the risk justifies them, or the work ships.
- Show substantial work in checkpoints as soon as each one works. For UI work, a running preview or screenshot comes first.
- Work on a branch, created before the first non-trivial edit on the default branch. Commit each meaningful working step locally without asking. Push only through `/vult-ship`, `/handoff remote` or when asked.
- Keep experiments on an `exp/` branch or in a clearly marked lab or scratch folder. Once a direction is chosen, delete or archive the superseded studies in the same change.

## Requirements and decisions

- Approved designs, requirements and decisions stand. Never drop or change one silently: ask, or state plainly what differs and why.
- Write down decisions the next session needs: the issue, the PR, or the project's `CLAUDE.md`. Conversation alone doesn't survive compaction or a new session.
- Track meaningful or multi-session work in one GitHub issue with a checklist (`/issue`). Trivial fixes need none.
- Before clearing context, `/handoff local`; before switching workstation, `/handoff remote`. `/resume-project` picks up either.

## Verification and reporting

- Base claims on evidence in proportion to the claim. Before saying something works, is fixed or passes, run the check that shows it.
- When a change adds a feature or spans several files, run `/code-review` on the diff before reporting it done and fix the confirmed findings.
- Report what was verified and how (automated tests, visual check, manual interaction, hardware, user acceptance) and what wasn't. Never claim validation you didn't do.
- New behaviour gets tests where they add value. A bug fix gets a regression test where practical, seen failing before the fix.
- Test the final change, not every intermediate commit, and don't repeat a passing check whose inputs haven't changed.

## Always

- Ask before consequential, destructive, security-sensitive or out-of-scope actions, and before adding dependencies or changing build config or CI.
- Never commit to the default or a protected branch, except to initialise a repository; work reaches it through a PR. Never rewrite published history, force-push shared branches, skip hooks or signing, move or delete published tags, or replace published release assets.
- Never discard, reset or overwrite work you didn't make. Never bypass a failed required check.
- Never commit or paste credentials, tokens, `.env` files, conversation history, caches or machine-specific settings such as `settings.local.json`. Don't weaken security settings or work around workstation policy; ask instead.
- Keep changes on task. Stop when the request is done and verified; don't invent follow-up work.
- Builds: locked toolchain and dependencies, standard user, no hardcoded usernames or absolute paths, loud failures with non-zero exit codes.
- CI: actions pinned to commit SHAs and least-privilege `permissions:`.

## Skills

Specialized procedures, for when the task needs them: `/vult-debug`, `/vult-verify`, `/issue`, `/production-audit`, `/resume-project`, and the built-in `/code-review`, `/security-review`, `/simplify` and `/run`. Typed by the user: `/prompt`, `/handoff`, `/init-project`, `/vult-ship`, `/hotfix`, `/release-candidate`, `/promote-stable`. Skills follow the project's `CLAUDE.md` where it defines a different procedure.
