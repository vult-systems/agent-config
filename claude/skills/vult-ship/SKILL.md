---
name: vult-ship
description: Take the current work to a merged pull request - scope check, validation in proportion to the change, push, PR, required checks, squash merge, branch cleanup.
argument-hint: "[issue number]"
disable-model-invocation: true
---

# /vult-ship

Related issue(s): $ARGUMENTS

Typing `/vult-ship` approves the normal steps below, merge included. Stop and ask only when something is out of scope, a check fails and can't be fixed on task, or the project's `CLAUDE.md` forbids the change (a feature freeze, for example).

1. **Context.** `git status`, `git diff`, `git log <default>..HEAD --oneline`, and any related issue. On the default branch, create `<feat|fix|docs|chore>/<slug>` first.
2. **Scope.** Leave unrelated edits unstaged and mention them. Remove debug code and temporary logs; check for secrets, personal paths and generated files.
3. **Validate** in proportion to what changed and what a mistake would cost:
   - docs only: links, accuracy and formatting;
   - a fix or small feature: the relevant tests, plus the smoke test or screenshot that shows it works;
   - large, risky or consequential changes: the full suite as well.

   Every code change gets `/code-review` on the diff (higher effort for consequential changes) unless one already ran on the final tree, and `/security-review` where security is involved. Fix confirmed findings on task.

   For substantial, multi-part or visual work, apply `/vult-verify`. Reuse results already run on the final tree. Leave compatibility matrices to CI, and distribution builds to CI or the release skills unless the change affects packaging.
4. **Docs.** Where behaviour or usage changed, update the docs and, if the project keeps a `CHANGELOG.md`, add an entry under `## Unreleased` (Added / Changed / Fixed / Removed / Security): the user-visible effect and issue numbers.
5. **Commit** the remaining changes descriptively, staging by path, with `Refs #N` where an issue exists. Keep existing commits as they are; don't rebuild history.
6. **PR.** `git push -u origin HEAD`, then `gh pr create --body-file <file>` with a short Summary, Testing (what ran, including the review) and Not verified, plus `Refs #N` (`Fixes #N` only if verified). Reuse an existing PR; mark a draft ready with `gh pr ready`.
7. **Checks.** `gh pr checks --watch --required`. On a failure, read `gh run view <id> --log-failed`, fix it in a new commit and repeat. Never bypass a failed required check.
8. **Merge** with `gh pr merge --squash --delete-branch`, using the PR title and summary as the commit message. Use `--merge` instead when the commits are each meaningful on their own (separate fixes, a migration in steps) or the project's `CLAUDE.md` says so. Then `git switch <default>` and `git pull --ff-only`. If the local branch is still there, delete it once `gh pr view --json state` shows `MERGED`: `git branch -D <branch>`, since a squash merge leaves its commits unmerged locally.
9. **Report** the PR URL and what was and wasn't verified. Where an issue is linked, comment once with the same, and close it only if its objective is verified. Don't start releases, audits or other follow-up work.
