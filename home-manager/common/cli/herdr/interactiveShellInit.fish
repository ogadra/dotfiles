function fish_title
  if set -q argv[1]
    echo -- $argv[1]
  else if set -q history[1]
    echo -- $history[1]
  else
    prompt_pwd
  end
end

function __herdr_release_tab_name --on-event fish_postexec
  set -q HERDR_TAB_ID; and bash @herdr-name-tab@ --release
end

if test "$TERM_PROGRAM" = WezTerm; and not set -q SSH_CONNECTION
  exec @sessionExec@ default
end
