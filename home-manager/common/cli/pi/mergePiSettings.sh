config="$HOME/.pi/agent/settings.json"
mkdir -p "$(dirname "$config")"
[ -f "$config" ] || printf '{}\n' > "$config"
tmp=$(mktemp)
@jq@/bin/jq --arg provider '@provider@' --arg model '@model@' \
  '.defaultProvider = $provider | .defaultModel = $model | .theme = "system"' \
  "$config" > "$tmp"
cat "$tmp" > "$config"
rm -f "$tmp"
