#!/usr/bin/env bash
# Open a tab for an orchestrator lane in the workspace named after <repo>, start claude in it, and print the ids the parent keeps as JSON.
set -eu

if [ $# -lt 3 ] || [ $# -gt 4 ]; then
  echo "usage: $0 <label> <repo> <instruction-file> [<session-id>]" >&2
  exit 2
fi

label=$1
repo=$2
instruction=$3
session_id=${4:-$(uuidgen)}

# Workspaces are keyed by label because one workspace can hold panes whose cwd sits in several repositories
workspace_name=$(basename "$repo")
workspace_id=$(herdr workspace list | jq -r --arg name "$workspace_name" 'first(.result.workspaces[] | select(.label == $name) | .workspace_id) // empty')

if [ -n "$workspace_id" ]; then
  created=$(herdr tab create --workspace "$workspace_id" --cwd "$repo" --label "$label" --no-focus)
else
  created=$(herdr workspace create --cwd "$repo" --label "$workspace_name" --no-focus)
  workspace_id=$(printf '%s' "$created" | jq -r '.result.workspace.workspace_id')
  herdr tab rename "$(printf '%s' "$created" | jq -r '.result.tab.tab_id')" "$label" >/dev/null
fi
pane_id=$(printf '%s' "$created" | jq -r '.result.root_pane.pane_id')

# Printed before the agent starts so a start timeout still leaves the parent the ids to check and restart with
jq -cn --arg session_id "$session_id" --arg workspace_id "$workspace_id" --arg pane_id "$pane_id" \
  '{session_id: $session_id, workspace_id: $workspace_id, pane_id: $pane_id}'

history="$HOME/.claude/projects/${repo//[^[:alnum:]]/-}/$session_id.jsonl"
if [ -f "$history" ]; then
  herdr agent start "$label" --kind claude --pane "$pane_id" -- --resume "$session_id" >/dev/null
else
  herdr agent start "$label" --kind claude --pane "$pane_id" -- --session-id "$session_id" -n "orch-$label" "$instruction を読んで従ってください" >/dev/null
fi
