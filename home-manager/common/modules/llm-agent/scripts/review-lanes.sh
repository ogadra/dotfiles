#!/usr/bin/env bash
# Runs one `agent -p` per perspective in parallel and prints every finding as a single JSON array.
set -euo pipefail

if [ "$#" -eq 2 ]; then
  repo=$1
  context=$2
  base=
elif [ "$#" -eq 3 ]; then
  repo=$1
  context=$2
  base=$3
else
  printf 'usage: %s <repo> <review-context-file> [<base>]\n' "$0" >&2
  exit 2
fi

# shellcheck source=review-stamp.sh
. "$(dirname "$0")/review-stamp.sh"
policy_dir="$HOME/.claude/skills/review/policies"
perspectives=(absolute-rules stop-slop security architecture code-quality testing ai-antipattern version)

if [[ "$repo" != /* ]] || [ ! -d "$repo" ] || [ ! -r "$context" ]; then
  printf 'repo must be an absolute directory and review context must be readable\n' >&2
  exit 2
fi

if [ -n "$base" ]; then
  base_sha=$(git -C "$repo" rev-parse --verify "${base}^{commit}")
  tip=$(git -C "$repo" rev-parse --verify HEAD)
  review_context_has_diff "$context" "$repo" "$base_sha" "$tip" || {
    printf 'review-lanes.sh: context does not contain git diff %s...HEAD\n' "$base" >&2
    exit 1
  }
fi

for perspective in "${perspectives[@]}"; do
  if [ ! -r "$policy_dir/$perspective.md" ]; then
    printf 'review policy is not readable: %s/%s.md\n' "$policy_dir" "$perspective" >&2
    exit 1
  fi
done

tmp=$(mktemp -d "${TMPDIR:-/tmp}/review-lanes.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# agent -p exits non-zero or returns JSON outside this schema often enough that one try drops a perspective.
attempts=3

findings_schema='{
  "type": "object",
  "properties": {
    "findings": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "severity": { "type": "string", "enum": ["REJECT", "Warning"] },
          "file": { "type": "string" },
          "line": { "type": "string" },
          "category": { "type": "string" },
          "problem": { "type": "string" },
          "fix": { "type": "string" }
        },
        "required": ["severity", "file", "line", "category", "problem", "fix"],
        "additionalProperties": false
      }
    }
  },
  "required": ["findings"],
  "additionalProperties": false
}'

build_prompt() {
  local perspective=$1
  {
    printf 'あなたはPRレビュアーである。担当観点は「%s」。\n\n' "$perspective"
    printf 'ファイルの読み書きやコマンド実行はしない。渡されたdiffだけを見る。\n\n'
    printf '# 参照すべきポリシー\n\n'
    cat "$policy_dir/$perspective.md"
    printf '\n\n'
    cat "$context"
    printf '\n\n# 出力ルール\n'
    printf '%s\n' \
      '- 良い点や要約は書かない。指摘のみ。' \
      '- 指摘がなければ findings を空配列にする。' \
      '- severity は REJECT または Warning。' \
      '- line は行番号の文字列。' \
      '- ファイルと行番号はdiffに実在する箇所を示す。' \
      '- 推測せず、diffの実コードで確認できた事実だけを指摘する。' \
      '- 担当観点外の問題は指摘しない。' \
      '- 3件以上の同種指摘は代表1件にまとめて他該当行を列挙する。'
  } >"$tmp/prompt.$perspective"
}

run_reviewer() {
  local perspective=$1 attempt=1 delay prompt
  prompt=$(cat "$tmp/prompt.$perspective")
  while :; do
    if (
      cd "$repo" || exit 1
      agent -p "$prompt" --json-schema "$findings_schema"
    ) >"$tmp/out.$perspective" 2>"$tmp/err.$perspective" \
      && jq -e '.text | fromjson | .findings | type == "array"' "$tmp/out.$perspective" >/dev/null; then
      return 0
    fi
    [ "$attempt" -lt "$attempts" ] || return 1
    # 5s, then 20s: the same spacing readable-writing uses after a dead agent or broken JSON.
    delay=$((5 * attempt ** 2))
    sleep "$delay"
    attempt=$((attempt + 1))
  done
}

running=""
for perspective in "${perspectives[@]}"; do
  build_prompt "$perspective"
  run_reviewer "$perspective" &
  running="$running $!:$perspective"
done

failed=0
for entry in $running; do
  pid=${entry%%:*}
  perspective=${entry#*:}
  if ! wait "$pid"; then
    printf 'review-lanes.sh: agent failed for %s after %s attempts\n' "$perspective" "$attempts" >&2
    cat "$tmp/err.$perspective" >&2
    failed=1
  fi
done
[ "$failed" -eq 0 ] || exit 1

if [ -n "$base" ]; then
  review_record "$repo" "$base_sha" "$tip"
fi

for perspective in "${perspectives[@]}"; do
  jq -c --arg perspective "$perspective" \
    '(.text | fromjson).findings | map({perspective: $perspective} + .)' "$tmp/out.$perspective" >"$tmp/json.$perspective"
done

jq -s 'add' "$tmp"/json.*
