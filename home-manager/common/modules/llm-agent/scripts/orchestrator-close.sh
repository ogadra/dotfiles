#!/usr/bin/env bash
set -eu

if [ $# -ne 1 ]; then
  printf '使い方: %s <pane_id>\n' "$0" >&2
  exit 2
fi

pane_id=$1
archive="$HOME/.claude/orchestrator-lanes"
records="$archive/sessions"

terminal_id=$(herdr pane get "$pane_id" 2>/dev/null | jq -r '.result.pane.terminal_id // empty') || terminal_id=""

found=0
for record in "$records"/*; do
  [ -f "$record" ] || continue
  IFS=$'\t' read -r rec_pane rec_terminal history <"$record"
  [ "$rec_pane" = "$pane_id" ] || continue
  if [ -n "$terminal_id" ]; then
    [ "$rec_terminal" = "$terminal_id" ] || continue
    herdr tab close "$(herdr pane get "$pane_id" | jq -r '.result.pane.tab_id')" >/dev/null
    terminal_id=""
  fi
  [ ! -f "$history" ] || mv "$history" "$archive/"
  rm "$record"
  found=1
done

if [ "$found" = 0 ]; then
  printf '%s は orchestrator-lane.sh で開いたレーンではない\n' "$pane_id" >&2
  exit 1
fi
