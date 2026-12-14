if [ -d "@0@" ] && [ "$(/usr/bin/defaults read @1@ completionConfirmationTimeLimit 2>/dev/null)" != "@2@" ]; then
  /usr/bin/pkill -x macSKK 2>/dev/null || true
  /usr/bin/killall cfprefsd 2>/dev/null || true
  /usr/bin/defaults write @3@ completionConfirmationTimeLimit -int @4@
fi
