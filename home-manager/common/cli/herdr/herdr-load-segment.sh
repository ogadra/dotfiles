if [ -n "${HERDR_ACTIVE_PANE_SSH_PID:-}" ]; then
  # A host that needs a password cannot answer a BatchMode poll, so the segment stays empty and herdr hides it
  exec @0@ exec 'sh -s' <@1@
fi
@2@
