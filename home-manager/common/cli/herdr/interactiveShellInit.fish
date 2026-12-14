# The patched tab list falls back to the terminal title for unnamed tabs, so idle prompts keep showing the last command
function fish_title
  if set -q argv[1]
    echo -- $argv[1]
  else if set -q history[1]
    echo -- $history[1]
  else
    prompt_pwd
  end
end

# The tab list prefers a tab's name over that title, so drop the summary an agent's hooks named the tab after once the command that ran the agent returns
function __herdr_release_tab_name --on-event fish_postexec
  set -q HERDR_TAB_ID; and bash @herdr-name-tab@ --release
end

# Every wezterm OS window attaches to herdr's default session, and each client views its own space and tab; wezterm resets TERM_PROGRAM for its shells while HERDR_ENV can leak in from whatever launched wezterm, and SSH is skipped because the remote herdr would nest inside the local pane
if test "$TERM_PROGRAM" = WezTerm; and not set -q SSH_CONNECTION
  exec @sessionExec@ default
end
