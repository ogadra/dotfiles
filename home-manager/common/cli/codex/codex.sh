set -euo pipefail

export PATH="@0@:$PATH"
export GIT_CONFIG_GLOBAL="${GIT_CONFIG_GLOBAL:-$HOME/.codex/config/.gitconfig}"
export GIT_CONFIG_SYSTEM="${GIT_CONFIG_SYSTEM:-/dev/null}"
export CO_AUTHOR="Codex <199175422+chatgpt-codex-connector[bot]@users.noreply.github.com>"
@1@

case "${1-}" in
  ""|exec|e|review|resume|archive|unarchive|fork|sandbox)
    exec @2@/bin/codex --profile ogadra "$@"
    ;;
  mcp)
    exec @3@/bin/codex --profile ogadra "$@"
    ;;
  debug)
    if [ "${2-}" = "prompt-input" ]; then
      exec @4@/bin/codex --profile ogadra "$@"
    fi
    exec @5@/bin/codex "$@"
    ;;
  *)
    exec @6@/bin/codex "$@"
    ;;
esac
