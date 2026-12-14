ghq_root="$(@0@/bin/ghq root 2>/dev/null || true)"
if [ -n "$ghq_root" ] && [ -f "$ghq_root/@1@" ]; then
  run mkdir -p "$(dirname "@2@")"
  run cp -f "$ghq_root/@3@" "@4@"
fi
