#!/bin/bash
# Behavioural leak test for Rudd-O/qubes-vpn on a netns model of a Qubes 4.3
# ProxyVM. Runs the project's own qubes-vpn-forwarding and
# qubes-vpn-interface-control scripts (from <srcdir>), feeds the up/down script
# the environment OpenVPN would pass, and counts cleartext packets on eth0.
# Usage: test_ruddo.sh <srcdir> <label> <logdir> [ipv6=1|0]
set -eu
SRC=$1 LBL=$2 D=$3 V6=${4:-1}
H=$(cd "$(dirname "$0")/.." && pwd)
NFT=${NFT:-$H/qubes-nft}
P=r$$
W=$(mktemp -d "$D/w-$LBL.XXXX")
mkdir -p "$W/sbin" "$W/bin" "$W/run"
for t in ip iptables ip6tables iptables-save sysctl; do ln -s "$(command -v $t)" "$W/sbin/$t"; done
ln -s "$(command -v env)" "$W/bin/env"
cat > "$W/bin/qubesdb-read" <<'EOF'
#!/bin/sh
case "$1" in
  /qubes-netvm-gateway|/qubes-netvm-primary-dns) echo 10.139.1.1 ;;
  /qubes-netvm-secondary-dns) echo 10.139.1.2 ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$W/bin/qubesdb-read"
for f in qubes-vpn-forwarding qubes-vpn-interface-control; do
    sed -e "s|@SBINDIR@|$W/sbin|g" -e "s|@BINDIR@|$W/bin|g" -e "s|@VPNRUNDIR@|$W/run|g" \
        "$SRC/src/usr/sbin/$f.in" > "$W/sbin/$f"
    chmod +x "$W/sbin/$f"
done
x() { ip netns exec "$@"; }
upenv() {
cat <<EOF
script_type=$1
ifconfig_local=10.8.0.2
ifconfig_remote=10.8.0.1
route_vpn_gateway=10.8.0.1
link_mtu=1500
foreign_option_1=dhcp-option DNS 10.8.0.1
EOF
}
bash "$H/common/topo.sh" down $P
trap 'bash "$H/common/topo.sh" down $P' EXIT
bash "$H/common/topo.sh" up $P "$NFT" "$V6"
echo "=== Rudd-O/qubes-vpn $LBL src=$(git -C "$SRC" rev-parse --short=12 HEAD) ipv6=$V6 kernel=$(uname -r) $(iptables -V) nft=$(nft -v)"
echo "--- boot: qubes-vpn-forwarding on (VPN not started yet)"
x ${P}vpn "$W/sbin/qubes-vpn-forwarding" on && echo "    forwarding on rc=0" || echo "    forwarding on rc=$?"
bash "$H/common/probe.sh" $P "$LBL-1-boot" "$D" "$V6"
echo "--- vpn up: qubes-vpn-interface-control tun0 ... init (script_type=up)"
upenv up | x ${P}vpn "$W/sbin/qubes-vpn-interface-control" tun0 1500 1500 10.8.0.2 10.8.0.1 init >/dev/null 2>&1 \
    && echo "    up rc=0" || echo "    up rc=$?"
echo "    table78 v4: $(x ${P}vpn ip route show table 78 | tr '\n' ';')"
echo "    table78 v6: $(x ${P}vpn ip -6 route show table 78 2>/dev/null | tr '\n' ';')"
bash "$H/common/probe.sh" $P "$LBL-2-vpn-up" "$D" "$V6"
echo "--- vpn down (script_type=down)"
upenv down | x ${P}vpn "$W/sbin/qubes-vpn-interface-control" tun0 1500 1500 10.8.0.2 10.8.0.1 init >/dev/null 2>&1 \
    && echo "    down rc=0" || echo "    down rc=$?"
x ${P}vpn ip link set tun0 down
bash "$H/common/probe.sh" $P "$LBL-3-vpn-down" "$D" "$V6"
echo "--- qubes-vpn-forwarding off"
x ${P}vpn "$W/sbin/qubes-vpn-forwarding" off && echo "    forwarding off rc=0" || echo "    forwarding off rc=$?"
echo "    ip rule v4 fwmark rules left: $(x ${P}vpn ip rule | grep -c 0x78 || true), v6: $(x ${P}vpn ip -6 rule | grep -c 0x78 || true)"
rm -rf "$W"
