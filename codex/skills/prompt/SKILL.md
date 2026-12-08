---
name: prompt
description: Compile the current discussion into a concise, actionable prompt to paste into Claude Code.
---

Use the user's latest decisions and relevant verified project context. Preserve explicit requirements, identify optional suggestions, and keep open decisions open. Include the goal, scope, and observable acceptance criteria at the depth the request needs. Cite only paths or evidence you inspected and omit standing rules already loaded by the receiving project.

Return the pasteable prompt in a fenced block. Exclude private transcript material and credentials. Producing the prompt does not start work or invoke Claude.
