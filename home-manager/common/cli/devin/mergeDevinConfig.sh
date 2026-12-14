config="$HOME/.config/devin/config.json"
mkdir -p "$(dirname "$config")"
[ -f "$config" ] || printf '{}\n' > "$config"
tmp=$(mktemp)
# The hooks key is owned here wholesale; allow and deny are unioned so hand-added entries survive
if @jq@/bin/jq -e . "$config" > /dev/null 2>&1; then
  @jq@/bin/jq --slurpfile fragment @mergedConfig@ '
    . + { hooks: $fragment[0].hooks }
    | .permissions.allow = (((.permissions.allow // []) + $fragment[0].permissions.allow) | unique)
    | .permissions.deny = (if $fragment[0].deny_replace then $fragment[0].permissions.deny else (((.permissions.deny // []) + $fragment[0].permissions.deny) | unique) end)
    | .skip_workspace_trust = $fragment[0].skip_workspace_trust
    | .read_config_from.claude = $fragment[0].read_config_from.claude
  ' "$config" > "$tmp" && cat "$tmp" > "$config"
fi
rm -f "$tmp"
