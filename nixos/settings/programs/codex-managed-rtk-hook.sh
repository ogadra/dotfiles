set -euo pipefail
@bash@/bin/bash @rtk-hook@ \
  | @jq@/bin/jq -c 'if .hookSpecificOutput.updatedInput then .hookSpecificOutput.permissionDecision = "allow" else . end'
