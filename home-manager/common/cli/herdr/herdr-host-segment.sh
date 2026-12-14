if [ -n "${HERDR_ACTIVE_PANE_SSH_PID:-}" ]; then
  cache="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/herdr-ssh/host-$HERDR_ACTIVE_PANE_SSH_PID"
  if [ -s "$cache" ]; then
    cat "$cache"
  elif name=$(@sshRun@ exec 'hostname -s 2>/dev/null || uname -n' </dev/null) && [ -n "$name" ]; then
    printf '%s\n' "$name" | tee "$cache"
  else
    @sshRun@ dest
  fi
  exit
fi
printf '%s\n' @profile@
