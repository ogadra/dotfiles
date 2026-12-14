function ghq-fzf
  set src (ghq list | fzf --preview "sh -c 'bat --color=always --style=header,grid --line-range :80 \$(ghq root)/\$1/README.* 2>/dev/null' _ {}")
  if test -n "$src"
    cd (ghq root)/$src
  end
end

bind \cg ghq-fzf

function done
  mpv --no-terminal --volume=30 ~/.config/fish/sounds/done.mp3 </dev/null >/dev/null 2>&1 &
  disown
end

function copy-last
  if not set -q HERDR_PANE_ID
    printf 'copy-last: not inside a herdr pane\n' >&2
    return 1
  end
  set -l herdr_max_lines 1000
  set -l lines (herdr pane read $HERDR_PANE_ID --source recent-unwrapped --lines $herdr_max_lines)
  set -l prompts
  for i in (seq (count $lines))
    if string match -qr '^ \S+\x{e0bc} .* \x{e0bc}' -- $lines[$i]
      set -a prompts $i
    end
  end
  if test (count $prompts) -lt 2
    printf 'copy-last: no previous command in the scrollback\n' >&2
    return 1
  end
  set -l first (math $prompts[-2] + 1)
  set -l starship_blank_line 1
  set -l last (math $prompts[-1] - 1 - $starship_blank_line)
  if test $last -lt $first
    printf 'copy-last: the previous command printed nothing\n' >&2
    return 1
  end
  set -l i $first
  while test $i -le $last
    printf '%s\n' $lines[$i]
    set i (math $i + 1)
  end | @clipboard@
end

bind \co 'copy-last; commandline -f repaint'
