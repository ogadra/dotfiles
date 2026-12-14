config="$HOME/.claude.json"
[ -f "$config" ] || printf '{}\n' > "$config"
tmp=$(mktemp)
@jq@/bin/jq --arg home "$HOME" '
  .projects[$home].hasTrustDialogAccepted = true
  | .projects["\($home)/codes"].hasTrustDialogAccepted = true
' "$config" > "$tmp" && cat "$tmp" > "$config"
rm -f "$tmp"
