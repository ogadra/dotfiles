read -r _ u1 n1 s1 i1 w1 q1 r1 _ </proc/stat
sleep 1
read -r _ u2 n2 s2 i2 w2 q2 r2 _ </proc/stat
busy=$(((u2 + n2 + s2 + q2 + r2) - (u1 + n1 + s1 + q1 + r1)))
idle=$(((i2 + w2) - (i1 + w1)))
cpu=$((busy * 100 / (busy + idle)))
mem=$(@awk@ '/^MemTotal/ { t = $2 } /^MemAvailable/ { a = $2 } END { printf "%d", (t - a) * 100 / t }' /proc/meminfo)
disk=$(df -P "$HOME" | @awk@ 'NR == 2 { sub(/%/, "", $5); print $5 }')
printf 'CPU %s%%  MEM %s%%  DISK %s%%\n' "$cpu" "$mem" "$disk"
