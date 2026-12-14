set -euo pipefail
@strataCli@/bin/strata install --family qwen --model IQ3_S --context 65536 --vram-reserve-mib 1536 \
  --low-ram mmap --data-dir "$HOME/@dataDir@" --yes --no-start
exec @strataCli@/bin/strata serve --profile "$HOME/.local/share/strata/install/strata-iq3_s.json" \
  --host 127.0.0.1 --port @servePort@
