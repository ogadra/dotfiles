#!/usr/bin/env bash
set -eu

if [ $# -lt 3 ] || [ $# -gt 4 ]; then
  printf '使い方: %s <label> <repo> <指示ファイル> [<セッションID>]\n' "$0" >&2
  exit 2
fi

label=$1
repo=$2
instruction=$3
session_id=${4:-$(uuidgen)}
parent_pane=${HERDR_PANE_ID:?親レーンのherdrのペインで実行する}

workspace_name=$(basename "$repo")
parent_workspace=$(herdr pane get "$parent_pane" | jq -r '.result.pane.workspace_id')
workspace_id=$(herdr workspace list | jq -r --arg name "$workspace_name" --arg parent "$parent_workspace" '[.result.workspaces[] | select(.label == $name) | .workspace_id] | (map(select(. == $parent)) + .) | first // empty')

if [ -n "$workspace_id" ]; then
  created=$(herdr tab create --workspace "$workspace_id" --cwd "$repo" --label "$label" --no-focus)
else
  created=$(herdr workspace create --cwd "$repo" --label "$workspace_name" --no-focus)
  workspace_id=$(printf '%s' "$created" | jq -r '.result.workspace.workspace_id')
  herdr tab rename "$(printf '%s' "$created" | jq -r '.result.tab.tab_id')" "$label" >/dev/null
fi
pane_id=$(printf '%s' "$created" | jq -r '.result.root_pane.pane_id')

jq -cn --arg session_id "$session_id" --arg workspace_id "$workspace_id" --arg pane_id "$pane_id" \
  '{session_id: $session_id, workspace_id: $workspace_id, pane_id: $pane_id}'

history="$HOME/.claude/projects/${repo//[^[:alnum:]]/-}/$session_id.jsonl"
archive="$HOME/.claude/orchestrator-lanes"
mkdir -p "$archive/sessions"
[ ! -f "$archive/$session_id.jsonl" ] || mv "$archive/$session_id.jsonl" "$history"
terminal_id=$(herdr pane get "$pane_id" | jq -r '.result.pane.terminal_id')
printf '%s\t%s\t%s\n' "$pane_id" "$terminal_id" "$history" >"$archive/sessions/$session_id"

if [ -f "$history" ]; then
  herdr agent start "$label" --kind claude --pane "$pane_id" -- --resume "$session_id" >/dev/null
else
  herdr agent start "$label" --kind claude --pane "$pane_id" -- --session-id "$session_id" -n "orch-$label" "親レーン($parent_pane)からの指示です。$instruction を読んで従ってください" >/dev/null
fi
