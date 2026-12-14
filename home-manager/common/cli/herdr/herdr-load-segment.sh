if [ -n "${HERDR_ACTIVE_PANE_SSH_PID:-}" ]; then
  exec @sshRun@ exec 'sh -s' <@remoteLoad@
fi
@osLoad@
