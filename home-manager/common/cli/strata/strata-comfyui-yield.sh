comfyui=http://127.0.0.1:8188
while queue=$(curl -fsS --max-time 5 "$comfyui/queue"); do
  if [ "$(jq '(.queue_running | length) + (.queue_pending | length)' <<<"$queue")" -eq 0 ]; then
    break
  fi
  sleep 3
done
curl -fsS --max-time 5 -H "Content-Type: application/json" \
  -d '{"unload_models":true,"free_memory":true}' "$comfyui/free" || true
