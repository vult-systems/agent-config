---
name: prompt
description: Turn a rough request into a clear, repository-aware prompt for review, as an engineering collaborator would brief it. Researches read-only in proportion to the request and returns the prompt; never starts the work.
argument-hint: "<rough description of what you want>"
disable-model-invocation: true
---

# /prompt

Rough request: $ARGUMENTS

Write the prompt this request should have been. Read like a colleague who knows the codebase: keep the user's intent, and point out what they would want to know before the work starts. Don't start the work: no edits, commits, issues, installs or other side effects. Reading files and running read-only commands is fine.

1. **Intent.** Work out what the user wants and why. Keep what they asked for (requirements) apart from ideas they offered as possibilities (suggestions), in their words. Something they named without hedging, such as a mechanism or a library, stays a requirement; raise alternatives under Considerations. Note the kind of work: investigation, implementation, debugging, design, review or infrastructure.
2. **Context, in proportion.** A small request needs a glance at the code it touches. A substantial one needs the branch and `git status`, the project's `CLAUDE.md` or `AGENTS.md`, related issues and PRs (`gh issue list --search`), and existing implementations of the same thing. Cite only paths you opened.
3. **Think it through.** Look for what would change the outcome: an existing component to extend, a native or established alternative, a conflict with a recorded decision or freeze, a risk to data, users or other workstations, a cheaper path to the same goal, an assumption the request rests on, and whether independent delegation would improve research, context efficiency, implementation or verification, particularly when work can be partitioned without coordination overhead. Include the ones that matter, briefly. Don't widen the scope: present opportunities as options for the user to accept.
4. **Write the prompt** at the depth the request needs. A clear, small request comes back as a few lines: the request, where it lives, and only a consideration that would change whether or how to do it. Say it was already clear. A substantial one gets these sections, omitting any that would be empty:
   - Goal
   - Context: what exists to build on (`file:line`, issues, components)
   - Requirements, and Suggestions marked optional
   - Scope, with what's out where scope could creep
   - Acceptance criteria: observable outcomes of this change (the standing test, review and verification rules already apply)
   - Considerations: risks, alternatives and opportunities from step 3
   - Open questions: only ones that block the work

   The global and project `CLAUDE.md` already apply when the prompt runs, so leave out their standing rules (testing, review, branching, verification, asking before dependencies). Don't choose a technical solution the user left open; say what to evaluate. Don't add process the task doesn't need.
5. **Return** the prompt in a fenced block, then a line or two on assumptions and anything you couldn't find. Ask whether to run it, edit it, or answer the open questions. Run it only when the user says so.
