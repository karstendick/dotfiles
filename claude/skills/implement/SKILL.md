---
name: implement
description: Implement an approved spec, or the confirmed shared understanding from /grill-me when no spec was written, end to end — commit, review it with fresh eyes, push, open a draft PR with a description, and fix CI until every check is green — then leave the PR a draft for the user to mark ready. Use when the user approves a spec or a grilling summary and asks to implement it.
disable-model-invocation: true
model: sonnet
---

# Implement Skill

Implement an approved plan, open its PR as a draft, and get it ready for review: up to date
with `main`, with CI green. The plan is a spec from `/spec` or, when the user skipped `/spec`, the shared
understanding the conversation reached. Both are valid starting points; a written spec is
not a precondition. The user reviews the finished PR on GitHub; this skill is not done until every
required check passes on a head that is up to date with `main`.

**A green draft is where this skill stops; the rest is the user's.** The PR stays a draft.
Never mark it ready for review, merge, approve or enable auto-merge on it: the user marks it
ready when they've looked at it. `git-guard.sh` blocks all four. Bringing the branch up to date
means merging `main` into this branch (`ci-green` step 3), which leaves the PR open for review.

**The repo decides its own commands and folders.** Where to put specs, how to install
dependencies, and which checks to run before pushing all come from the repo's `CLAUDE.md`
files: the root one, plus the `CLAUDE.md` of each package you change. Read them before
step 1. Where they say nothing, follow what the repo already does (an existing spec folder,
the lockfile's package manager). If neither settles it, ask rather than guess.

1. **Check the starting point, and stop if any check fails.**
   - **Find the plan**, in this order: a spec named in the arguments; a spec in the repo's
     spec folder that this session wrote; otherwise the shared understanding in this conversation, normally
     the closing `/grill-me` summary plus anything the user changed after it. Being run is
     the user's approval of whichever one it is, so don't ask for it again, and don't ask
     for a spec: skipping `/spec` was the user's choice. Stop only if the conversation
     holds no plan at all, or leaves open a decision the work depends on; then ask about
     that one decision.
   - **With no spec, record the shared understanding before editing code,** once the
     session is in its own worktree (next check). Write it to
     the repo's spec folder, named as the `spec` skill names specs (`<ticket-id>-<short-slug>.md`,
     lowercased, or `<short-slug>.md` with no ticket). Note at the top that it is the
     confirmed `/grill-me` summary, implemented without a separate spec. Then give each
     decision with its reason, what is out of scope, and any question left open. Copy what
     was agreed; don't expand it into a full spec or add anything that wasn't discussed.
     This file is "the spec" for the rest of this skill, for `ci-green` and for `tend-pr`,
     which can't see this conversation.
   - The session is in a worktree of its own on a branch that isn't `main`. That's normally
     the one `/spec` committed the spec on, with a draft PR already open for it. If it's
     still in the primary checkout, move into a new worktree before editing anything. The
     `git-guard.sh` hook refuses commits on `main`; don't work around it.
   - `git status` is clean, or holds only the spec if `/spec` didn't commit it. If other
     uncommitted changes are there, ask before touching them.
   - If the spec's PR has inline review comments
     (`gh api repos/{owner}/{repo}/pulls/<number>/comments`) that the spec doesn't reflect
     yet, stop and ask rather than implementing an outdated spec.
   - Dependencies are installed. A fresh worktree has none, so install them the way the
     repo's `CLAUDE.md` says before building or testing anything.
2. **Implement the spec and nothing else.** Leave deferred items, out-of-scope items and
   Open Questions alone.
   Fill small mechanical gaps yourself and list them in the report. If the code contradicts a
   decision in the spec, or the work needs a decision the spec doesn't make, stop and ask
   rather than choosing.
3. **Commit as the work progresses.** Make logical commits that each build, staging the paths
   you changed (`git add <paths>`, never `-A`). Commit the spec with the first commit if it
   isn't committed yet. Let the pre-commit hook run; if it fails, fix what it reports.
   Commits get squash-merged, so they exist to make review easier, not for history.
4. **Verify locally before pushing.** For code changes, run the checks the repo's `CLAUDE.md`
   names for before a push: its lint and the affected packages' tests. If it names no such
   checks, ask which to run. Doc-only changes need neither.
   Then go through the spec's Test Plan item by item and name the test that covers each.
   That includes work you delegated to subagents: check their tests against the plan, not
   their reports. A missing rule doesn't show in coverage, so this is the check that
   catches it; `ci-green` reads the coverage report once CI has run.
   **Run end-to-end tests locally only if the repo's `CLAUDE.md` says a local run tests this
   worktree's own code.** A run that reuses a server already listening on a fixed port can
   test another session's code, or the user's own dev server, and still pass. Either way,
   CI's end-to-end job is the check that counts; step 7 waits for it.
5. **Review with fresh eyes before the first push.** Run the `review-cycle` skill, passing
   the spec's absolute path and the round number. It has the built-in `/code-review`, which
   hasn't seen this conversation, review the branch against `main`; then you judge each
   finding, fix the correct ones within the spec, and record the rest with a reason. Run
   another round if this one fixed anything, up to three rounds in all; stop sooner when a
   round fixes nothing. Keep every round's report: step 6 puts the findings in the PR
   description. A held finding doesn't stop the work; it goes in the description for the
   user to decide.
6. **Open the PR as a draft.** Push with `git push -u origin HEAD`, then run `/pr-description
   --draft`. If `/spec` already opened a draft PR for this branch, that updates it: its
   description said the PR held only the spec, and now it describes the implementation.
   Its title loses the `[Spec, not ready for review]` prefix and its body loses the
   "Not ready for review" line, since `/pr-description` writes both afresh; check that
   they're gone.
   If the change can't deploy with zero downtime, the description must say so and
   give the plan, per the repo's CLAUDE.md.
   The description gets a Self-review section from step 5's reports: how many rounds ran,
   how many findings were fixed, and each held and rejected finding with its reason.
7. **Get the PR ready for review with the `ci-green` skill.** Invoke it with the PR number
   and the spec's absolute path, and wait for its report. It runs as a Sonnet subagent: it
   watches CI and fixes failures, brings the branch up to date with `main`, and finishes
   only when every required check passes on an up-to-date head. It leaves the PR a draft:
   only the user marks a PR ready for review. Running it as one subagent call keeps that
   whole stretch on Sonnet and in this turn, instead of new turns on the session's model
   each time CI finishes. If it stops on something that needs a decision, take that to
   the user rather than working around it.
8. **Report.** If the scope moved during the work, re-run `/pr-description` so the
   description matches the diff. Then report:
   - the PR URL, that it's still a draft for the user to review and mark ready, and its
     final state from `ci-green` (up to date with `main`, required checks passing),
   - anything that differs from the spec, and the gaps you filled,
   - the self-review: rounds run, findings fixed, and each held finding, since those wait
     on the user,
   - any CI fix or flake `ci-green` reported, the tests it added from the coverage report and
     what it judged not worth testing, and anything it stopped on.
