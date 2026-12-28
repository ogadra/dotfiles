#!/usr/bin/env bash
set -u

# Worktrees share one git dir, so a review recorded in one covers a push from another.
review_stamp_file() {
  local repo=$1 sha=$2 common id
  common=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)
  id=$(printf '%s' "$common" | sha256sum | awk '{print $1}')
  printf '%s/.llm-agent/review/%s/%s\n' "$HOME" "$id" "$sha"
}

review_forget() {
  local file dir
  file=$(review_stamp_file "$1" "$2") || return 0
  rm -f -- "$file"
  dir=$(dirname "$file")
  rmdir "$dir" 2>/dev/null || true
  rmdir "$(dirname "$dir")" 2>/dev/null || true
  rmdir "$(dirname "$(dirname "$dir")")" 2>/dev/null || true
}

review_diff_text() {
  git -C "$1" -c core.pager= -c color.ui=false diff --no-ext-diff "$2"..."$3"
}

review_diff_hash() {
  review_diff_text "$1" "$2" "$3" | sha256sum | awk '{print $1}'
}

# A context that omits the branch diff would record a review of something else.
review_context_has_diff() {
  local context=$1 repo=$2 base=$3 tip=$4 tmp rc
  tmp=$(mktemp)
  if ! review_diff_text "$repo" "$base" "$tip" >"$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  python3 -c '
import pathlib, sys
ctx = pathlib.Path(sys.argv[1]).read_bytes().replace(b"\r\n", b"\n")
diff = pathlib.Path(sys.argv[2]).read_bytes().replace(b"\r\n", b"\n")
sys.exit(0 if diff in ctx or diff.rstrip(b"\n") in ctx else 1)
' "$context" "$tmp"
  rc=$?
  rm -f "$tmp"
  return "$rc"
}

review_record() {
  local repo=$1 base=$2 tip=$3 file hash
  file=$(review_stamp_file "$repo" "$tip")
  hash=$(review_diff_hash "$repo" "$base" "$tip")
  mkdir -p "$(dirname "$file")"
  printf 'base %s\ndiff %s\n' "$base" "$hash" >"$file"
}
