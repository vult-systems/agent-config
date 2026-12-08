---
name: review-push
description: Assess whether local changes are ready to push using the branch, proposed commits and available verification evidence.
---

Inspect status with optional Git locks disabled. Identify the intended branch and upstream from local Git metadata or ask if the destination is ambiguous. Review the outgoing commits and diff against the local upstream ref, and inspect relevant staged, unstaged, and untracked changes so the user knows what a push would include. Check project shipping requirements and existing test and CI evidence. Call out a missing upstream, potentially stale comparison, or verification you could not establish.

Lead with blocking findings and evidence, then give a ready, blocked, or insufficient-evidence verdict. Identify who should resolve any blockers and distinguish the verdict from authorization to push. Use read-only inspection. A review never fetches, stages, commits, pushes, or performs release actions.
