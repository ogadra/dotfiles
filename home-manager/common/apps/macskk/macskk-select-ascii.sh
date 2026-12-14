for _ in $(/usr/bin/seq 1 15); do
  @0@/bin/macism @1@
  if [ "$(@2@/bin/macism)" = "@3@" ]; then
    exit 0
  fi
  /bin/sleep 1
done
