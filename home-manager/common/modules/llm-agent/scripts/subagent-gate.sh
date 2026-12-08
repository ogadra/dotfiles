#!/usr/bin/env bash
set -u

[ "${CLAUDE_CODE_SESSION_ATTENDED:-}" = 1 ] || exit 0
[ "${HERDR_ENV:-}" = 1 ] || exit 0

pid=$PPID
while [ "${pid:-0}" -gt 1 ]; do
  if [ "$(ps -o comm= -p "$pid" | sed 's|.*/||')" = claude ]; then
    case " $(ps -o args= -p "$pid") " in
      *" -n orch-verify-"* | *" --name orch-verify-"*) exit 0 ;;
    esac
    break
  fi
  pid=$(ps -o ppid= -p "$pid" | tr -d ' ')
done

printf 'サブエージェントの起動を拒否した。\nherdrのセッションでは、orchestratorの検証レーン以外はサブエージェントを使えない。\n指示をファイルに書き、「bash ~/.claude/scripts/orchestrator-lane.sh <label> <repo> <指示ファイル>」でherdrのレーンを開く。\n複数の観点でコードレビューするときは、「bash ~/.claude/scripts/review-lanes.sh <repo> <レビューコンテキストファイル>」でレーンを開く。\n' >&2
exit 2
