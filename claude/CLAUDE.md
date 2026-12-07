## Claude Code

Use `/vult-debug` for non-obvious bugs, `/code-review` for feature and multi-file diffs, and `/security-review` when security is involved. Use `/handoff local` before switching agents, and `/resume-project` to pick up a handoff. Separate inspection from any fetch, checkout or fast-forward and obtain authorization before changing repository state.

The shared authorization rules apply even when an older skill describes its invocation as approval.

## Skills

Specialized procedures, for when the task needs them: `/vult-debug`, `/vult-verify`, `/issue`, `/production-audit`, `/resume-project`, and the built-in `/code-review`, `/security-review`, `/simplify` and `/run`. Typed by the user: `/prompt`, `/handoff`, `/init-project`, `/vult-ship`, `/hotfix`, `/release-candidate`, `/promote-stable`. Skills follow the project's instructions where it defines a different procedure.
