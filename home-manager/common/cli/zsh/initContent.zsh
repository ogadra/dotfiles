rm() { @gomi@/bin/gomi --prune=7d -f >/dev/null 2>&1; @gomi@/bin/gomi "$@"; }
copy() { @clipboard@ "$@"; }

if [[ $options[zle] = on ]]; then
  source <(@fzf@/bin/fzf --zsh | @gnused@/bin/sed 's/^  eval \(\$__fzf_[a-z_]*options\)$/  eval \1 2>\/dev\/null/')
fi

if [[ $- == *i* ]] && [[ -z "$CLAUDECODE" ]] && [[ -t 0 ]]; then
  exec @fish@/bin/fish
fi
