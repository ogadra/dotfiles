_app="$HOME/Applications/WezTerm.app"
_stamp="$HOME/Applications/.wezterm-signed-source"
if [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@wezterm@" ]; then
  /bin/mkdir -p "$HOME/Applications"
  /bin/rm -rf "$_app"
  /bin/cp -R "@wezterm@/Applications/WezTerm.app" "$_app"
  /bin/chmod -R u+w "$_app"
  /usr/bin/codesign --force --deep --sign "@identity@" "$_app"
  echo "@wezterm@" > "$_stamp"
fi
