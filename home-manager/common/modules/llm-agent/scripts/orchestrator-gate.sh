#!/usr/bin/env bash
# Keep a session that loaded the orchestrator skill at its prompt by denying every tool call that does work instead of delegating it to a herdr tab.
set -u

# claude -p sets CLAUDE_CODE_SESSION_ATTENDED=0 even when its parent exported 1, so print-mode runs never reach the gate
[ "${HERDR_ENV:-}" = 1 ] && [ "${CLAUDE_CODE_SESSION_ATTENDED:-}" = 1 ] || exit 0

INPUT=$(cat)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
EVENT=$(printf '%s' "$INPUT" | jq -r '.hook_event_name // ""')
SESSION_ID=$(printf '%s' "$INPUT" | jq -r '.session_id // ""')
[ -n "$SESSION_ID" ] || exit 0

flag_dir="${XDG_RUNTIME_DIR:-/tmp}/claude-orchestrator"
flag="$flag_dir/${SESSION_ID//[^[:alnum:]-]/_}"

deny() {
  # shellcheck disable=SC2016
  printf 'Blocked: this session runs the orchestrator skill, so %s Delegate the work to an idle herdr lane, or open a temporary one with `~/.claude/scripts/orchestrator-lane.sh` and close it with `herdr tab close` when it finishes.\n' "$1" >&2
  exit 2
}

# shellcheck disable=SC2088
is_lane_history_move() {
  local id='[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}'
  local projects="~/\\.claude/projects/[A-Za-z0-9-]+/"
  local lanes="~/\\.claude/orchestrator-lanes/"
  local archive="^mv ${projects}${id}\\.jsonl ${lanes}\$"
  local restore="^mv ${lanes}${id}\\.jsonl ${projects}\$"
  [[ "$1" =~ $archive || "$1" =~ $restore ]]
}

case "$EVENT" in
  # A typed /orchestrator loads the skill without a Skill tool call, so the prompt is the only trace of it
  UserPromptSubmit)
    if printf '%s' "$INPUT" | jq -e '.prompt // "" | test("^\\s*/orchestrator(\\s|$)")' >/dev/null; then
      mkdir -p "$flag_dir" && touch "$flag"
    fi
    exit 0
    ;;
  SessionEnd)
    rm -f "$flag"
    exit 0
    ;;
  PreToolUse) ;;
  *) exit 0 ;;
esac

TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')

if [ "$TOOL" = Skill ]; then
  if printf '%s' "$INPUT" | jq -e '.tool_input.skill // "" | test("^orchestrator$")' >/dev/null; then
    mkdir -p "$flag_dir" && touch "$flag"
  fi
  exit 0
fi

[ -f "$flag" ] || exit 0

case "$TOOL" in
  Bash)
    CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')
    # The text is typed into an input box for the user to run, so it is not work the parent does inline
    printf '%s' "$CMD" | "$SCRIPT_DIR/send-text.sh" >/dev/null && exit 0
    while IFS= read -r SEG; do
      [ -n "$SEG" ] || continue
      # Instructions travel by SendMessage or as a file path in `herdr agent start` arguments, so no herdr command needs a substitution and any substitution could run work inline
      # shellcheck disable=SC2016
      case "$SEG" in
        *'$('* | *'`'*) deny "command substitution is not allowed." ;;
      esac
      case "$SEG" in
        # A prompt is typed into the worker's input box and mixes with the user's typing there, so messages go through SendMessage instead
        "herdr agent prompt"*) deny "herdr agent prompt is not allowed. Send instructions, rulings and notices to the worker's session with SendMessage." ;;
      esac
      # shellcheck disable=SC2088
      case "$SEG" in
        # Issue reading and report checks run in lanes too, so the parent keeps only what driving lanes and handing commands to the user need
        "herdr "* | "jq "* | "~/.claude/scripts/orchestrator-lane.sh "* | "mkdir -p ~/.claude/orchestrator-lanes") ;;
        "mv "*) is_lane_history_move "$SEG" || deny "mv only moves a lane transcript between ~/.claude/projects/<dir>/ and ~/.claude/orchestrator-lanes/." ;;
        *) deny "only herdr, jq, orchestrator-lane.sh and lane transcript moves run here." ;;
      esac
    done < <(printf '%s' "$CMD" | "$SCRIPT_DIR/normalize.sh")
    ;;
  # Instruction files live in a temporary directory, which keeps Write from editing the repository itself
  Write)
    FILE_PATH=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // ""')
    case "$FILE_PATH" in
      /tmp/*) ;;
      *) deny "Write is limited to instruction files under /tmp." ;;
    esac
    ;;
  Read | Edit | NotebookEdit | Glob | Grep | WebFetch | WebSearch | Workflow)
    deny "$TOOL is not allowed."
    ;;
esac
exit 0
