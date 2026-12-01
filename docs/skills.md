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

## Who can run a skill

Skills that push, merge, tag, release or set up a repository (`/vult-ship`, `/hotfix`, `/release-candidate`, `/promote-stable`, `/handoff`, `/init-project`) run only when you type them. Typing `/vult-ship` approves its normal steps (push, PR, merge once required checks pass, branch cleanup); tags and releases are confirmed first. Claude may start `/vult-debug`, `/vult-verify`, `/issue`, `/production-audit` and `/resume-project` on its own when the task calls for them.

## Built-in Claude Code features we rely on

- **Plan mode** for consequential changes.
- **`/code-review`** (correctness bugs, adjustable effort) and **`/security-review`** replace the old `production-reviewer` agent.
- **`/simplify`** for cleanup of changed code.
- **`/run`** to launch the app and see a change working.
- **`/clear`** between unrelated tasks, after `/handoff local` if the work continues.

## Handoff and resume

| | `/handoff local` | `/handoff remote` (or `/handoff`) |
|---|---|---|
| For | A context reset on this workstation | Continuing on another workstation |
| Writes | A note in `.git/claude-handoff.md` (never committed) | The same note, plus a comment on the branch's draft PR |
| Git | Nothing committed or pushed | Commits (WIP if unfinished), pushes, opens a draft PR if needed |

The note records approved decisions, reference artifacts, Git state, done and outstanding work, verification status and running processes, and points to repository files instead of restating them. `/resume-project` reads the newer of the two notes, compares it with the actual repository, and never discards local work.

## Releases

Routine releases go straight to stable with `/promote-stable X.Y.Z` once their changes are validated. Use `/release-candidate` when a release needs checks in a real environment first (new workstations, hardware, managed machines), run the acceptance checklist, then `/promote-stable vX.Y.Z-rc.N`. The version bump and changelog can go in the work's own PR, and the release skills skip their release PR when they find it already done.

## A typical workflow

1. `/resume-project` at the start of a session to see where things stand.
2. Ask for what you want. Track meaningful work with `/issue`; small fixes need none.
3. `/vult-ship` to validate, open the PR, wait for the required checks and merge.
4. `/handoff local` before clearing a long session, `/handoff remote` before switching machines.
5. Release with `/promote-stable`, or `/release-candidate` first when real-environment checks are needed. A bug found in a release goes through `/hotfix`.

## Upgrading from the modes (v1.0.0-rc.5 and earlier)

`sync.ps1` removes `/vult-fast`, `/vult-dev`, `/vult-prod` and the `production-reviewer` agent, backing them up first. A copy you edited locally is kept and reported instead.

- Projects whose `CLAUDE.md` mentions the modes keep working: the global standards read them as quick, normal and careful. Update the wording when convenient, for example "use `/vult-fast`" becomes "prototype quickly from source".
- Replace "review with `production-reviewer`" with "review with `/code-review`".
- If your personal text outside the managed block refers to the mode table, remove or reword that line.

## Third-party skills

`/vult-debug` and `/vult-verify` are adapted from MIT-licensed skills in [obra/superpowers](https://github.com/obra/superpowers) and [mattpocock/skills](https://github.com/mattpocock/skills). Each skill folder has an `ATTRIBUTION.md` with the source, the upstream revision and the licence. Add further external skills only when a real project needs them, vendored the same way.
