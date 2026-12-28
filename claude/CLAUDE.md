# Personal Claude Code Rules

## Workflow Rules

- Always run tests before declaring a task complete. Never say 'tests pass' without actually running them.
- **Never run compute-heavy work on my laptop.** Load or stress tests, benchmarks, timing sweeps, several test suites at once, or one suite run many times in a row go to GitHub Actions (push a branch) or AWS. Other sessions and I share this machine. One ordinary test run before a push is fine. If something truly has to run locally, ask first and say how many cores it will use and for how long.

## PR Creation

- When asked to create a PR, just do it. Do not ask for confirmation or whether you should create it — proceed directly.

## Investigation & Debugging

- When investigating issues, always read the actual code/config/logs first. Do not speculate or make assumptions about what the codebase does. Do not claim you cannot access tools (AWS CLI, local test runners, etc.) without trying first.
- Check the actual code, AWS CLI, CDK config, and any other available tools before asking. Only ask if you hit a genuine blocker or need a design decision.

## Testing

- When modifying code, always grep for related test files and update them. Do not wait for the user to ask about tests.

## Scope & Decision Tracking

- When a user defers a decision or marks something as out-of-scope, do not implement it. Respect deferred items strictly.

## Parallel sessions

I run several Claude sessions at once, often one per ticket, and a message can reach the wrong one.

- **When you find another session's work on the ticket you're on, stop and ask** before
  building on it or alongside it. That means a PR you didn't open, a worktree or branch under
  `.claude/worktrees/` that isn't yours, or a live session named for the same ticket. Name what
  you found, and ask whether to stop, hand over to that session, or carry on.
- **A message that refers to work this session didn't do was probably meant for another
  session.** "The first PR is merging", in a session that opened no PR, is the example: ask
  which session it's for, rather than adopting the other session's work as your own.

## Changing my dotfiles from another repo's session

`~/git/dotfiles` holds my Claude Code config: `~/.claude/{CLAUDE.md,settings.json,skills,commands}`
are symlinks into `~/git/dotfiles/claude/`. Change it from any session, including one launched in
the monorepo, like this:

- **Work in a dotfiles worktree, never the main checkout.** The main checkout is my live config,
  on `master`, and often holds uncommitted changes of mine. Create the worktree with
  `git -C ~/git/dotfiles worktree add -b <branch> ~/git/dotfiles/.claude/worktrees/<name> origin/master`,
  and edit files at that path.
- **Run every dotfiles git command as `git -C <that worktree path> …`.** `cd` doesn't help: the
  git guard and Claude Code's own checks read the session's directory, not a `cd`.
- **Do this before isolating the session in another repo's worktree.** Once a session is in, say,
  a monorepo worktree, Claude Code refuses git anywhere else, and `EnterWorktree` can't enter a
  worktree of an unrelated repo. If the work needs both, finish one repo's commits before the
  other's, and exit the first worktree in between.
- **Keep it to one branch and one PR** for related dotfiles changes, unless I ask for more.
- Changes go live only when I merge to `master`, because the symlinks point at the main
  checkout.

## Linear Integration

- For Linear tickets, always read the actual project field and full ticket details (including images/attachments) rather than inferring from titles.
