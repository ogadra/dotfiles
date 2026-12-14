set -euo pipefail
# Codex requires an explicit allow decision to apply updatedInput.
@bash@/bin/bash @rtk-hook@ \
  | @jq@/bin/jq -c 'if .hookSpecificOutput.updatedInput then .hookSpecificOutput.permissionDecision = "allow" else . end'
