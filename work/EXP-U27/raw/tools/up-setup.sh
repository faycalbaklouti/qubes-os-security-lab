#!/bin/sh
# EXP-U27 upstream qube: lab "internet" addresses, input accepts, WireGuard endpoint 192.0.2.51:51820
ip link add inet0 type dummy 2>/dev/null
ip link set inet0 up
for a in 198.51.100.77 203.0.113.10 192.0.2.51 192.0.2.53 192.0.2.99; do ip addr replace $a/32 dev inet0; done
ip -6 addr replace 2001:db8:77::77/128 dev inet0 2>/dev/null
if ! nft list chain ip qubes custom-input | grep -q 51820; then
  nft add rule ip qubes custom-input udp dport '{ 51820, 9999 }' accept
  nft add rule ip qubes custom-input iifname wg0 accept
fi
K=/rw/config/u27wg
mkdir -p $K; chmod 700 $K
if [ ! -f $K/server.key ]; then
  (umask 077; wg genkey > $K/server.key; wg genkey > $K/client.key)
  wg pubkey < $K/server.key > $K/server.pub; wg pubkey < $K/client.key > $K/client.pub
fi
ip link show wg0 >/dev/null 2>&1 || ip link add wg0 type wireguard
wg set wg0 listen-port 51820 private-key $K/server.key peer "$(cat $K/client.pub)" allowed-ips 10.66.0.0/24
ip addr replace 10.66.0.1/24 dev wg0
ip link set wg0 up
echo UPSETUP_OK
