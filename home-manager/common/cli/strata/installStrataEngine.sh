_components="${XDG_DATA_HOME:-$HOME/.local/share}/strata/components"
if [ -z "$(ls -A "$_components/engine" 2>/dev/null)" ]; then
  # --quiet crashes in control 0.1.55 (_QuietCapture has no isatty), so print one JSON report instead of progress lines
  run @strataCli@/bin/strata update --no-control --feed @strataFeed@ --components-dir "$_components" --output json
fi
