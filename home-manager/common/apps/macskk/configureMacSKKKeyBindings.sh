if [ -d "@prefsDir@" ] && [ "$(/usr/bin/defaults read @bundleId@ selectedKeyBindingSetId 2>/dev/null)" != "@keyBindingSetId@" ]; then
  /usr/bin/pkill -x macSKK 2>/dev/null || true
  /usr/bin/killall cfprefsd 2>/dev/null || true
  /usr/bin/defaults write @bundleId@ keyBindingSets "$(/bin/cat @keyBindingSets@)"
  /usr/bin/defaults write @bundleId@ selectedKeyBindingSetId -string "@keyBindingSetId@"
fi
