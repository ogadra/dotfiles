wrapProgram $out/bin/pi \
  --set GIT_CONFIG_SYSTEM /dev/null \
  --run 'export GIT_CONFIG_GLOBAL=$HOME/.pi/agent/config/.gitconfig' \
  @hkProfile@
