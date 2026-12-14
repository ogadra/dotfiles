set -euo pipefail
# Codex requires an explicit allow decision to apply updatedInput.
@0@/bin/bash @1@ \
  | @2@/bin/jq -c 'if .hookSpecificOutput.updatedInput then .hookSpecificOutput.permissionDecision = "allow" else . end'
