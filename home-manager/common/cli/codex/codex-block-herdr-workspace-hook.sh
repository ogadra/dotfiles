@jq@/bin/jq -r '.tool_input.command // ""' \
  | @bash@/bin/bash @block-herdr-workspace@
