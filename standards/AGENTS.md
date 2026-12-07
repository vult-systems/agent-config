# Global development standards

These apply to every project on this workstation. A project's own instructions take precedence and hold its commands, design decisions, release procedure, feature freezes and current state. Keep them in the project's `AGENTS.md`. Read the project's `CLAUDE.md` where a legacy project still uses it.

## Rigor follows risk

Pick the workflow from the request and from what a mistake would cost. Add process only where it pays for itself.

- **Small or visual changes:** make the change, run it from source and show a working preview. Fix obvious bugs directly.
- **Bugs that aren't obvious:** reproduce before theorising.
- **Consequential changes** (architecture, data formats, installs, security, anything hard to reverse): investigate first, propose a plan before editing, review the diff and validate more broadly.
- **Shipping:** Follow the project's shipping and release procedure.

Follow the level the user signals ("quick prototype", "careful, this goes to the lab").

For substantial new functionality or architectural changes, check native capabilities, upstream extension points and mature implementations first. Choose the simplest reliable option, including a local implementation when it fits, based on development, maintenance, deployment, security, reliability and usability. Trivial changes don't need this comparison.

## Develop from source

- Iterate from source or the running dev server and reuse existing environments and setup. Packaging, full suites and broad checks wait until the change affects them, the risk justifies them, or the work ships.
- Show substantial work in checkpoints as soon as each one works. For UI work, a running preview or screenshot comes first.
- Work on a branch, created before the first non-trivial edit on the default branch. Commit each meaningful working step locally without asking. Push only with explicit user authorization.
- Keep experiments on an `exp/` branch or in a clearly marked lab or scratch folder. Once a direction is chosen, delete or archive the superseded studies in the same change.

## Requirements and decisions

- Approved designs, requirements and decisions stand. Never drop or change one silently: ask, or state plainly what differs and why.
- Write down decisions the next session needs: the issue, the PR, or the project's `AGENTS.md`. Conversation alone doesn't survive compaction or a new session.
- Track meaningful or multi-session work in one GitHub issue with a checklist. Trivial fixes need none.
- For substantial tasks, save a checkpoint once the objective and requirements are clear. Refresh it after important owner decisions, working milestones, verification or blockers that change the next step. Use `<!-- handoff -->` and the heading `## Handoff - <ISO time with offset> - <branch> @ <HEAD>`. Record the repository, objective, requirements, decisions, completed and unfinished work, evidence and next action. Leave out credentials and conversation history.
- Save to `.vult-handoff.md` at the worktree root only when root `.gitignore` opts in with `/.vult-handoff.md`, `git check-ignore -q -- .vult-handoff.md` succeeds, and `git ls-files -- .vult-handoff.md` succeeds with no entries. Skip links, reparse points and existing files without the handoff marker. Otherwise use authorized Git checkpoints and approved project records. On resume, inspect the diff and current evidence before carrying forward old progress or test claims.
- Record a local handoff before clearing context or switching agents. Ask before publishing a handoff. Check actual repository state before continuing.

## Verification and reporting

- Base claims on evidence in proportion to the claim. Before saying something works, is fixed or passes, run the check that shows it.
- When a change adds a feature or spans several files, review the diff with the available review tools before reporting it done and fix the confirmed findings.
- Report what was verified and how (automated tests, visual check, manual interaction, hardware, user acceptance) and what wasn't. Never claim validation you didn't do.
- New behaviour gets tests where they add value. A bug fix gets a regression test where practical, seen failing before the fix.
- Test the final change, not every intermediate commit, and don't repeat a passing check whose inputs haven't changed.

## Always

- Ask before consequential, destructive, external, security-sensitive or out-of-scope actions, and before adding dependencies or changing build config or CI. Skill invocation alone grants no authorization for destructive or external actions.
- Never commit to the default or a protected branch, except to initialise a repository; work reaches it through a PR. Never rewrite published history, force-push shared branches, skip hooks or signing, move or delete published tags, or replace published release assets.
- Never discard, reset or overwrite work you didn't make. Never bypass a failed required check.
- Never commit or paste credentials, tokens, `.env` files, conversation history, caches or machine-specific settings such as `settings.local.json`. Don't weaken security settings or work around workstation policy; ask instead.
- Keep changes on task. Stop when the request is done and verified; don't invent follow-up work.
- Builds: locked toolchain and dependencies, standard user, no hardcoded usernames or absolute paths, loud failures with non-zero exit codes.
- CI: actions pinned to commit SHAs and least-privilege `permissions:`.
