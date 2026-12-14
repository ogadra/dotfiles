ghq_root="$(@ghq@/bin/ghq root 2>/dev/null || true)"
if [ -n "$ghq_root" ] && [ -f "$ghq_root/@gitleaksRelPath@" ]; then
  run mkdir -p "$(dirname "@gitleaksConfig@")"
  run cp -f "$ghq_root/@gitleaksRelPath@" "@gitleaksConfig@"
fi
