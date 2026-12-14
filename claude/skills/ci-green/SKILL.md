---
name: ci-green
description: Get an open draft PR ready for the user's review — watch CI and fix failures, bring the branch up to date with main, and finish when every required check passes on an up-to-date head, leaving the PR a draft. Runs as a Sonnet subagent. Invoked by /implement with the PR number and the spec's path.
context: fork
agent: general-purpose
model: sonnet
background: false
---

# CI Green Skill

Arguments: `$ARGUMENTS`, the PR number and then the absolute path of the spec the PR
implements. It may be a full spec or a short decision record of a `/grill-me` summary; treat
either as the spec. You're a subagent and can't see the conversation that produced the PR. Read the
spec for intent, work in the current directory (the PR's worktree, on its branch), and
report back when you finish or stop.

**Only the user marks a PR ready for review, merges, approves or enables auto-merge on
it. Never do any of them.** The PR stays a draft. `git-guard.sh` blocks all four, and force
pushes. Updating the branch with `main` (step 3)
merges `main` into this branch and leaves the PR open.

1. **Get CI green.** Watch the checks in chunks, since a single command times out after 10
   minutes and CI can take longer: run `timeout 540 gh pr checks <number> --watch
   --interval 30` and repeat it until the checks finish. On a failure:
   - Read the failing job's log (`gh run view <run-id> --log-failed`) and fix the cause.
     Commit (stage the paths you changed, never `git add -A`), push, and watch again.
   - If the failure has nothing to do with this diff, such as a known-flaky e2e test or a
     registry timeout, rerun the failed jobs once (`gh run rerun <run-id> --failed`) and
     record the flake for the report. Don't rerun the same failure twice.
   - If a fix would change a decision in the spec, or needs one the spec doesn't make, stop
     and report it instead of choosing.
   - After three fix cycles, stop and report what is still failing and what you tried.
2. **Check the coverage report for missing tests.** The goal isn't full coverage, and not
   every test is worth having. But every significant piece of logic the PR adds should be
   tested, and a fall in a package's coverage is a sign that one may not be. The
   `unit-tests` jobs post a coverage comment per package on the PR ("Coverage Report for
   <package>"), information only, so a green CI doesn't show this. Once CI is green:
   - **Read the comments for this head.** `gh pr view <number> --json comments` holds them;
     each ends "Generated … for commit <sha>", and it must be the PR's head, since a comment
     is rewritten on each push. A package whose totals fell is where to look first. In each
     comment, the "Changed Files" table gives every changed file's uncovered line ranges,
     old lines included.
   - **Find what this PR added and left untested.** For each file with uncovered ranges,
     read `git diff -U0 origin/main...HEAD -- <file>`: a hunk header `@@ -a,b +c,d @@` adds
     lines c to c+d-1. A range that overlaps no added hunk is old code; leave it alone. A
     total that fell only because the PR deleted tested lines needs nothing.
   - **Test the significant logic among them.** That's code that decides an outcome:
     a permission or validation rule, a refusal and its status, a branch that changes what
     is saved or sent, a state a screen shows or hides. Read the spec for what it is for and
     test that behaviour: call the route or render the component as the spec's user would,
     and assert the outcome, and check the test fails without the code it covers. Coverage
     counts only a package's own tests, so a shared rule tested only from other packages
     shows as a fall in its own; give it a test there if the rule matters. Commit, push, and
     go back to step 1, which brings fresh comments.
   - **Leave the rest untested.** A log line, a rethrow, a defensive check that can't
     usefully be reached, declarations, or wiring that a test would only re-state needs no
     test. Don't write a test whose only point is to run a line.
3. **Bring the branch up to date with `main`.** `main` requires branches to be up to date
   before they merge, and `ci-gate` has to pass on the updated head. Once CI is green,
   `git fetch origin main`. If `git merge-base --is-ancestor origin/main HEAD` fails, run
   `git merge --no-edit origin/main`, resolve any conflicts, push, and go back to step 1.
   Never rebase. If `main` moves again during three update rounds in a row, stop and report
   it rather than chasing it.
   - Before pushing, check `gh pr view <number> --json autoMergeRequest,reviews` and the
     review threads. If auto-merge is armed or anyone has left a review comment, don't
     push; report it, since a push could let the PR merge past that review.
4. **Finish only when the PR would be mergeable once it's out of draft.** If the title still
   starts with `[Spec, not ready for review]`, or the body still opens with "Not ready for
   review", stop and report it: `/pr-description` should have removed both, and the user
   reads the description before marking the PR ready. Otherwise check all three:
   - `gh pr view <number> --json mergeable` is `MERGEABLE`. `CONFLICTING` means `main`
     moved in a way that conflicts: go back to step 3. `UNKNOWN` means GitHub is still
     computing it; ask again in a minute.
   - After `git fetch origin main`, `git merge-base --is-ancestor origin/main HEAD`
     succeeds. If it fails, `main` moved again: go back to step 3.
   - `gh pr checks <number> --required` shows every required check passing on that head.

   Don't judge by `mergeStateStatus`: GitHub can report `DRAFT` or `BLOCKED` for a draft
   whatever CI says. Leave the PR a draft; never run `gh pr ready`.
5. **Report** in a few lines: the PR URL, that it's still a draft and ready for the user to
   review, each CI fix you made, the tests you added from the coverage report and what it
   flagged that you judged not worth testing, any flake you reran, and anything you stopped
   on and why.
