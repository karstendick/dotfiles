---
name: review-cycle
description: One round of fresh-eyes review on this branch — run the built-in /code-review on the branch's changes against main, judge each finding, fix the correct ones within scope, and record the rest with a reason. /implement runs it up to three times before its first push; run it on its own for one more round.
---

# Review Cycle Skill

One round of review by a reviewer that hasn't seen how the code was written, acted on by
the session that wrote it. Arguments, all optional: `$ARGUMENTS` may give the spec's
absolute path and the round number (`round 2`). With no spec named, use the one this
session is implementing, if any.

The reviewer is the built-in `/code-review`. It runs in a forked subagent with none of this
conversation's history, verifies its own findings, and reads the repo's `CLAUDE.md` rules,
which is what makes its view independent. Judging the findings stays here, because only
this session knows the spec and the decisions behind the code.

1. **Commit first.** The review covers committed work only, so commit anything this
   session has changed (stage the paths, never `git add -A`). If uncommitted changes are
   there that this session didn't make, ask before touching them.
2. **Run the review.** `git fetch origin main`, then invoke the `code-review` skill with
   `high origin/main...HEAD`. Always pass the level, since it otherwise reuses the last one
   typed, and never pass `--fix` or `--comment`: findings are judged before anything
   changes, and nothing goes on the PR. Wait for its findings.
3. **Judge each finding, and put it in exactly one pile.** Read the code it points at before
   deciding; a finding is a claim to check, not an instruction. Where it alleges a bug in
   logic that decides an outcome, try to show it with a failing test.
   - **Fix:** it's correct, and fixing it is within the spec.
   - **Hold:** it's correct, or may be, but acting on it goes beyond the spec: it changes a
     decision the spec made, needs one the spec doesn't make, touches deferred or
     out-of-scope work, or is a bug this branch didn't introduce (`Pre-existing`). Don't act
     on it. For a pre-existing bug, suggest a ticket.
   - **Reject:** it's wrong, or not worth the change (most nits). Give the reason in one
     line: what the reviewer missed, or why the change isn't worth making.

   A finding that repeats one an earlier round rejected or held keeps that disposition,
   unless it brings something new; then judge it again. Don't let the wish to finish
   decide a finding. Every hold and rejection goes in the PR description, where the human
   reviewer will read the reason.
4. **Fix the Fix pile.** Add a test where the fix is to logic that decides an outcome, and
   check it fails without the fix. Run the checks the repo's `CLAUDE.md` names for before a
   push (its lint and the affected packages' tests). Commit, with a message naming the
   round.
5. **If the branch already has an open PR** (this round was run on its own, not from
   `/implement`), push the fixes, then re-run `/pr-description` so its Self-review section
   includes this round. Before pushing, check `gh pr view --json autoMergeRequest,reviews`
   and the review threads: if auto-merge is armed or a review comment is unaddressed, don't
   push; report it, since a push could let the PR merge past that review. With no PR yet,
   don't push; `/implement` does.
6. **Report** the round:
   - **Fixed:** each finding, with `file:line`, and the test that now covers it if any.
   - **Held:** each finding, `file:line`, and why it's outside the spec.
   - **Rejected:** each finding, `file:line`, and the one-line reason.
   - Whether this round fixed anything. That's what tells `/implement` whether to run
     another.
