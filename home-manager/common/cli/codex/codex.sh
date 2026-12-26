set -euo pipefail

export PATH="@binPath@:$PATH"
export GIT_CONFIG_GLOBAL="${GIT_CONFIG_GLOBAL:-$HOME/.codex/config/.gitconfig}"
export GIT_CONFIG_SYSTEM="${GIT_CONFIG_SYSTEM:-/dev/null}"
export CO_AUTHOR="Codex <199175422+chatgpt-codex-connector[bot]@users.noreply.github.com>"
@hkProfile@

case "${1-}" in
  ""|exec|e|review|resume|archive|unarchive|fork|sandbox)
    exec @codex-unwrapped@/bin/codex --profile ogadra "$@"
    ;;
  mcp)
    exec @codex-unwrapped@/bin/codex --profile ogadra "$@"
    ;;
  debug)
    if [ "${2-}" = "prompt-input" ]; then
      exec @codex-unwrapped@/bin/codex --profile ogadra "$@"
    fi
    exec @codex-unwrapped@/bin/codex "$@"
    ;;
  *)
    exec @codex-unwrapped@/bin/codex "$@"
    ;;
esac
