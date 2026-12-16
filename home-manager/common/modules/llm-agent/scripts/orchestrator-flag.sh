#!/usr/bin/env bash
set -u

SESSION_ID=${1:?usage: orchestrator-flag.sh <session_id>}
printf '%s/claude-orchestrator/%s\n' "${XDG_RUNTIME_DIR:-/tmp}" "${SESSION_ID//[^[:alnum:]-]/_}"
