#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../review-stamp.sh
. "$SCRIPT_DIR/../review-stamp.sh"

deny() {
  printf 'Blocked: %s\n' "$1" >&2
  exit 2
}

# The reviewed base must already be on the remote, so this push only sends commits inside the reviewed range.
require_review() {
  local repo=$1 remote=$2 src=$3 target=$4 local_sha remote_sha file base hash actual fork
  case "$src" in
    "") return 0 ;;
    HEAD) local_sha=$(git -C "$repo" rev-parse --verify HEAD) || deny "cannot resolve HEAD." ;;
    *) local_sha=$(git -C "$repo" rev-parse --verify "${src}^{commit}") || deny "cannot resolve $src." ;;
  esac
  remote_sha=$(git -C "$repo" rev-parse --verify "refs/remotes/$remote/$target" 2>/dev/null || true)
  [ "$local_sha" = "$remote_sha" ] && { FORGET="$FORGET $local_sha"; return 0; }
  file=$(review_stamp_file "$repo" "$local_sha")
  [ -f "$file" ] || deny "$local_sha has not been reviewed. Run \`/review <worktree> <base>\` before git push."
  base=$(awk '$1 == "base" { print $2 }' "$file")
  hash=$(awk '$1 == "diff" { print $2 }' "$file")
  [ -n "$base" ] && [ -n "$hash" ] || deny "the review record for $local_sha is incomplete."
  actual=$(review_diff_hash "$repo" "$base" "$local_sha") || deny "could not hash the reviewed diff of $local_sha."
  [ "$actual" = "$hash" ] || deny "the review record for $local_sha does not match \`git diff $base...$local_sha\`."
  if [ -n "$remote_sha" ]; then
    git -C "$repo" merge-base --is-ancestor "$base" "$remote_sha" \
      || deny "the review of $local_sha starts after commits this push would send. Review from the remote branch or earlier."
    FORGET="$FORGET $local_sha"
    return 0
  fi
  fork=$(git -C "$repo" merge-base "refs/remotes/$remote/HEAD" "$local_sha" 2>/dev/null) \
    || deny "cannot find $remote/HEAD, so the reviewed range of a new branch cannot be checked."
  git -C "$repo" merge-base --is-ancestor "$base" "$fork" \
    || deny "the review of $local_sha does not cover the commits since $remote/HEAD."
  FORGET="$FORGET $local_sha"
}

RUN_CWD=$PWD
while IFS= read -r SEG; do
  [ -n "$SEG" ] || continue
  case "$SEG" in
    "cd "*) RUN_CWD=${SEG#cd }; continue ;;
    "git push"|"git push "*) ;;
    *) continue ;;
  esac

  # shellcheck disable=SC2086
  set -- $SEG
  shift
  shift
  DRY=0
  REMOTE=""
  REFSPECS=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run|-n) DRY=1 ;;
      --repo|-o|--push-option|--receive-pack|--exec|--upload-pack)
        shift 2 || break
        continue
        ;;
      --repo=*|-o=*|--push-option=*|--receive-pack=*|--exec=*|--upload-pack=*) ;;
      -*) ;;
      *)
        if [ -z "$REMOTE" ]; then
          REMOTE=$1
        else
          REFSPECS="$REFSPECS $1"
        fi
        ;;
    esac
    shift
  done
  [ "$DRY" -eq 1 ] && continue
  [ -n "$REMOTE" ] || REMOTE=origin
  REFSPECS=${REFSPECS# }
  [ -n "$REFSPECS" ] || REFSPECS=HEAD
  FORGET=""
  for R in $REFSPECS; do
    R=${R#+}
    case "$R" in
      *:*) SRC=${R%%:*}; TARGET=${R#*:} ;;
      *) SRC=$R; TARGET=$R ;;
    esac
    TARGET=${TARGET#refs/heads/}
    if [ -z "$TARGET" ] || [ "$TARGET" = "HEAD" ]; then
      TARGET=$(git -C "$RUN_CWD" symbolic-ref --quiet --short HEAD 2>/dev/null) \
        || deny "cannot name the branch this push updates."
    fi
    require_review "$RUN_CWD" "$REMOTE" "$SRC" "$TARGET"
  done
  for sha in $FORGET; do
    review_forget "$RUN_CWD" "$sha"
  done
done
exit 0
