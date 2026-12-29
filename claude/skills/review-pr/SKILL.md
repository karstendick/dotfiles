---
name: review-pr
description: Review a teammate's pull request for me — read its ticket and spec, run the built-in /code-review on it, check it against the repo's own rules and the ticket's scope, verify every finding against the code, and hand me a ranked list of what to flag with a draft comment for each. Read-only; posts nothing unless I ask. Use when I share a PR number or link and ask what to flag, whether it looks OK, or for a review of someone else's PR.
---

# Review PR Skill

I review my teammates' PRs, and this skill does the reading for me. Its output is what I
should flag, ranked, each with a comment I can post as is. It also says what was checked and
found fine, so I know what I can skim.

`$ARGUMENTS` is a PR number or URL. An effort level may come before it (`high 871`), and
`high` is the default. For my own branch, use `review-cycle`, not this skill.

**Read-only.** Never commit to, push to, approve, request changes on, or resolve a thread on
the PR. Post nothing on GitHub or Linear until I ask (step 7). Don't fix anything.
A finding goes to the author as a comment. Refer to the author by their GitHub login exactly
as it appears, and as "they" in prose.

1. **Read the PR.** Run these in parallel:
   - `gh pr view <n> --json number,title,body,author,isDraft,state,baseRefName,headRefName,headRefOid,files,commits,statusCheckRollup,reviews,autoMergeRequest`
   - `gh pr diff <n>`
   - The review threads that already exist, from people and bots, inline and top-level:
     `gh api repos/{owner}/{repo}/pulls/<n>/comments` and `gh pr view <n> --comments`.
     Something someone has already raised doesn't get raised again. If my earlier comment was
     answered or fixed, say so.

   **Then review in a worktree of your own, at the PR's head.** Several reviews often run at
   once from one checkout, and that checkout is on `main`, so reading files there would read
   `main`'s version without any warning.
   - Create it with `EnterWorktree`, `name: "review-pr-<n>"`, so it belongs to this session.
     I delete review sessions in agent view when a PR is done, and that removes the session's
     own worktree with it. A worktree made with `git worktree add` and entered by `path`
     isn't the session's own, so it may be left behind. Name it for the PR number, not the ticket: a worktree or branch
     carrying the ticket's ID reads to `/start-ticket` as another session's work on that
     ticket.
   - Inside it, `gh pr checkout <n> --branch review-pr-<n>`. Being on a branch that tracks
     the PR is what gives the session the PR's link in the footer and in agent view; a
     detached checkout gets none. Keep `--branch`: without it, gh names the branch after the
     author's, which carries the ticket's ID.
   - Then check that `git rev-parse HEAD` equals the `headRefOid` from the first command. If
     it doesn't, the author pushed in between. Stop and tell me, rather than review a head
     the rest of step 1 didn't read.
   - If `EnterWorktree` fails because `review-pr-<n>` already exists, another session is
     reviewing this PR. Stop and tell me which, from `ListAgents` if it shows one, so I can
     carry on there.

   From here on, read, search and grep in the worktree. Read every changed file there, not
   only the diff hunks, because a bug usually needs the code around the change to see it.

2. **Read the ticket and the spec.** Take the ticket ID from the title (`[AGI-123]`), then
   from the branch name or body. Read the whole ticket in Linear, including its project and
   any images or attachments. If the branch adds a spec (the repo's `CLAUDE.md` says where
   specs live), read it as well. The ticket and spec say what the PR is meant to do, and
   steps 4 and 5 check it against them. With no ticket, say so and judge the PR against its
   own description.

3. **Run the bug pass.** Invoke the `code-review` skill with `<level> <n>`. Always pass the
   level, because otherwise it reuses the last level typed. Never pass `--comment` or `--fix`.
   It runs in a fork with none of this conversation, which keeps its view independent. Carry
   on with steps 4 and 5 while it runs.

4. **Check the PR against its ticket.** Flag:
   - an acceptance criterion or requirement the PR doesn't meet, or meets only partly
     without saying so;
   - work the ticket didn't ask for, especially anything the ticket or spec defers or marks
     out of scope;
   - a decision the spec made that the code quietly reverses;
   - a PR description that doesn't match the diff, such as a claimed test that isn't there
     or a changed area it doesn't mention.

   If the description has a `## Self-review` section (from `review-cycle`), read each held
   and rejected finding and its reason. A reason that doesn't stand up is a finding. Don't
   re-raise a finding whose reason does.

