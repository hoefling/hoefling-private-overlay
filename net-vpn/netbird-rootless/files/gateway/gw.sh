#!/bin/sh
# Runs inside NetBird's network namespace: host -> wg-host -> wt0
set -eu
ip link del wg-host 2>/dev/null || true
ip link add wg-host type wireguard
wg set wg-host listen-port 51821 private-key /run/secrets/nb-gw-key \
	peer "$HOST_PUBKEY" allowed-ips 10.213.77.2/32
ip addr add 10.213.77.1/30 dev wg-host
ip link set wg-host mtu 1280 up
nft -f - <<'NFT'
add table ip hostgw
delete table ip hostgw
table ip hostgw {
	chain forward {
		type filter hook forward priority filter; policy accept;
		iifname "wg-host" oifname != "wt0" drop
		oifname "wg-host" ct state != { established, related } drop
	}
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		ip saddr 10.213.77.2 oifname "wt0" masquerade
	}
}
NFT
exec sleep infinity
