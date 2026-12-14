if [ -s "@0@/skk-jisyo.utf8" ] && \
   ! /usr/bin/defaults read @1@ dictionaries 2>/dev/null | /usr/bin/grep -q 'encoding = 4;'; then
  /usr/bin/pkill -x macSKK 2>/dev/null || true
  /usr/bin/killall cfprefsd 2>/dev/null || true
  /usr/bin/defaults write @2@ dictionaries "$(/bin/cat @3@)"
fi
