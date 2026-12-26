ncpu=$(/usr/sbin/sysctl -n hw.ncpu)
cpu=$(/bin/ps -A -o %cpu= | /usr/bin/awk -v n="$ncpu" '{ s += $1 } END { printf "%d", s / n + 0.5 }')
mem=$(/usr/bin/memory_pressure | /usr/bin/awk '/free percentage/ { sub(/%/, "", $NF); print 100 - $NF }')
disk=$(/bin/df -P "$HOME" | /usr/bin/awk 'NR == 2 { sub(/%/, "", $5); print $5 }')
printf 'CPU %s%%  MEM %s%%  DISK %s%%\n' "$cpu" "$mem" "$disk"
