#!/bin/bash
# Boot-window leak test for tasket/Qubes-vpn-support on a netns model of a
# Qubes 4.3 ProxyVM (pristine qubes-core-agent-linux nft rules, vif group 2,
# eth0 group 1). Replays the boot order of a VPN qube:
#   1. qubes-firewall runs /rw/config/qubes-firewall.d/90_tunnel-restrict
#      (= files-main/proxy-firewall-restrict)
#   2. ip_forward is on (Qubes network setup for a qube that provides network)
#   3. qubes-vpn-handler.service: ExecStartPre=qubes-vpn-setup --check-firewall,
#      and on failure ExecStopPost=qubes-vpn-setup --post-stop
# and counts cleartext packets from the client qube on eth0 at each step.
# MODE=nft-only hides iptables/ip6tables (exit 127 "not found", like a template
# without the iptables package); MODE=iptables-nft keeps the host iptables-nft.
# Usage: test_tasket_boot.sh <srcdir> <git-rev> <label> <logdir> <mode>
set -eu
SRC=$1 REV=$2 LBL=$3 D=$4 MODE=$5
H=$(cd "$(dirname "$0")/.." && pwd)
NFT=${NFT:-$H/qubes-nft}
P=t$$
W=$(mktemp -d "$D/w-$LBL.XXXX")
git -C "$SRC" archive "$REV" files-main | tar -x -C "$W"
chmod +x "$W/files-main/"*
printf '#!/bin/sh\necho "$(basename "$0"): not found" >&2\nexit 127\n' > "$W/notfound"
printf '#!/bin/sh\nexit 0\n' > "$W/noop"
chmod +x "$W/notfound" "$W/noop"
cp /etc/group "$W/group"; grep -q '^qvpn:' "$W/group" || echo 'qvpn:x:989:' >> "$W/group"
# run a command inside the vpn netns with the simulated template filesystem
inv() {
    ip netns exec ${P}vpn unshare -m bash -c '
        W=$1 MODE=$2; shift 2
        mount --bind "$W/noop" /usr/sbin/groupadd
        mount --bind "$W/group" /etc/group
        if [ "$MODE" = nft-only ]; then
            for t in iptables ip6tables; do mount --bind "$W/notfound" "$(readlink -f "$(command -v $t)")"; done
        fi
        exec "$@"' inv "$W" "$MODE" "$@"
}
x() { ip netns exec "$@"; }
bash "$H/common/topo.sh" down $P
trap 'bash "$H/common/topo.sh" down $P; rm -rf "$W"' EXIT
bash "$H/common/topo.sh" up $P "$NFT" 1
echo "=== tasket/Qubes-vpn-support $LBL rev=$(git -C "$SRC" rev-parse --short=12 "$REV") mode=$MODE kernel=$(uname -r) nft=$(nft -v)"
echo "    iptables in this run: $(inv sh -c 'iptables -V 2>&1; echo rc=$?' | tr '\n' ' ')"
echo "--- step 1: qubes-firewall runs 90_tunnel-restrict"
inv "$W/files-main/proxy-firewall-restrict" > "$D/$LBL.firewall.out" 2>&1 && rc=0 || rc=$?
echo "    90_tunnel-restrict rc=$rc; first errors:"; head -4 "$D/$LBL.firewall.out" | sed 's/^/      /'
echo "--- step 2: ip_forward=$(x ${P}vpn cat /proc/sys/net/ipv4/ip_forward) (set by Qubes for a qube providing network)"
bash "$H/common/probe.sh" $P "$LBL-1-before-handler" "$D" 1
echo "--- step 3: qubes-vpn-handler ExecStartPre=--check-firewall"
s=$(date +%s.%N)
inv "$W/files-main/qubes-vpn-setup" --check-firewall > "$D/$LBL.check.out" 2>&1 && rc=0 || rc=$?
e=$(date +%s.%N)
echo "    --check-firewall rc=$rc after $(awk "BEGIN{printf \"%.1f\", $e-$s}")s: $(tail -1 "$D/$LBL.check.out")"
if [ $rc -ne 0 ]; then
    inv "$W/files-main/qubes-vpn-setup" --post-stop > /dev/null 2>&1 || true
    echo "    ExecStopPost=--post-stop ran: ip_forward=$(x ${P}vpn cat /proc/sys/net/ipv4/ip_forward)"
fi
bash "$H/common/probe.sh" $P "$LBL-2-after-handler-check" "$D" 1
