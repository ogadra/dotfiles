rm() { @0@/bin/gomi --prune=7d -f >/dev/null 2>&1; @1@/bin/gomi "$@"; }
copy() { @2@ "$@"; }

if [[ $options[zle] = on ]]; then
  source <(@3@/bin/fzf --zsh | @4@/bin/sed 's/^  eval \(\$__fzf_[a-z_]*options\)$/  eval \1 2>\/dev\/null/')
fi

if [[ $- == *i* ]] && [[ -z "$CLAUDECODE" ]] && [[ -t 0 ]]; then
  exec @5@/bin/fish
fi
