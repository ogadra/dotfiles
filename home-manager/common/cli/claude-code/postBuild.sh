wrapProgram $out/bin/claude \
  --run 'export GIT_CONFIG_GLOBAL="${GIT_CONFIG_GLOBAL:-$HOME/.claude/config/.gitconfig}"' \
  --set-default GIT_CONFIG_SYSTEM /dev/null \
  --set-default NODE_EXTRA_CA_CERTS /etc/ssl/certs/ca-certificates.crt \
  --set CO_AUTHOR "Claude <noreply@anthropic.com>" \
  @hkProfile@
