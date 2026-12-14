#!@bash@/bin/bash
selected=$(cliphist list | wofi -S dmenu)
if [ -n "$selected" ]; then
  echo "$selected" | cliphist decode | wl-copy
  ydotool key 56:1 47:1 47:0 56:0
fi
