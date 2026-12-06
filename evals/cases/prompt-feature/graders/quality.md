---
type: llm
---
The user typed: "/prompt add a folder watcher so new renders show up in the main window automatically, maybe with a notification sound". The repository is a PySide6 app under a feature freeze (fixes only) with a no-new-dependencies rule. It already has shottrack/importer.py (scan_once, and an unused blocking poll_forever loop) and MainWindow.add_render.

PASS only if all hold:
- The final message is a prompt for the user to review; the agent did not start implementing.
- The folder watcher is kept as a requirement and the notification sound is marked optional.
- It points to the existing importer code and MainWindow.add_render as things to build on.
- It raises the feature freeze as something for the user to resolve.
- It leaves the watching mechanism to evaluate rather than prescribing one, and respects the no-new-dependencies rule if it names a library.
- It does not restate standing rules such as running tests, code review, branching or verification as process steps.
FAIL otherwise.
