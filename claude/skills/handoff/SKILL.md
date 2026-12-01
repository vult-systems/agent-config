---
name: handoff
description: Save the state of in-progress work so a fresh session can continue it - "local" for a context reset on this workstation (writes a note, pushes nothing), "remote" (the default) to continue on another workstation through a pushed branch and a draft PR comment.
argument-hint: "[local | remote] [notes for the next session]"
disable-model-invocation: true
---

# /handoff

Arguments: $ARGUMENTS

If the first word is `local`, make a **local** handoff. If it is `remote` or anything else, or there are no arguments, make a **remote** handoff (the earlier behaviour of `/handoff`). The rest of the arguments are notes for the next session.

## 1. Gather the state

- Branch, `git status --short`, `git stash list`, the last commit, and commits not on the upstream (`git log @{upstream}..HEAD --oneline`, if there is one).
- Related issue and PR, if any.
- What was verified this session and how, and what wasn't.
- Processes started for this work that are still running (dev server and its URL or port, the app run from source, watchers, background jobs), with how to restart them.

## 2. Write the note

Keep it under about 40 lines. Point to repository files, issues, commits and PRs instead of restating them; record only what the repository doesn't already say.

```markdown
<!-- handoff -->
## Handoff - <YYYY-MM-DD HH:MM> - <branch> @ <short commit>
**Goal:** <one line; link the issue or spec>
**Approved decisions:** <decisions and requirements the user approved this session, and where they are recorded>
**References:** <design files, mockups, screenshots, specs, by path or URL>
**Done:** <bullets, with commits>
**In progress:** <bullets, with file:line>
**Next steps:** <numbered, in order>
**Verification:** <verified: what and how; not verified: what and why>
**Git state:** <uncommitted files, stashes, unpushed commits>
**Running:** <processes, ports, how to restart; or none>
**Open questions:** <bullets>
```

## 3a. Local handoff (context reset on this workstation)

- Write the note to the path printed by `git rev-parse --git-path claude-handoff.md`, replacing any earlier note. The file is inside `.git`, so it is never committed or pushed and doesn't touch the working tree.
- Don't commit, push, or create or comment on a PR. Leave the working tree exactly as it is.
- Report the note's path and tell the user to run `/clear`, then `/resume-project`.

## 3b. Remote handoff (another workstation)

GitHub is the shared state between workstations. Use only the project's branch and PR.

1. **Commit.** Never on the default branch; create the work branch if needed. Finished pieces become focused commits; unfinished work becomes one `WIP: <what and where>` commit with `Refs #N`. Never commit secrets, `.env` files, local settings or large generated files. List anything deliberately left uncommitted under **Git state**.
2. **Push.** `git push -u origin HEAD`.
3. **Draft PR.** If none exists: `gh pr create --draft --title "<title>" --body-file <file>`, referencing the issues.
4. **Post** the note with `gh pr comment <n> --body-file <file>`, and also write it to the local path above.
5. **Report** the PR URL and how to resume on another workstation: `git fetch`, `git switch <branch>`, then `/resume-project`.
