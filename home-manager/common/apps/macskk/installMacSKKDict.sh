if [ -d "@0@" ] && [ ! -s "@1@/skk-jisyo.utf8" ]; then
  /bin/cp @2@ "@3@/skk-jisyo.utf8"
  /bin/chmod 644 "@4@/skk-jisyo.utf8"
fi
