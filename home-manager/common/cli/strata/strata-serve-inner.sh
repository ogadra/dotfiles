set -euo pipefail
# Idempotent prepare; --low-ram mmap reads experts via the page cache the cgroup cap can reclaim, and 1536 MiB VRAM stays free for the display
@0@/bin/strata install --family qwen --model IQ3_S --context 65536 --vram-reserve-mib 1536 \
  --low-ram mmap --data-dir "$HOME/@1@" --yes --no-start
# Setup writes the run config under the install folder, named after the model
exec @2@/bin/strata serve --profile "$HOME/.local/share/strata/install/strata-iq3_s.json" \
  --host 127.0.0.1 --port @3@
