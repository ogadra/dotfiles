wrapProgram $out/bin/pi \
  --run 'export GIT_CONFIG_GLOBAL="${GIT_CONFIG_GLOBAL:-$HOME/.pi/agent/config/.gitconfig}"' \
  --set-default GIT_CONFIG_SYSTEM /dev/null \
  @hkProfile@
