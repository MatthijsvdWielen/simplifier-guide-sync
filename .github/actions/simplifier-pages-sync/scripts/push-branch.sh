#!/usr/bin/env bash
# Stores the guides of a downloaded Simplifier project on a separate, permanent branch.
#
# Usage: push-branch.sh <simplifier-clone-dir> <repo-dir> <branch> <commit-message>
#
# The branch holds only the guide folders (everything under guides/<guide>/); this
# action never merges it. It refuses to write to the checked-out branch, the default
# branch, or an existing branch that holds other files. Each run makes the branch match
# Simplifier (added, changed and deleted files) as one new commit on top of the earlier
# ones, and pushes it without force. EXCLUDE (see copy-pages.sh) is passed through.
# If the branch doesn't exist on the remote yet, it is created holding only the guides.
#
# <repo-dir> is the repository checkout (any branch). Its working tree isn't changed:
# the work happens in a temporary git worktree.
#
# Prints three lines to stdout, as key=value for $GITHUB_OUTPUT:
#   operation=created|updated|none
#   deleted=<number of files deleted on the branch>
#   commit=<sha of the new commit, empty when nothing changed>
# Messages go to stderr.

set -euo pipefail

usage="usage: push-branch.sh <simplifier-clone-dir> <repo-dir> <branch> <commit-message>"
clone_dir="$(cd "${1:?$usage}" && pwd)"
repo_dir="$(cd "${2:?$usage}" && pwd)"
branch="${3:?$usage}"
message="${4:?$usage}"
script_dir="$(cd "$(dirname "$0")" && pwd)"

git_id=(-c "user.name=github-actions[bot]" -c "user.email=41898282+github-actions[bot]@users.noreply.github.com")

worktree="$(mktemp -d)"
rmdir "$worktree"
cleanup() { git -C "$repo_dir" worktree remove --force "$worktree" >/dev/null 2>&1 || true; }
trap cleanup EXIT

# Safety check: never write to the branch the workflow runs on, or to the repository's
# default branch (usually main).
current="$(git -C "$repo_dir" branch --show-current)"
default="$( (git -C "$repo_dir" ls-remote --symref origin HEAD 2>/dev/null || true) \
  | sed -n 's|^ref: refs/heads/\(.*\)[[:space:]]HEAD$|\1|p')"
if [[ "$branch" == "$current" || "$branch" == "$default" ]]; then
  echo "error: '$branch' is the checked-out or default branch. Branch mode needs a separate branch, for example 'simplifier'." >&2
  exit 1
fi

# Does the branch exist? ls-remote exits with 2 when it doesn't. Any other failure
# (network, permissions, no credentials) stops the run instead of starting a new branch.
exists=0
git -C "$repo_dir" ls-remote --exit-code --heads origin "refs/heads/$branch" >/dev/null || exists=$?
if [[ "$exists" != "0" && "$exists" != "2" ]]; then
  echo "error: couldn't reach the remote to look for branch '$branch' (git exit code $exists)." >&2
  exit 1
fi

if [[ "$exists" == "0" ]]; then
  operation=updated
  git -C "$repo_dir" fetch -q origin "refs/heads/$branch"
  # Safety check: the branch must hold only files under guides/. An existing branch with other
  # content (such as the pull-request branch, or a copy of main) is never written to.
  others="$(git -C "$repo_dir" ls-tree -r --name-only FETCH_HEAD \
    | grep -v '^guides/' || true)"
  if [[ -n "$others" ]]; then
    echo "error: branch '$branch' holds files outside guides/, for example:" >&2
    echo "$others" | head -5 | sed 's/^/         /' >&2
    echo "       Branch mode only writes to a branch that holds nothing but guides. Choose another branch name." >&2
    exit 1
  fi
  git -C "$repo_dir" worktree add -q --detach "$worktree" FETCH_HEAD
  git -C "$worktree" checkout -q -B "$branch"
else
  operation=created
  echo "Branch $branch doesn't exist yet; creating it with only the guides." >&2
  git -C "$repo_dir" worktree add -q --detach "$worktree"
  git -C "$worktree" checkout -q --orphan "$branch"
  git -C "$worktree" rm -rqf --cached --ignore-unmatch . >/dev/null
  git -C "$worktree" clean -qfdx
  find "$worktree" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
fi

deleted=$(bash "$script_dir/copy-pages.sh" "$clone_dir" "$worktree" all)

git -C "$worktree" add -A -- guides
if git -C "$worktree" diff --cached --quiet; then
  echo "The branch already matches Simplifier; nothing to commit." >&2
  printf 'operation=none\ndeleted=0\ncommit=\n'
  exit 0
fi

git -C "$worktree" "${git_id[@]}" commit -qm "$message"
git -C "$worktree" push -q origin "HEAD:refs/heads/$branch"
commit=$(git -C "$worktree" rev-parse HEAD)
echo "Pushed $commit to $branch ($operation); $deleted file(s) deleted." >&2
printf 'operation=%s\ndeleted=%s\ncommit=%s\n' "$operation" "$deleted" "$commit"
