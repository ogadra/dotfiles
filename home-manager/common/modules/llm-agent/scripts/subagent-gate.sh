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

# shellcheck disable=SC2016
printf 'Blocked: subagents are disabled in herdr sessions other than orchestrator verify lanes. Run the work in a herdr tab with `herdr tab create`, `herdr agent start` and `herdr agent prompt`.\n' >&2
exit 2
