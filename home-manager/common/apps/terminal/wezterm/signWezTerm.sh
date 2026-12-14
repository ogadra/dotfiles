_app="$HOME/Applications/WezTerm.app"
_stamp="$HOME/Applications/.wezterm-signed-source"
if [ "$(/bin/cat "$_stamp" 2>/dev/null)" != "@0@" ]; then
  /bin/mkdir -p "$HOME/Applications"
  /bin/rm -rf "$_app"
  /bin/cp -R "@1@/Applications/WezTerm.app" "$_app"
  /bin/chmod -R u+w "$_app"
  /usr/bin/codesign --force --deep --sign "@2@" "$_app"
  echo "@3@" > "$_stamp"
fi
