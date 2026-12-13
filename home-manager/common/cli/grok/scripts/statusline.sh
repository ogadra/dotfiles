#!/usr/bin/env bash
set -euo pipefail

input=$(cat)

model=$(jq -r '.model.display_name // .model.id // ""' <<<"$input")
effort=$(jq -r '.effort.level // ""' <<<"$input")
ctx_pct=$(jq -r '.context_window.used_percentage // empty' <<<"$input")
session_cost=$(jq -r '.cost.total_cost_usd // empty' <<<"$input")
trigger=$(jq -r '.trigger // empty' <<<"$input")

RESET=$'\033[0m'
MODEL_COLOR=$'\033[93m'
USAGE_COLOR=$'\033[33m'
LIMIT_COLOR=$'\033[36m'
META_COLOR=$'\033[37m'
SEPARATOR_COLOR=$'\033[2m'

colorize() {
  printf '%s%s%s' "$1" "$2" "$RESET"
}

format_epoch() {
  date -d "@$1" +"$2" 2>/dev/null || date -r "$1" +"$2" 2>/dev/null || true
}

iso_to_epoch() {
  local trimmed bsd epoch
  trimmed=$(printf '%s' "$1" | sed -E 's/\.[0-9]+//')
  epoch=$(date -d "$trimmed" +%s 2>/dev/null || true)
  if [ -z "$epoch" ]; then
    bsd=$(printf '%s' "$trimmed" | sed -E 's/([+-][0-9]{2}):([0-9]{2})$/\1\2/')
    epoch=$(date -j -f '%Y-%m-%dT%H:%M:%S%z' "$bsd" +%s 2>/dev/null || true)
  fi
  printf '%s' "$epoch"
}

# State runs reuse this snapshot for 30s so a busy turn does not rescan the log on every frame.
cache_ttl=30
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/grok-statusline"
cache_file="$cache_dir/billing.jsonl"
log_file="${GROK_HOME:-$HOME/.grok}/logs/unified.jsonl"

read_billing_line() {
  local now mtime age line
  now=$(date +%s)
  if [ "$trigger" != "refresh_interval" ] && [ -f "$cache_file" ]; then
    mtime=$(stat -c %Y "$cache_file" 2>/dev/null || stat -f %m "$cache_file" 2>/dev/null || echo 0)
    age=$((now - mtime))
    if [ "$age" -lt "$cache_ttl" ]; then
      cat "$cache_file"
      return
    fi
  fi
  if [ ! -f "$log_file" ]; then
    return
  fi
  line=$(awk '/billing: fetched credits config/ { last = $0 } END { if (last != "") print last }' "$log_file" || true)
  if [ -z "$line" ]; then
    return
  fi
  mkdir -p "$cache_dir"
  printf '%s\n' "$line" >"$cache_file.tmp"
  mv "$cache_file.tmp" "$cache_file"
  printf '%s\n' "$line"
}

billing=$(read_billing_line || true)

parts=()

if [ -n "$ctx_pct" ]; then
  parts+=("$(colorize "$USAGE_COLOR" "$(printf 'Context %.0f%% used' "$ctx_pct")")")
fi

if [ -n "$billing" ]; then
  pct=$(jq -r '.ctx.config.creditUsagePercent // empty' <<<"$billing")
  period_type=$(jq -r '.ctx.config.currentPeriod.type // ""' <<<"$billing")
  period_end=$(jq -r '.ctx.config.currentPeriod.end // .ctx.config.billingPeriodEnd // empty' <<<"$billing")
  case "$period_type" in
    USAGE_PERIOD_TYPE_WEEKLY) limit_label=weekly ;;
    USAGE_PERIOD_TYPE_MONTHLY) limit_label=monthly ;;
    *) limit_label= ;;
  esac
  if [ -n "$pct" ]; then
    if [ -n "$limit_label" ]; then
      limit_str=$(printf '%s %.0f%% used' "$limit_label" "$pct")
    else
      limit_str=$(printf '%.0f%% used' "$pct")
    fi
    if [ -n "$period_end" ]; then
      epoch=$(iso_to_epoch "$period_end")
      if [ -n "$epoch" ]; then
        at=$(format_epoch "$epoch" '%-m/%-d %H:%M')
        if [ -n "$at" ]; then
          limit_str="$limit_str (resets $at)"
        fi
      fi
    fi
    parts+=("$(colorize "$LIMIT_COLOR" "$limit_str")")
  fi
fi

# The built-in cost item hides amounts under half a cent, and an absent cost means the ledger has no price yet.
if [ -n "$session_cost" ]; then
  show=$(awk -v c="$session_cost" 'BEGIN { print (c + 0 >= 0.005) ? 1 : 0 }')
  if [ "$show" = 1 ]; then
    parts+=("$(colorize "$META_COLOR" "$(printf '$%.2f session' "$session_cost")")")
  fi
fi

if [ -n "$model" ]; then
  if [ -n "$effort" ] && [[ " $model " != *" $effort "* ]]; then
    parts+=("$(colorize "$MODEL_COLOR" "$model $effort")")
  else
    parts+=("$(colorize "$MODEL_COLOR" "$model")")
  fi
fi

out=""
for p in "${parts[@]}"; do
  if [ -z "$out" ]; then out="$p"; else out="$out${SEPARATOR_COLOR} · ${RESET}$p"; fi
done
printf '%s' "$out"
