#!/bin/bash
set -u
R44="<lanes>/qubeswave/trees/r44/qubes-core-agent-linux"
R43="<lanes>/qubeswave/trees/r43/qubes-core-agent-linux"
echo "=== [5.0] r44 vs r43 parity ==="
for f in network/setup-ip network/qubes-ipv6.nft network/qubes-iptables network/80-qubes.conf; do
  diff -u "$R43/$f" "$R44/$f" && echo "IDENTICAL: $f"
done
echo "=== [5A] Unmodified setup-ip configure_network_nm with empty ip6 ==="
unshare -Urm bash -c '
  set -e
  mount -t tmpfs tmpfs /tmp
  mount -t tmpfs tmpfs /etc 2>/dev/null || true
  mkdir -p /etc/NetworkManager/system-connections
  sed -n "1,179p" <lanes>/qubeswave/trees/r44/qubes-core-agent-linux/network/setup-ip | sed "s|/usr/lib/qubes/init/functions|<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/init/functions|" > /tmp/funcs.sh
  . /tmp/funcs.sh
  nmcli() { echo "NMCLI_CALLED: $*"; }
  ip() { echo "IP_CALLED: $*"; }
  qsvc() { return 1; }
  configure_network_nm "00:16:3e:5e:6c:00" "eth0" "10.137.0.5" "" "255.255.255.255" "128" "10.137.0.1" "" "10.139.1.1" "10.139.1.2" "false"
  cat /etc/NetworkManager/system-connections/*
'
echo "=== [5B] Unmodified qubes-iptables start with IPv6 disabled ==="
TMP=$(mktemp -d /tmp/lead05-XXXXXX)
cp "$R44/network/qubes-ipv4.nft" "$R44/network/qubes-ipv6.nft" "$R44/network/qubes-ipv6-disabled.nft" "$TMP/"
mkdir -p "$TMP/bin"
printf "#!/bin/sh\nexit 1\n" > "$TMP/bin/qubesdb-read"
printf "#!/bin/sh\necho NFT_LOADED: \$*\n" > "$TMP/bin/nft"
chmod +x "$TMP/bin/qubesdb-read" "$TMP/bin/nft"
sed -e "s|IPTABLES_DATA_DIR=/etc/qubes|IPTABLES_DATA_DIR=$TMP|" -e "s|/sbin/\$IPTABLES|$TMP/bin/nft|" "$R44/network/qubes-iptables" > "$TMP/qubes-iptables"
PATH="$TMP/bin:$PATH" bash "$TMP/qubes-iptables" start
rm -rf "$TMP"
echo "=== [5C] Live Linux netns ICMPv6 RA injection through real qubes-ipv6.nft ==="
unshare -Urn python3 <lanes>/QUBES-HARNESS-BATCH11/work/lead05_netns_ra.py
