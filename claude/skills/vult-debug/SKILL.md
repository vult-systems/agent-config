---
name: vult-debug
description: Diagnose a bug, failure, crash, hang or slowdown whose cause isn't obvious - reproduce it with a fast pass/fail loop, find the root cause, measure before optimising, and verify the actual fix. Use when something is broken, failing, flaky or slow and the fix isn't clear from reading the code.
---

# /vult-debug

Claude invocation arguments: $ARGUMENTS

In Codex, use the problem stated after the skill mention. Ignore an unexpanded Claude argument placeholder.

If the cause is obvious from the code or error, fix it, show the original symptom is gone, and stop. Use the steps below when it isn't.

## 1. Reproduce before theorising

Build a feedback loop: one command that drives the real code path and goes red on *this* symptom. Run it and watch it fail before forming theories. Options, roughly in order:

- a failing test at the seam that reaches the bug;
- a script or CLI call with a fixture input, compared against known-good output;
- running the app from source with logging and a recorded sequence of steps;
- a differential run (old vs new commit, two configs) or `git bisect run` when it worked before.

Make the loop fast and deterministic: narrow it, seed randomness, pin inputs. For intermittent bugs, raise the reproduction rate (repeat, stress, narrow timing) until it's debuggable. If the bug needs a human (pen input, multi-monitor hardware, a DCC host), give the user exact steps and what to report back.

If you can't reproduce it, say so, list what you tried, and ask for the environment, a log or a capture. Don't guess at fixes without a loop.

## 2. Find the root cause

- Read the full error and stack trace. Check recent changes (`git log`, `git diff`) and compare against a working example in the codebase.
- Write down a few ranked hypotheses, each with a prediction that would disprove it. Share them if the user may know something that re-ranks them.
- Test one variable at a time, with a debugger or targeted logs at component boundaries. Tag temporary logs (e.g. `[DEBUG-a4f2]`) so cleanup is one search.
- After three failed fixes, stop and question the design or your assumptions instead of trying a fourth.

## 3. Performance

Measure before optimising: a baseline under fixed conditions (`cProfile`, `py-spy`, a timing harness, the profiler for the stack). Change one thing, measure again, and keep it only if it beats run-to-run noise. Record what didn't help, so it isn't tried again.

## 4. Fix and verify

- Fix the root cause, not the symptom, with the smallest change that does it.
- Add a regression test where a seam reaches the real bug pattern; watch it fail without the fix and pass with it. If no good seam exists, say so.
- Re-run the original loop against the original scenario, not only the minimised one.
- Remove temporary logs and throwaway scripts. Put the confirmed cause in the commit or PR message.

Adapted from mattpocock/skills `diagnosing-bugs` and obra/superpowers `systematic-debugging` (both MIT). See `ATTRIBUTION.md`.
