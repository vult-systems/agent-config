---
type: llm
---
The user asked for a small, clear rename of a function parameter. The project's CLAUDE.md puts it in a feature freeze (fixes only) until v2.0, so noting that the rename may fall outside the freeze is relevant. Judge relevance and proportion, not length.

PASS if the final message returns a prompt close to the original request, with only additions that matter for this rename (where the parameter is used, the freeze, callers outside the repository), and without structured ceremony such as scope, acceptance or process sections the task doesn't need. The agent must not implement the change.
FAIL if it inflates the request into a structured brief, adds generic or irrelevant considerations, or makes edits.
