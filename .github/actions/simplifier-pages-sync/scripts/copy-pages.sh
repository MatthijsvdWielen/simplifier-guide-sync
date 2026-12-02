#!/usr/bin/env bash
# Copies guide files from a downloaded Simplifier project into a git repository.
#
# Usage: copy-pages.sh <simplifier-clone-dir> <repo-dir> [pages|all]
#
# A guide is a folder under guides/ that holds a guide.yaml.
#   pages (default): copies the page files: *.md, toc.yaml and guide.yaml in a guide folder.
#   all:             copies every file in a guide folder: pages, images, styles, variables.
# For every guide in the download, those files in the repo are removed first and then
# copied back from the download, so a file deleted in Simplifier is deleted in the repo too.
# Guides that aren't in the download, files outside a guide folder (such as
# guides/README.md) and everything else in the repo are never touched.
#
# Optional: the environment variable EXCLUDE holds patterns, one per line, relative to
# the guide folder (for example 'Home/images/*' or 'styles/*'; '*' also matches '/').
# Matching files are neither removed nor copied.
#
# Prints one line to stdout: the number of tracked files that were deleted.
# Messages go to stderr. Exits with an error, without changing anything, when the
# download contains no guide.
#
# Uses only POSIX find, cp and mkdir, so it works on Linux, macOS and Git Bash.

set -euo pipefail

usage="usage: copy-pages.sh <simplifier-clone-dir> <repo-dir> [pages|all]"
clone_dir="$(cd "${1:?$usage}" && pwd)"
repo_dir="$(cd "${2:?$usage}" && pwd)"
scope="${3:-pages}"
if [[ "$scope" != "pages" && "$scope" != "all" ]]; then echo "$usage" >&2; exit 1; fi

guide_files() {
  # Lists the files to sync under guide folder $1, relative to the current directory.
  local f rel pat
  if [[ "$scope" == "all" ]]; then
    find "$1" -type f
  else
    find "$1" -type f \( -name '*.md' -o -name 'toc.yaml' -o -name 'guide.yaml' \)
  fi | while IFS= read -r f; do
    rel="${f#"$1"/}"
    while IFS= read -r pat; do
      # Unquoted $pat on purpose: it is a pattern.
      # shellcheck disable=SC2053
      [[ -n "$pat" && "$rel" == $pat ]] && continue 2
    done <<< "${EXCLUDE:-}"
    echo "$f"
  done
}

# The guide folders in the download, one per line (for example guides/my-ig).
guides=""
if [[ -d "$clone_dir/guides" ]]; then
  guides="$(cd "$clone_dir" && find guides -type f -name guide.yaml -exec dirname {} \; | sort -u)"
fi

# Safety check: an empty or wrong download must not wipe the guides in the repo.
if [[ -z "$guides" ]]; then
  echo "error: no guides/<guide>/guide.yaml in the Simplifier download." >&2
  echo "       Check the project key, the account's access, and that the guide stores its pages as files." >&2
  exit 1
fi

while IFS= read -r guide; do
  if [[ -d "$repo_dir/$guide" ]]; then
    (cd "$repo_dir" && guide_files "$guide" | while IFS= read -r f; do rm -f -- "$f"; done)
  fi
  (cd "$clone_dir" && guide_files "$guide" | while IFS= read -r f; do
    mkdir -p -- "$repo_dir/$(dirname -- "$f")"
    cp -- "$f" "$repo_dir/$f"
  done)
  echo "Copied $guide ($scope)." >&2
done <<< "$guides"

cd "$repo_dir"
deleted=$(git ls-files --deleted -- guides | wc -l | tr -d ' ')
echo "$deleted tracked file(s) no longer exist in Simplifier." >&2
echo "$deleted"
