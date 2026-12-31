set -euo pipefail
@strataCli@/bin/strata install --family qwen --model IQ3_S --context @context@ --vram-reserve-mib 1536 \
  --low-ram mmap --data-dir "$HOME/@dataDir@" --yes --no-start
# Setup writes the run config under the install folder, named after the model, and rewrites it on every install, so add the GPU sharing keys afterwards
config="$HOME/.local/share/strata/install/strata-iq3_s.json"
@jq@/bin/jq '. + {lazy_load: true, before_load: ["@comfyuiYield@/bin/strata-comfyui-yield"], before_load_timeout_s: @yieldTimeoutS@, min_free_vram_mib: @minFreeVramMib@}' \
  "$config" > "$config.tmp"
mv "$config.tmp" "$config"
exec @strataCli@/bin/strata serve --profile "$config" \
  --host 127.0.0.1 --port @servePort@
