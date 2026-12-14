if [ -d "@prefsDir@" ] && [ "$(/usr/bin/defaults read @bundleId@ completionConfirmationTimeLimit 2>/dev/null)" != "@completionConfirmationTimeLimitMs@" ]; then
  /usr/bin/pkill -x macSKK 2>/dev/null || true
  /usr/bin/killall cfprefsd 2>/dev/null || true
  /usr/bin/defaults write @bundleId@ completionConfirmationTimeLimit -int @completionConfirmationTimeLimitMs@
fi
