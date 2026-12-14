#!/usr/bin/env bash
# PreToolUse hook for Bash: Claude commits and pushes feature branches on its own, so refuse
# what must never happen without me: marking a PR ready for review, merging, approving or
# auto-merging it, committing or pushing on main, any force push, and skipping hooks. Exit 2
# blocks the tool call and shows stderr to Claude.
set -euo pipefail

input=$(cat)
cwd=$(jq -r '.cwd // ""' <<<"$input")
raw=$(jq -r '.tool_input.command // ""' <<<"$input")
# Drop quoted strings, so a commit message that mentions --no-verify or main can't trigger a
# block. -0 lets a quoted heredoc message span lines.
cmd=$(perl -0pe "s/'[^']*'//g; s/\"[^\"]*\"//g" <<<"$raw")

block() {
  echo "Blocked by git-guard: $1" >&2
  exit 2
}

# Only the user marks PRs ready, merges or approves them; that's how he keeps review of the
# codebase. `gh pr ready --undo` turns a PR back into a draft, so it stays allowed.
only_user="Only the user marks PRs ready for review, merges, approves or auto-merges them. Leave the PR a draft and tell him it's ready for his review instead."
grep -qE '(^|[;&|(]|\s)gh\s+pr\s+merge\b' <<<"$cmd" && block "gh pr merge. $only_user"
if grep -qE '(^|[;&|(]|\s)gh\s+pr\s+ready\b' <<<"$cmd" &&
  ! grep -qE '(^|[;&|(]|\s)gh\s+pr\s+ready\b[^;&|]*\s--undo\b' <<<"$cmd"; then
  block "gh pr ready. $only_user"
fi
grep -qE '(^|[;&|(]|\s)gh\s+pr\s+review\b[^;&|]*\s(--approve|-a)\b' <<<"$cmd" &&
  block "gh pr review --approve. $only_user"
# The same through the API, where the mutation or endpoint sits inside quotes.
if grep -qE '(^|[;&|(]|\s)gh\s+api\b' <<<"$raw"; then
  grep -qE 'markPullRequestReadyForReview|enablePullRequestAutoMerge|mergePullRequest|enqueuePullRequest|pulls/[0-9]+/merge\b|APPROVE' <<<"$raw" &&
    block "a PR ready-for-review, merge, auto-merge, merge-queue or approval through gh api. $only_user"
fi

# Only commands that run git commit or git push, including `git -C <dir> …` and `git -c k=v …`.
git_op='(^|[;&|(]|\s)git(\s+-[Cc]\s+\S+)*\s+(commit|push)\b'
grep -qE "$git_op" <<<"$cmd" || exit 0

grep -qE '(^|\s)--no-verify\b' <<<"$cmd" && block "--no-verify skips the pre-commit hook. Fix what the hook reports instead."
grep -qE 'git(\s+-[Cc]\s+\S+)*\s+commit\b[^;&|]*\s-[a-zA-Z]*n' <<<"$cmd" &&
  block "git commit -n skips the pre-commit hook. Fix what the hook reports instead."

# The repo the command runs in: the -C directory if given, else the session's cwd.
dir=$(grep -oE 'git\s+-C\s+\S+' <<<"$cmd" | head -1 | awk '{print $3}' || true)
dir=${dir:-$cwd}
dir=${dir/#\~/$HOME}

# Protected branches: main, master, and whatever origin's default branch is. Not every repo
# calls it main (dotfiles uses master), and a guard that names only main leaves those open.
default=$(git -C "${dir:-.}" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || true)
default=${default#origin/}
protected="main|master${default:+|$default}"

if grep -qE 'git(\s+-[Cc]\s+\S+)*\s+push\b' <<<"$cmd"; then
  grep -qE '\s(--force|--force-with-lease|--force-if-includes|-[a-zA-Z]*f)\b|\s\+[^[:space:]]+' <<<"$cmd" &&
    block "force pushes are never allowed. Push a new commit instead."
  grep -qE "\\spush\\b[^;&|]*\\s(\\S+:)?(refs/heads/)?($protected)(\\s|\$)" <<<"$cmd" &&
    block "pushing to a protected branch ($protected). Push the feature branch and open a PR."
fi

branch=$(git -C "${dir:-.}" branch --show-current 2>/dev/null || true)
[[ -n $branch ]] && grep -qxE "$protected" <<<"$branch" &&
  block "the checkout at ${dir:-.} is on $branch. Work on a feature branch in its worktree."

exit 0
