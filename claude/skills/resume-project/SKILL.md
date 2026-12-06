---
name: resume-project
description: Resume work on the current repository after a context reset or on another workstation - check the actual repository state, read the project CLAUDE.md and the latest local or remote /handoff note, CI and issue status, then summarise where things stand and the next steps. Use at the start of a session, after /clear, or after switching machines.
argument-hint: "[branch or PR number]"
---

# /resume-project

Target: $ARGUMENTS (default: the current branch)

Stay read-only until the user agrees the next step. Fetching and fast-forwarding are fine. Never discard, stash, reset or overwrite local work.

1. **Repository state.** `git status`, `git stash list`, the current branch and its last commits. Then `git fetch --prune` and ahead/behind.
   - Given a PR or branch and a clean worktree: `gh pr checkout <n>` or `git switch <branch>`. With local changes, stop and ask.
   - Fast-forward only (`git pull --ff-only`). If the branch has diverged, stop and report.
2. **Project context.** Read the project's `CLAUDE.md` or `AGENTS.md` (commands, freezes, current state) and the `## Unreleased` section of `CHANGELOG.md` if there is one.
3. **Handoff notes.** Read both, if they exist:
   - local: the file at `git rev-parse --git-path claude-handoff.md`;
   - remote: the newest PR comment containing `<!-- handoff -->` (`gh pr view --json number,title,state,isDraft,body,comments`), or else the linked issue's comments.

   Use the newer one, and say which. Compare the note's commit and Git state with the actual repository: report commits made since, and uncommitted files or stashes the note doesn't mention. The repository is the truth; the note is a guide.
4. **Running processes.** If the note lists processes or ports, check whether they're still running (`Get-Process`, `Test-NetConnection -ComputerName localhost -Port <n>`). Don't restart anything yet.
5. **Status.** If there's a PR or remote: `gh pr checks`, `gh run list --branch <branch> -L 3`, the linked issues and open `release-blocker` issues.
6. **Health.** Run the project's fast test or smoke command if it's cheap, and report the result.
7. **Summary**, briefly:
   - where things stand, and which note it came from;
   - approved decisions and reference artifacts from the note;
   - commits and changes since the note;
   - next steps, checked against the current code;
   - blockers, risks and open questions.

   Then ask which step to start with.
