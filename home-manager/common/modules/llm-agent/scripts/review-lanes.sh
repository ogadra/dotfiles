#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  printf 'usage: %s <repo> <review-context-file>\n' "$0" >&2
  exit 2
fi

repo=$1
context=$2
lane_script="$HOME/.claude/scripts/orchestrator-lane.sh"
policy_dir="$HOME/.claude/skills/review/policies"
perspectives=(absolute-rules stop-slop security architecture code-quality testing ai-antipattern version)

if [[ "$repo" != /* ]] || [ ! -d "$repo" ] || [ ! -r "$context" ]; then
  printf 'repo must be an absolute directory and review context must be readable\n' >&2
  exit 2
fi

if [ ! -r "$lane_script" ]; then
  printf 'lane launcher is not readable: %s\n' "$lane_script" >&2
  exit 1
fi

for perspective in "${perspectives[@]}"; do
  if [ ! -r "$policy_dir/$perspective.md" ]; then
    printf 'review policy is not readable: %s/%s.md\n' "$policy_dir" "$perspective" >&2
    exit 1
  fi
done

instruction_dir=$(mktemp -d "${TMPDIR:-/tmp}/review-lanes.XXXXXX")
jq -cn --arg instruction_dir "$instruction_dir" '{instruction_dir: $instruction_dir}'

for perspective in "${perspectives[@]}"; do
  policy="$policy_dir/$perspective.md"
  instruction="$instruction_dir/$perspective.md"
  {
    printf 'あなたはPRレビュアーである。担当観点は「%s」。\n\n' "$perspective"
    printf '# 参照すべきポリシー\n以下をReadで読んでから判定する。読まずに判定しない。\n%s\n\n' "$policy"
    cat "$context"
    printf '\n\n# 出力ルール\n- 良い点や要約は書かない。指摘のみ。\n- 指摘がなければ空の配列 `[]` だけを返す。\n- 各指摘はJSONで `severity`, `file`, `line`, `category`, `problem`, `fix` を返し、severityは `REJECT` または `Warning` とする。\n- ファイルと行番号はdiffに実在する箇所を示す。\n- 推測せず、diffの実コードで確認できた事実だけを指摘する。\n- 担当観点外の問題は指摘しない。\n- 3件以上の同種指摘は代表1件にまとめて他該当行を列挙する。\n'
  } > "$instruction"
  lane=$(bash "$lane_script" "review-$perspective" "$repo" "$instruction")
  printf '%s\n' "$lane" | jq -c --arg perspective "$perspective" '. + {perspective: $perspective}'
done
