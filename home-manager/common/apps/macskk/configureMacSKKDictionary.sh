if [ -s "@dictDir@/skk-jisyo.utf8" ] && \
   ! /usr/bin/defaults read @bundleId@ dictionaries 2>/dev/null | /usr/bin/grep -q 'encoding = 4;'; then
  /usr/bin/pkill -x macSKK 2>/dev/null || true
  /usr/bin/killall cfprefsd 2>/dev/null || true
  /usr/bin/defaults write @bundleId@ dictionaries "$(/bin/cat @dictionaries@)"
fi
