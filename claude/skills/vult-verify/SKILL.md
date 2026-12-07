---
name: vult-verify
description: Check work against evidence before reporting it done - the check that proves each claim, reconciliation against approved requirements for multi-part work, and screenshot comparison against reference designs for visual integration. Use before saying substantial, multi-part or visual work is complete, fixed or passing, and before shipping it.
---

# /vult-verify

Claude invocation arguments: $ARGUMENTS

In Codex, use the scope stated after the skill mention. Ignore an unexpanded Claude argument placeholder.

A completion claim is only as good as the check behind it. Match the effort to the claim: a one-line fix needs the one check that shows it works, a multi-part feature needs its requirements reconciled, a visual integration needs to be compared with its reference.

## 1. Each claim gets its proof

For every claim you're about to make, identify the check that would prove it, run it now on the final code, and read the result (exit code, failure count, actual output).

| Claim | Evidence | Not enough |
|---|---|---|
| Tests pass | This run's output with zero failures | An earlier run, "should pass" |
| Bug fixed | The original symptom no longer reproduces | The code changed |
| Regression test works | Seen failing without the fix, passing with it | Passing once |
| Builds | The build command exits 0 | Lint or tests passing |
| Looks right | A screenshot of the running app | Tests passing, code that "should" render |
| Delegated work done | The diff shows the change | The agent's report |

If a check can't run here (hardware, another workstation, a user decision), say so; don't paper over it. Words like "should", "probably" and "seems to" in a report mean a check is missing.

## 2. Requirements (substantial or multi-part work)

Re-read the request, issue checklist, spec and decisions recorded in the PR or project instructions. List each item and mark it **done** (with its evidence), **changed** (what differs and who approved it) or **missing**. Never drop or reinterpret an approved item silently.

## 3. Visual fidelity (substantial UI or design integration)

- Open the actual reference artifacts (mockups, design files, screenshots, the approved study) instead of working from memory or a summary.
- Run the real interface from source and capture it at the same size and state as the reference using the project's available tools, such as `QWidget.grab()` for Qt or a browser screenshot for web.
- Compare them side by side, element by element: layout, spacing, sizes, colour, typography, icons, states. List each difference, then fix it or report it.
- Tests passing doesn't show the UI matches. For small visual tweaks, one screenshot is enough.

## 4. Report

Keep it short and keep the kinds of evidence apart:

- **Verified:** what, and how (automated tests, visual comparison, manual interaction, hardware run).
- **Not verified:** what remains, and who or what can check it (hardware, another workstation, user acceptance).
- **Differences from the request:** anything changed or missing.

Adapted from obra/superpowers `verification-before-completion` (MIT). See `ATTRIBUTION.md`.
