#!/usr/bin/env bash
# Default-deny egress firewall with an allowlist, modeled on Anthropic's
# reference devcontainer init-firewall.sh. Runs as ROOT at container start
# (before dropping to the node user); requires cap_add NET_ADMIN + NET_RAW.
# Re-running is safe (idempotent: flushes first).
#
# YOU SHOULD NOT NEED TO EDIT THIS FILE. Add hosts to allow-domains.txt.
#
# What stays reachable:
#   - loopback (your own dev servers on localhost)
#   - the compose bridge subnet (sidecars, reached by hostname)
#   - DNS (port 53) — without it nothing resolves
#   - the allowlisted domains / CIDR ranges
# Everything else outbound is DROPped.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Strip comments + blank lines from a list file.
read_list() {
  [ -f "$1" ] || return 0
  sed -e 's/#.*//' -e 's/[[:space:]]//g' "$1" | grep -v '^$' || true
}

# Flush ONLY the filter table. Do NOT touch nat/mangle — Docker's embedded DNS
# resolver (127.0.0.11) depends on its nat rules; flushing them breaks all name
# resolution inside the container.
echo "[firewall] flushing filter table"
iptables -F
iptables -X 2>/dev/null || true
ipset destroy allowed-domains 2>/dev/null || true

ipset create allowed-domains hash:net

# --- baseline ACCEPTs (must precede the default DROP) ---------------------
# Loopback: the whole localhost dev loop + Docker's embedded DNS (127.0.0.11).
iptables -A INPUT  -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT

# Replies to connections we initiated.
iptables -A INPUT  -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# DNS resolution (both transports).
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
iptables -A OUTPUT -p tcp --dport 53 -j ACCEPT

# Compose bridge subnet — reaches the sidecars by hostname. Derived from this
# container's own route.
DOCKER_SUBNET="$(ip route show dev eth0 | grep -v '^default' | awk '{print $1}' | head -1)"
if [ -n "${DOCKER_SUBNET:-}" ]; then
  echo "[firewall] allowing compose subnet ${DOCKER_SUBNET}"
  iptables -A INPUT  -s "${DOCKER_SUBNET}" -j ACCEPT
  iptables -A OUTPUT -d "${DOCKER_SUBNET}" -j ACCEPT
else
  echo "[firewall] WARNING: could not detect eth0 subnet — sidecars may be unreachable" >&2
fi

# --- the allowlist --------------------------------------------------------
# A line is either a raw IP/CIDR (added as-is) or a hostname (resolved now).
#
# Hostname resolution is a POINT-IN-TIME snapshot. Hosts behind a rotating CDN
# will go stale mid-session and start timing out; re-run this script (it is
# idempotent) or put the provider's CIDR block in the list instead.
while read -r entry; do
  if [[ "${entry}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(/[0-9]+)?$ ]]; then
    ipset add allowed-domains "${entry}" 2>/dev/null || true
    echo "[firewall]   ${entry}"
    continue
  fi
  ips="$(dig +short A "${entry}" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true)"
  if [ -z "${ips}" ]; then
    echo "[firewall] WARNING: no A record for ${entry}" >&2
    continue
  fi
  for ip in ${ips}; do
    ipset add allowed-domains "${ip}" 2>/dev/null || true
    echo "[firewall]   ${entry} -> ${ip}"
  done
done < <(read_list "$HERE/allow-domains.txt")

# Allow outbound to any allowlisted IP.
iptables -A OUTPUT -m set --match-set allowed-domains dst -j ACCEPT

# --- default-deny ---------------------------------------------------------
iptables -P INPUT   DROP
iptables -P FORWARD DROP
iptables -P OUTPUT  DROP

echo "[firewall] default-deny egress active; allowlist applied"
