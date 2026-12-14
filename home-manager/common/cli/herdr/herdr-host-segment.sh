if [ -n "${HERDR_ACTIVE_PANE_SSH_PID:-}" ]; then
  # A name only changes with the ssh process, so it is cached per pid instead of asked every poll; the destination fallback is not cached so a later poll can still reach the host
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
