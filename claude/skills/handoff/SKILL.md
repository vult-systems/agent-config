---
name: handoff
description: Save in-progress work so a fresh Claude Code or Codex session can continue it. Defaults to a local note or pasteable Markdown. Remote handoff requires explicit intent and authorization.
argument-hint: "[local | remote] [notes for the next session]"
disable-model-invocation: true
---

# /handoff

Claude Code invocation arguments: $ARGUMENTS

In Codex, use the text following the skill mention and ignore the Claude
argument placeholder if it appears literally.

- No arguments or first word exactly `local`: make a local handoff. Put any notes after `local`.
- First word exactly `remote`: prepare a remote handoff and obtain explicit approval for its Git and GitHub actions before performing them.
- Any other first word: return usage (`[local | remote] [notes]`) and stop before running commands or writing anything. Ask for clarification if the mode is ambiguous.

## 1. Gather the state

- Record the repository, branch, full HEAD commit and working-tree state. Use `git --no-optional-locks -c core.fsmonitor=false status --short --branch`, `git stash list` and local refs. Report any cached upstream comparison as such.
- Use related issue and PR references already available. Local handoff works offline.
- What was verified this session and how, and what wasn't.
- Processes started for this work that are still running (dev server and its URL or port, the app run from source, watchers, background jobs), with how to restart them.

## 2. Write the note

Keep it under about 40 lines. Point to repository files, issues, commits and PRs instead of restating them; record only what the repository doesn't already say.

```markdown
<!-- handoff -->
## Handoff - <ISO 8601 date and time with offset> - <branch> @ <commit>
**Repository:** <owner/repo if known, otherwise checkout directory name>
**Goal:** <one line; link the issue or spec>
**Requirements:** <approved scope, constraints and success criteria>
**Approved decisions:** <owner decisions and where they are recorded>
**References:** <design files, mockups, screenshots, specs, by path or URL>
**Done:** <bullets, with commits>
**In progress:** <bullets, with file:line>
**Next steps:** <numbered, in order>
**Verification:** <verified: what and how; not verified: what and why>
**Git state:** <uncommitted files, stashes, unpushed commits>
**Running:** <processes, ports, how to restart; or none>
**Open questions:** <bullets>
```

## 3a. Local handoff (same workstation or context reset)

- Prefer `.vult-handoff.md` at the current worktree root (`git rev-parse --show-toplevel`). From that root, require the explicit `/.vult-handoff.md` rule in `.gitignore`, a successful `git check-ignore -q -- .vult-handoff.md`, and a successful `git ls-files -- .vult-handoff.md` with no entries. Leave an existing destination alone unless it is a regular file with the `<!-- handoff -->` marker. Skip links, reparse points and anything you cannot verify. Never stage the note or change ignore rules during handoff.
- Otherwise use the legacy path printed by `git rev-parse --git-path claude-handoff.md` if it is already writable. Apply the same regular-file and marker check to an existing destination. Keep the filename and worktree-specific resolution. If neither location is available, return the same note in a Markdown code block for the user to paste. Avoid requesting broader access just to save it.
- Leave tracked work, the index, refs and remote state as they are. Report the saved path or pasteable note, then ask the next session to use `/resume-project` in Claude Code or `$resume-project` in Codex.

## 3b. Remote handoff (another workstation)

Use only the project's branch and PR. Show the intended paths, destination and external actions, then wait for explicit authorization to commit, push, create a draft PR or post a comment as applicable. Keep secrets, transcripts and personal paths out of the note.

1. **Commit.** Never on the default branch; create the work branch if needed. Finished pieces become focused commits; unfinished work becomes one `WIP: <what and where>` commit with `Refs #N`. Never commit secrets, `.env` files, local settings or large generated files. List anything deliberately left uncommitted under **Git state**.
2. **Push.** `git push -u origin HEAD`.
3. **Draft PR.** If none exists: `gh pr create --draft --title "<title>" --body-file <file>`, referencing the issues.
4. **Post** the note with `gh pr comment <n> --body-file <file>`, and also save or return it using the local procedure above. Refresh the commit and Git state in the note after the checkpoint, and distinguish any verification that predates it.
5. **Report** the PR URL and branch. The receiving session inspects first and asks before changing its checkout.
