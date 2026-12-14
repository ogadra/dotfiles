for _ in $(/usr/bin/seq 1 15); do
  @macism@/bin/macism @asciiInputSourceId@
  if [ "$(@macism@/bin/macism)" = "@asciiInputSourceId@" ]; then
    exit 0
  fi
  /bin/sleep 1
done
