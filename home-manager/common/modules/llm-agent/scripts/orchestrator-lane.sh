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

archive="$HOME/.claude/orchestrator-lanes"
mkdir -p "$archive/sessions"
parent_kind=$(herdr agent get "$parent_pane" | jq -r '.result.agent.agent // empty')
if [ -z "$parent_kind" ]; then
  printf '親ペインのagentが分からない\n' >&2
  exit 1
fi
terminal_id=$(herdr pane get "$pane_id" | jq -r '.result.pane.terminal_id')
printf '%s\t%s\t%s\n' "$pane_id" "$terminal_id" "" >"$archive/sessions/$session_id"

prompt="親レーン($parent_pane)からの指示です。$instruction を読んで従ってください"
herdr agent start "$label" --kind "$parent_kind" --pane "$pane_id" >/dev/null
herdr agent prompt "$pane_id" "$prompt" >/dev/null
