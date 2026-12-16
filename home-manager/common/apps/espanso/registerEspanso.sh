_plist="$HOME/Library/LaunchAgents/com.federicoterzi.espanso.plist"
if [ ! -f "$_plist" ]; then
  /Applications/Espanso.app/Contents/MacOS/espanso service register \
    || /bin/launchctl bootstrap "gui/$(/usr/bin/id -u)" "$_plist"
fi
