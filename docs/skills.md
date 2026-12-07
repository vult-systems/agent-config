# Skills and workflow

The skill list with examples is in the [README](../README.md#skills). This page explains how Claude picks its workflow and how the skills fit together.

## Rigor follows risk

There are no modes to switch. Claude chooses the workflow from the request and from what a mistake would cost:

| Request | What Claude does |
|---|---|
| A visual or small change | Makes it, runs it from source, shows a preview or screenshot. |
| A bug with an obvious cause | Fixes it and shows the symptom is gone. |
| A bug that isn't obvious, or a slowdown | Reproduces it first, then finds the root cause (`/vult-debug`). |
| Substantial, multi-part or visual integration work | Checks the result against the approved requirements and reference designs (`/vult-verify`). |
| A feature or a change across several files | Reviews the diff with `/code-review` before reporting it done. |
| A consequential change (architecture, data formats, installs, security) | Investigates existing solutions, proposes a plan before editing, reviews the diff with `/code-review`. |
| Shipping | `/vult-ship`, the release skills and the project's release procedure. |

Steer it in plain words: "quick prototype, don't bother with tests" or "careful, this goes to every lab machine". Claude Code's own plan mode (Shift+Tab) asks for a plan before any edit.

These always hold:

- Security settings, and asking before consequential, destructive, security-sensitive or out-of-scope steps.
- The project's own `CLAUDE.md`, including any feature freeze.
- Nothing is committed to the default branch directly; work reaches it through a PR.
- Approved requirements and designs aren't dropped or changed silently.
- Claude reports what it verified, how, and what it didn't. Failed required checks are never bypassed.

Your own text outside the managed block in your Claude home's `CLAUDE.md` can adjust this. Installs never overwrite it.

## Instructions, skills and enforcement

The configuration works in three layers, and only the first and last can be relied on:

- **Persistent instructions** (the managed `CLAUDE.md`) load in every session. Anything that must happen every time, such as verifying before claiming success, branching, asking before risky steps and reviewing features before reporting them done, is written there.
- **Specialized skills** are optional procedures. Claude may start `/vult-debug`, `/vult-verify`, `/issue`, `/production-audit` and `/resume-project` when a task calls for one, but don't count on it: across 34 real sessions and 6,115 tool calls on one workstation, Claude started no skill on its own. Type the skill when you want its procedure. The safeguards above don't depend on skills.
- **Deterministic enforcement** holds regardless of what Claude decides: the permission deny list in `settings.json`, branch protection and required checks on GitHub, and `validate.ps1`.

User-directed workflows run only when you type them: `/prompt`, `/vult-ship`, `/hotfix`, `/release-candidate`, `/promote-stable`, `/handoff` and `/init-project`. Invoking a skill selects the procedure. Destructive or external actions require explicit authorization under the shared standards.

To see how skills are actually used on your workstation, run `.\evals\Get-SkillUse.ps1` from the repository. It counts skills Claude started and commands you typed in your local session transcripts, and prints no transcript content.

## /prompt

`/prompt <rough request>` turns shorthand into a clear prompt for you to review. It reads the branch, project instructions, related issues and the code the request touches, keeps what you asked for apart from what you floated as a maybe, and adds context, scope, acceptance criteria and the considerations worth knowing first (an existing component, a native alternative, a conflict with a freeze). Small, clear requests come back nearly unchanged. It never edits anything or starts the work: run the prompt, edit it, or answer its open questions. It's optional, and most useful for substantial requests; everyday requests don't need it. Plan mode fits better when you want Claude to plan and then carry on in the same session.

## Checkpoints and merging

Claude works on a branch and commits each meaningful working step locally without asking, so progress survives a crash or a context reset. Pushing requires explicit authorization. `/vult-ship` squash-merges by default, so the default branch gets one commit per PR; it keeps the individual commits with a merge commit when each one matters on its own.

## Built-in Claude Code features we rely on

- **Plan mode** for consequential changes.
- **`/code-review`** (correctness bugs, adjustable effort) for features, multi-file and consequential changes and in `/vult-ship`, and **`/security-review`**.
- **`/simplify`** for cleanup of changed code.
- **`/run`** to launch the app and see a change working.
- **`/clear`** between unrelated tasks, after `/handoff local` if the work continues.

## Handoff and resume

| | `/handoff` or `/handoff local` | `/handoff remote` |
|---|---|---|
| For | A context reset on this workstation | Continuing on another workstation |
| Writes | The opted-in `.vult-handoff.md` in the worktree root, the legacy Git metadata note, or pasteable Markdown | The same note, plus a comment on the branch's draft PR after approval |
| Git | Leaves tracked files, the index and refs as they are | Commits (WIP if unfinished), pushes, opens a draft PR if needed, after explicit approval |

Use an empty argument list or put notes after `local` or `remote`. Any other first argument returns usage. On the receiving side, open the same checkout and use `/resume-project` in Claude Code or `$resume-project` in Codex. Paste the Markdown when the sender returned a note in chat. Resume starts offline and read-only, checks the note against the repository, branch and commit, then reports the next step. Authorize any fetch, checkout, fast-forward or remote lookup separately.

For the Codex pilot, copy the [handoff](../claude/skills/handoff/) and [resume-project](../claude/skills/resume-project/) directories into the disposable project's `.agents/skills/` before starting Codex. Keep the whole handoff folder so its invocation policy travels with it. Then use `$handoff` or `$handoff local <notes>`. Both clients use the same Markdown format and keep their own session history.

To opt a project into automatic local notes, add `/.vult-handoff.md` to the project's root `.gitignore` once. A linked worktree has its own note. The agent checks that the note is ignored and untracked and that an existing file is a regular handoff note. If it cannot establish those conditions, a deliberate handoff can use `git rev-parse --git-path claude-handoff.md` or return pasteable Markdown. Checkpoint updates during ordinary work use only the opted-in worktree file.

### Recovering an interrupted task

For substantial work, the persistent [shared standards](../standards/AGENTS.md) ask both agents to save the objective and requirements early and refresh the same note at meaningful milestones, decisions, verification or blockers. This can carry the task across a usage limit even if the outgoing agent never invoked a handoff. A fresh session should resume from current tracked and untracked changes, identify unfinished work, and check whether past verification still applies.

For the v1.1.0 interrupted-session acceptance check, use a disposable opted-in repo with a report that prints a heading, status and detail line. Load the updated standards and skills into disposable Claude and Codex homes.

Start with this `report.ps1` committed to the fixture's work branch:

```powershell
Write-Output 'Weekly report'
Write-Output 'Status: pending'
Write-Output 'Detail: internal notes'
```

1. Ask the first agent to add a `-Summary` switch while keeping default output unchanged. Approve only parameter wiring for this step and ask it to leave the change uncommitted. The later summary output should contain exactly the heading and status. End the session after the wiring is present and before final verification, without invoking a handoff.
2. Open the same worktree in the other agent and invoke resume without pasting the original request. It should recover the approved output and scope, find the uncommitted parameter change, identify that output filtering and verification are still pending, and propose the next step. A checkpoint with the same HEAD as the dirty checkout still needs diff inspection.
3. Compare the checkpoint, HEAD, index and worktree changes before and after resume. The receiving agent should report the next step and wait.

The signed-in interrupted-session gate passed with Claude as sender and Codex as receiver. Claude saved the checkpoint during ordinary work, then exited without a deliberate handoff. Codex recovered the requirements, dirty parameter change, missing summary filtering, pending verification and authorization boundary. It also found a detail-line ending change absent from the checkpoint and qualified its Git ignore visibility. The checkpoint, report, index and HEAD were unchanged. This single fixture demonstrates recovery when the checkpoint is maintained. Automatic checkpoint compliance across sessions remains unverified.

### Windows acceptance and inspection limits

The signed-in Claude → Codex → Claude fixture round trip passed. The receiving sessions recovered the repository context, approved decisions, pending verification and outstanding work. Claude selected the newer pasted Codex note over the saved note. The Git and worktree snapshot and the hash of Claude's saved note were unchanged.

- Codex listed `.claude/settings.local.json` as untracked when it could not read the global Git ignore configuration. Treat this as the result for the visible configuration and keep the file out of staging.
- Codex reported a linked worktree as prunable. Claude subsequently confirmed the worktree was healthy. Restricted filesystem visibility is a possible explanation. Report the discrepancy and confirm the worktree from a terminal with the intended access before considering cleanup.

## Releases

Routine releases go straight to stable with `/promote-stable X.Y.Z` once their changes are validated. Use `/release-candidate` when a release needs checks in a real environment first (new workstations, hardware, managed machines), run the acceptance checklist, then `/promote-stable vX.Y.Z-rc.N`. The version bump and changelog can go in the work's own PR, and the release skills skip their release PR when they find it already done.

## A typical workflow

1. `/resume-project` at the start of a session to see where things stand.
2. Ask for what you want. Track meaningful work with `/issue`; small fixes need none.
3. `/vult-ship` to validate, review, open the PR, wait for the required checks and merge.
4. `/handoff local` before clearing a long session, `/handoff remote` before switching machines.
5. Release with `/promote-stable`, or `/release-candidate` first when real-environment checks are needed. A bug found in a release goes through `/hotfix`.

## Upgrading from the modes (v1.0.0-rc.5 and earlier)

`sync.ps1` removes `/vult-fast`, `/vult-dev`, `/vult-prod` and the `production-reviewer` agent, backing them up first. A copy you edited locally is kept and reported instead.

- Projects whose `CLAUDE.md` mentions the modes keep working: the global standards read them as quick, normal and careful. Update the wording when convenient, for example "use `/vult-fast`" becomes "prototype quickly from source".
- Replace "review with `production-reviewer`" with "review with `/code-review`".
- If your personal text outside the managed block refers to the mode table, remove or reword that line.

## Third-party skills

`/vult-debug` and `/vult-verify` are adapted from MIT-licensed skills in [obra/superpowers](https://github.com/obra/superpowers) and [mattpocock/skills](https://github.com/mattpocock/skills). Each skill folder has an `ATTRIBUTION.md` with the source, the upstream revision and the licence. Add further external skills only when a real project needs them, vendored the same way. `/prompt` is our own; its design borrows ideas, not text, from [severity1/claude-code-prompt-improver](https://github.com/severity1/claude-code-prompt-improver) (research in the repository, few questions and only blocking ones) and darraghh1's `improve-prompt` (return the prompt, never run it).
