if [ -d "@dictDir@" ] && [ ! -s "@dictDir@/skk-jisyo.utf8" ]; then
  /bin/cp @skkJisyoUtf8@ "@dictDir@/skk-jisyo.utf8"
  /bin/chmod 644 "@dictDir@/skk-jisyo.utf8"
fi
