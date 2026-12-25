    open_asyar() {
      /usr/bin/env -i /usr/bin/open -a /Applications/asyar.app
    }
    _i=0
    while [ "$_i" -lt 20 ]; do
      if open_asyar 2>/dev/null; then
        break
      fi
      _i=$((_i + 1))
      sleep 0.25
    done
    if [ "$_i" -eq 20 ]; then
      open_asyar
    fi
