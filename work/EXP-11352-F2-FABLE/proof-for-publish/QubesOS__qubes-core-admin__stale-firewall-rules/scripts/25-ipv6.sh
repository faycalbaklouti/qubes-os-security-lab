#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/ipv6
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
T_ARM=$(now)
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0)"
set6() {
    qvm-firewall "$1" reset
    qvm-firewall "$1" add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
    qvm-firewall "$1" add --before 1 accept dsthost=2001:db8::10/128 proto=udp dstports=9999
    qvm-firewall "$1" del --rule-no 2
    qvm-firewall "$1" add drop
}
run() {
    local name=$1
    qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"; sleep 3
    ev "$name: on fw1 with open rules: $(measure 2); ip6=$(qvm-prefs "$C1" ip6)"
    IP6=$(qvm-prefs "$C1" ip6)
    qvm-prefs "$C1" netvm "$FW2"
    set6 "$C1"
    ev "$name: waiting until fw2 is strict: $(wait_strict)"
    ev "$name: on fw2 with strict rules: $(measure 2); ip6 there=$(qvm-prefs "$C1" ip6)"
    ev "$name: fw1 QubesDB for $IP while away: $(qdbfw "$FW1" "$IP"); for $IP6: $(qdbfw "$FW1" "$IP6")"
    chain6 "$FW1" > "$LOG/$name-fw1-ip6-while-away.txt"
    flushdns "$FW1"
    ev "BEGIN $name"
    qvm-firewall "$C2" add --before 0 accept dsthost=busy.example.com proto=udp dstports=9999
    qvm-prefs "$C1" netvm "$FW1"; ev "$name: back to fw1 rc=$?"
    sleep 1; chain6 "$FW1" > "$LOG/$name-fw1-ip6-during.txt"
    sleep 9; chain6 "$FW1" > "$LOG/$name-fw1-ip6-after.txt"
    ev "END $name"
    set_open "$C2"; sleep 1
}
qvm-shutdown --wait --force "$C1" "$C2" "$FW1" "$FW2" "$UP" >/dev/null 2>&1 || true
qvm-features "$UP" ipv6 1
qvm-features --unset "$FW2" ipv6 2>/dev/null
qvm-start "$UP"
UPIP=$(ipof "$UP")
qr "$UP" "
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 udp dport 53 accept
nft flush chain ip qubes dnat-dns
nft add rule ip qubes dnat-dns ip daddr 10.139.1.1 udp dport 53 dnat to $UPIP
nft add rule ip qubes dnat-dns ip daddr 10.139.1.2 udp dport 53 dnat to $UPIP
systemd-run --unit=test-dns python3 -u /rw/config/dnsd.py; sleep 1; systemctl is-active test-dns
" > "$LOG/up-dns.txt" 2>&1
qvm-start "$FW1"; qvm-start "$FW2"
qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"; qvm-prefs "$C2" netvm "$FW1"; set_open "$C2"
qvm-start "$C1"; qvm-start "$C2"
IP=$(ipof "$C1")
sniff_start "$LOG/arrivals.log"
sleep 3
run V1-both-net-qubes-ipv6

qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"
qvm-shutdown --wait --force "$FW2"
qvm-features "$FW2" ipv6 ''
qvm-start "$FW2"
run V2-second-net-qube-without-ipv6

sniff_stop
qvm-shutdown --wait --force "$C1" "$C2" "$FW1" "$FW2" "$UP" >/dev/null 2>&1 || true
qvm-features --unset "$UP" ipv6
qvm-features --unset "$FW2" ipv6
ev "qubesd journal lines with a traceback or QubesDB error during this run: $(jscan "$T_ARM")"
python3 "$D/count.py" scenarios "$LOG/arrivals.log" "$EV" | tee "$LOG/counts.txt"
qvm-start "$UP"
qr "$UP" "
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 udp dport 53 accept
nft flush chain ip qubes dnat-dns
nft add rule ip qubes dnat-dns ip daddr 10.139.1.1 udp dport 53 dnat to $UPIP
nft add rule ip qubes dnat-dns ip daddr 10.139.1.2 udp dport 53 dnat to $UPIP
systemd-run --unit=test-dns python3 -u /rw/config/dnsd.py; sleep 1; systemctl is-active test-dns
" >> "$LOG/up-dns.txt" 2>&1
echo "IPV6-DONE $ARM"
