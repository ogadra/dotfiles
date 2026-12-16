wrapProgram $out/bin/grok \
  --run 'export GIT_CONFIG_GLOBAL="${GIT_CONFIG_GLOBAL:-$HOME/.grok/config/.gitconfig}"' \
  --set-default GIT_CONFIG_SYSTEM /dev/null \
  --set CO_AUTHOR "Grok <304785771+grokkybara[bot]@users.noreply.github.com>" \
  --set GROK_DISABLE_AUTOUPDATER 1 \
  @hkProfile@
wrapProgram $out/bin/agent \
  --run 'export GIT_CONFIG_GLOBAL="${GIT_CONFIG_GLOBAL:-$HOME/.grok/config/.gitconfig}"' \
  --set-default GIT_CONFIG_SYSTEM /dev/null \
  --set CO_AUTHOR "Grok <304785771+grokkybara[bot]@users.noreply.github.com>" \
  --set GROK_DISABLE_AUTOUPDATER 1 \
  @hkProfile@
