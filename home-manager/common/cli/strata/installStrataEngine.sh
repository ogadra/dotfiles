_components="${XDG_DATA_HOME:-$HOME/.local/share}/strata/components"
if [ -z "$(ls -A "$_components/engine" 2>/dev/null)" ]; then
  run @strataCli@/bin/strata update --no-control --feed @strataFeed@ --components-dir "$_components" --output json
fi
