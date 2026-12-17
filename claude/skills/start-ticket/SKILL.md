---
name: start-ticket
description: Start work on a Linear ticket — read it, check for open blockers and for another session already on it, move it to In Progress and assign it to me right away, then hand over to grill-me. Use when asked to start, pick up, or kick off work on a ticket.
---

# Start Ticket Skill

This skill does the Linear bookkeeping, then hands the ticket to `grill-me`. It doesn't change
anything in git: Claude moves the session into its own worktree at its first edit, so there is
no worktree or branch to create here. It only reads git, in step 3.

1. Read the ticket fully with `get_issue`, passing `includeRelations: true`. Read the real
   project field, and extract and view any images or attachments — the text description
   alone is often incomplete.
2. **Check `blockedBy` first.** Report any blocker that is not already Done, and stop for a
   decision rather than starting work on a blocked ticket. Blockers listed on the ticket may
   themselves be Cancelled or Done — say which, since a stale relation reads like a blocker
   and isn't one.
3. **Check that no other session already has the ticket, before changing anything.** Two
   sessions on one ticket build the same thing twice, and a message meant for one can reach
   the other (AGI-1012 had two). Look for each of these, matching the ticket ID
   case-insensitively (`AGI-123`, `agi-123`):
   - **Linear:** a status that is already started (In Progress, In Review), or a GitHub PR
     among the ticket's attachments.
   - **GitHub:** a PR naming the ticket, open or merged: `gh pr list --state all --search
     "<ID>"`.
   - **Git:** a worktree or branch named for the ticket: `git worktree list` and
     `git branch -a`. Other Claude sessions' worktrees are under `.claude/worktrees/`.
   - **Live sessions:** `ListAgents`, for another session whose name contains the ticket ID.
     Sessions are named `"<ID> <title>"` when they're launched for a ticket, so this session's
     own row may match too; it doesn't count.

   If any of them turns up, **stop before step 5.** Don't change the status or the assignee.
   Report what you found: the session's name, the PR's number and state, the worktree's path
   and branch. Then ask whether to stop here, or carry on alongside it (I may have restarted
   the ticket on purpose, or the other work may be finished). A Done ticket with a merged PR
   is the usual reason to carry on, as a follow-up, so say whether that's what it looks like.
4. **Don't analyze the codebase here.** Reading the code the ticket touches is `grill-me`'s
   first step. Linear reads (step 1), the blocker check (step 2) and the ownership check
   (step 3) are the only investigation this skill does.
5. **Right away,** move the ticket to **In Progress** and assign it to the user (Joshua
   Karstendick). The status records when work started, so don't defer it to later in the
   session. Use a single `save_issue` call, passing `assignee: "me"`. Leave out whichever half is already
   true, and skip the call entirely if both are, saying so instead of writing a no-op
   update. If the ticket is assigned to someone else, do not reassign it: still set the
   status, and name the current assignee in your report so the user can decide.

   **Check the response, not just that the call succeeded.** `save_issue` can accept a state
   *name* and silently leave the status unchanged. If the returned `status` is not
   In Progress, look up the team's statuses with `list_issue_statuses` and retry with the
   In Progress status's `id`.
6. Report the Linear status, the assignee, and any blocker in two or three lines, then run
   the `grill-me` skill on this ticket. Don't write a scope summary or a plan first; that's
   what grilling produces.