5. **Check the PR against the repo's rules.** Read the root `CLAUDE.md`, the `CLAUDE.md` of
   every package the diff touches, and any policy or doc they point to for the kind of change
   this is. Check the PR against each rule that applies to it. Linters and CI already enforce
   some rules; skip those unless CI is red. Spend the time on rules only a reader can check.
   In the monorepo those include:
   - **Zero-downtime deploys:** expand/contract for schema, environment variables and APIs.
     The old image must keep working against whatever this release changes.
   - **Migrations touching roles, grants, owners or `rds_iam`:** their own migration, a
     `down.sql` beside it, and evidence in the PR of a trial on dev's RDS.
   - **Screens:** a PR that changes one needs screenshots in its description.
   - **Soft deletes only** (`deletedAt`). Scheduled work runs through DBOS, not timers.
   - **SOC 2 policies** (`docs/compliance/soc-2-policies/`): for access control, logging,
     secrets, vendors, or anything else a policy governs.
   - **Tests:** logic that decides an outcome has a test that would fail without the change.

   Also look at CI. A red required check is worth flagging. A PR that is still a draft gets
   a note saying so.

6. **Verify each finding, then rank it.** Go through `code-review`'s findings and the ones
   from steps 4 and 5. Read the code each points at, at the PR's head, and keep only the ones
   that survive. A finding is a claim to check, not a conclusion. Drop:
   - anything the code already handles;
   - anything already raised on the PR (step 1);
   - a nit I wouldn't bother the author with;
   - a bug that predates the PR. List these separately with a suggested ticket, since they
     aren't the author's to fix here.

   Rank what's left:
   - **Block:** wrong behaviour, data loss, a security or compliance gap, a deploy that isn't
     zero-downtime, or a requirement the ticket needs and the PR misses. Each of these needs
     an answer before merge.
   - **Raise:** worth a comment but not worth holding the merge for: a missing test, scope
     creep, a clearer way to write something, a description that's out of date.

7. **Report**, in this order:
   - **Verdict**, in one line: whether it's ready to merge, ready after the Block items, or
     needs another round.
   - **Block** and **Raise**: for each, `path:line` (at the PR's head, on a line the diff
     touches, so it can go inline), what's wrong and how it shows up, then the draft
     comment. Write the comment as I would to a colleague: direct, specific, and with the
     reason. Ask a question where the author may know something I don't. Don't mention
     Claude or AI.
   - **Pre-existing**: bugs that predate the PR, each with a suggested ticket title.
   - **Checked and fine**: what was looked at and passed, in a few bullets (for example
     "migration is additive; old image still reads every column"), so I know what I can
     skip.
   - Dropped findings aren't listed. Mention how many there were only if it's a lot.

   Keep the worktree, at the head just reviewed. Later rounds use it, and it goes when I
   delete the session.

   **Posting, only when I ask** ("comment on the PR", "post it", "leave those comments"):
   post the comments I've kept, as I've edited them, as one review with `event: "COMMENT"`
   through `gh api repos/{owner}/{repo}/pulls/<n>/reviews`, one inline comment per finding,
   anchored at the head commit. Put Block items inline, never only in the top-level body,
   because only an inline thread blocks the merge. Never approve or request changes unless I
   say so, and never resolve a thread. Then give me the review's URL.

## Later rounds

Review is usually a few rounds. When the author pushes or replies, I tell this session in
plain words ("he pushed, take another look") or run `/review-pr <n>` again here. Either way,
run a later round, not a fresh review:

1. **Note the head last reviewed.** That's the worktree's `HEAD`. Read the PR again (step 1's
   commands), then `gh pr checkout <n> --branch review-pr-<n> --force` and check `HEAD`
   against the new `headRefOid` as in step 1. `--force` resets the branch even when the
   author rebased; this session never commits on it, so nothing is lost. If the head hasn't
   moved, say so, and review only the replies.
2. **Read the PR's threads, not this session's memory, for what was raised.** I edit draft
   comments, drop some and write my own, so the PR is the record. Get each thread with
   whether it's resolved (GraphQL `pullRequest.reviewThreads`), and for every one I or the
   author started, say which it is:
   - **Addressed:** a new commit fixes it. Check the fix in the code; a fix that's partial or
     moves the problem stays open.
   - **Answered:** the author replied instead of changing the code. Judge the reply on its
     merits. If it holds up, say so; if it doesn't, draft my reply.
   - **Open:** nothing has changed. Draft a short nudge only if it's a Block item.
3. **Review what changed since the last head:** `git diff <old>..<new>`. If the old head isn't
   an ancestor of the new one (a rebase or force-push), use `git range-diff` against the base
   to find the real changes, and say that's what happened. Run step 3's bug pass on the PR
   again, and steps 4 to 6 on the changes. Look in particular for something a fix broke
   elsewhere. Don't re-raise a finding an earlier round dropped unless the change revives it.
4. **Report** as in step 7, with the thread follow-ups first. Word each one as a reply on its
   thread, since that's where it goes. Then come the new Block and Raise items, and a verdict
   for the PR as it now stands. Posting works as in step 7: replies go on their threads, new
   findings in one `COMMENT` review.
