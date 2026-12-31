comfyui=http://127.0.0.1:@comfyuiPort@
# curl exit 7 is a refused connection: no ComfyUI listens, so it holds nothing to give back
while true; do
  code=0
  queue=$(curl -fsS --max-time 5 "$comfyui/queue") || code=$?
  if [ "$code" -ne 0 ]; then
    if [ "$code" -eq 7 ]; then
      exit 0
    fi
    printf 'ComfyUI failed the queue check with curl exit %s\n' "$code" >&2
    exit 1
  fi
  if [ "$(jq '(.queue_running | length) + (.queue_pending | length)' <<<"$queue")" -eq 0 ]; then
    break
  fi
  sleep 3
done
curl -fsS --max-time 5 -H "Content-Type: application/json" -d '{"unload_models":true,"free_memory":true}' "$comfyui/free" > /dev/null
