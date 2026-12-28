iptables -N DOCKER-USER 2>/dev/null || true
iptables -D DOCKER-USER -i tailscale0 -m conntrack --ctstate NEW -j DROP 2>/dev/null || true
iptables -I DOCKER-USER -i tailscale0 -m conntrack --ctstate NEW -j DROP
