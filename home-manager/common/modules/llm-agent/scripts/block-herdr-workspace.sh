#!/usr/bin/env bash
set -u

while IFS= read -r SEG; do
  case "$SEG" in
    "herdr tab create"* | "herdr pane split"*) ;;
    *) continue ;;
  esac
  workspace='' pane='' cwd=''
  # shellcheck disable=SC2086
  set -- $SEG
  shift 3
  while [ $# -gt 0 ]; do
    case "$1" in
      --workspace) workspace=${2:-}; shift 2 || break ;;
      --workspace=*) workspace=${1#*=}; shift ;;
      --pane) pane=${2:-}; shift 2 || break ;;
      --pane=*) pane=${1#*=}; shift ;;
      --cwd) cwd=${2:-}; shift 2 || break ;;
      --cwd=*) cwd=${1#*=}; shift ;;
      --label | --env | --direction | --ratio) shift 2 || break ;;
      -*) shift ;;
      *) pane=$1; shift ;;
    esac
  done
  workspace=${workspace//[\'\"]/}
  pane=${pane//[\'\"]/}
  cwd=${cwd//[\'\"]/}
  cwd=${cwd/#\~/$HOME}
  [ -n "$cwd" ] || continue
  common=$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || continue
  repo=$(dirname "$common")
  name=$(basename "$repo")
  if [ -z "$workspace" ] && [ -n "$pane" ]; then
    workspace=$(herdr pane get "$pane" | jq -r '.result.pane.workspace_id // ""')
  fi
  [ -n "$workspace" ] || workspace=$(herdr pane current | jq -r '.result.pane.workspace_id // ""')
  label=$(herdr workspace get "$workspace" | jq -r '.result.workspace.label // ""')
  [ -n "$label" ] || continue
  [ "$name" = "$label" ] && continue
  printf '操作を拒否した。\n「%s」はリポジトリ「%s」にあるが、workspace「%s」のlabelは「%s」だ。\nlabelが「%s」のworkspaceで開く。\nworkspace一覧は「herdr workspace list」で確認できる。\nworkspaceを作るには「herdr workspace create --cwd %s --label %s --no-focus」を実行する。\norchestrator laneならworkspaceを自動で用意する。\n' \
    "$cwd" "$repo" "$workspace" "$label" "$name" "$repo" "$name" >&2
  exit 2
done
exit 0
