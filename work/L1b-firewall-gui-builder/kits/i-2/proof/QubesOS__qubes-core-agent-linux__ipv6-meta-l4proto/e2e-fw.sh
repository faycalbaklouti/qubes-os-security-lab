#!/bin/bash
# End-to-end check of two qubes-firewall fixes on a real Qubes OS 4.3 dom0,
# throwaway qubes only:
#
#   e2e-l1b-cl (client) -> e2e-l1b-fw (net qube running qubes-firewall)
#                       -> e2e-l1b-up (stand-in uplink; counts what arrives)
#
# Everything e2e-l1b-fw forwards lands in e2e-l1b-up, where an nft counter in
# prerouting counts it by destination port. The firewall fixes are applied to
# e2e-l1b-fw's installed qubesagent/firewall.py; an AppVM's root volume is
# discarded at shutdown, so nothing outlives the qubes.
#
#   part A (qubes-issues#11352): stop / restart of qubes-firewall, stock vs fix
#   part B (IPv6 proto= rules vs an extension header), stock vs fix
set -u
UP=e2e-l1b-up FW=e2e-l1b-fw CL=e2e-l1b-cl
TPL=fedora-44-xfce
D4=198.51.100.77
D6=2001:db8:77::1

say() { printf '\n### %s\n' "$*"; }
inq() { local vm=$1; shift; qvm-run -q -p --no-gui -u root "$vm" "$*"; }
cnt() { inq "$UP" "nft list counter inet l1b $1" | sed -n 's/.*packets \([0-9]*\).*/\1/p'; }

cleanup() {
    for q in $CL $FW $UP; do qvm-kill "$q" >/dev/null 2>&1; done
    for q in $CL $FW $UP; do qvm-remove -f "$q" >/dev/null 2>&1; done
}
trap cleanup EXIT
cleanup

say "environment"
echo "host boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0 xen-runtime
uname -r
date -u

qvm-create -q -C AppVM -t "$TPL" -l red --prop netvm='' --prop provides_network=True \
    --prop memory=500 --prop maxmem=500 "$UP"
qvm-features "$UP" ipv6 1
qvm-create -q -C AppVM -t "$TPL" -l red --prop netvm="$UP" --prop provides_network=True \
    --prop memory=600 --prop maxmem=600 "$FW"
qvm-service "$FW" qubes-firewall on
qvm-features "$FW" ipv6 1
qvm-create -q -C AppVM -t "$TPL" -l red --prop netvm="$FW" \
    --prop memory=500 --prop maxmem=500 "$CL"
for q in $UP $FW $CL; do qvm-start -q "$q" || { echo "START FAILED $q"; exit 1; }; done

inq "$FW" 'rpm -q qubes-core-agent-networking nftables; uname -r'
FWPY=$(inq "$FW" 'python3 -c "import qubesagent.firewall as f; print(f.__file__)"')
echo "net qube firewall.py: $FWPY md5 $(inq "$FW" "md5sum $FWPY" | cut -d' ' -f1)"
echo "(upstream main 573c5c0 and release4.3 firewall.py md5: afb7ff8bb317bc5d9b07bda09a6d7b70)"
inq "$FW" "cp $FWPY /root/firewall.py.stock"
echo "client: $(qvm-prefs $CL ip) $(qvm-prefs $CL ip6)  net qube: $(qvm-prefs $FW ip) $(qvm-prefs $FW ip6)"

inq "$UP" 'nft -f -' <<'EOF'
table inet l1b {
  counter u4 {}
  counter u6plain {}
  counter u6ext {}
  chain pre {
    type filter hook prerouting priority -500; policy accept;
    iifname "vif*" udp dport 9998 counter name u4
    iifname "vif*" udp dport 9996 counter name u6plain
    iifname "vif*" udp dport 9997 counter name u6ext
  }
}
EOF
echo "\$ nft list table inet l1b  (in $UP)"; inq "$UP" 'nft list table inet l1b'

set_rules() { # $@: one qvm-firewall rule per argument
    qvm-firewall "$CL" reset >/dev/null
    qvm-firewall "$CL" del --rule-no 0 >/dev/null
    local r
    for r in "$@"; do eval qvm-firewall "$CL" add $r; done
    echo "\$ qvm-firewall $CL list"; qvm-firewall "$CL" list
    sleep 3
}

send4() { inq "$CL" "python3 -c 'import socket; socket.socket(socket.AF_INET, socket.SOCK_DGRAM).sendto(b\"x\", (\"$D4\", 9998))'"; }
probe4() {
    local b a; b=$(cnt u4); send4; sleep 1; a=$(cnt u4)
    printf 'RESULT %-52s UDP packets that got out: %s\n' "$1" $((a - b))
}

partA() { # $1 = label
    set_rules action=accept
    probe4 "[$1] rule accept, service running"
    set_rules action=drop
    probe4 "[$1] rule drop, service running"
    echo "\$ systemctl stop qubes-firewall  (in $FW)"; inq "$FW" 'systemctl stop qubes-firewall; systemctl is-active qubes-firewall'
    probe4 "[$1] rule drop, service stopped"
    echo "\$ nft list tables  (in $FW)"; inq "$FW" 'nft list tables'
    echo "\$ systemctl start qubes-firewall  (in $FW)"; inq "$FW" 'systemctl start qubes-firewall; systemctl is-active qubes-firewall'; sleep 3
    probe4 "[$1] rule drop, service started again"
    local b a p
    b=$(cnt u4)
    inq "$CL" "python3 -c '
import socket, time
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
end = time.time() + 12
while time.time() < end:
    s.sendto(b\"r\", (\"$D4\", 9998)); time.sleep(0.05)
'" &
    p=$!
    sleep 1
    for _ in 1 2 3 4 5; do inq "$FW" 'systemctl restart qubes-firewall'; sleep 1; done
    wait $p; sleep 1; a=$(cnt u4)
    printf 'RESULT %-52s UDP packets that got out: %s\n' "[$1] rule drop, 5 restarts during 12 s of probes" $((a - b))
    set_rules action=accept
    probe4 "[$1] rule accept again (normal use after restarts)"
    echo "\$ systemctl is-active qubes-firewall; journalctl -u qubes-firewall -p warning -b --no-pager | tail -5  (in $FW)"
    inq "$FW" 'systemctl is-active qubes-firewall; journalctl -u qubes-firewall -p warning -b --no-pager | tail -5'
}

if [ "${PART:-AB}" != B ]; then
say "A1: qubes-firewall stop/restart, stock firewall.py"
partA stock

say "A2: qubes-firewall stop/restart, with the fix"
inq "$FW" "python3 - $FWPY" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old_init = "        nft_init = (\n            'table {family} qubes-firewall {{\\n'\n"
new_init = ("        nft_init = (\n"
            "            'table {family} qubes-firewall {{}}\\n'\n"
            "            'delete table {family} qubes-firewall\\n'\n"
            "            'table {family} qubes-firewall {{\\n'\n")
old_clean = ("            'delete table ip qubes-firewall\\n'\n"
             "            'delete table ip6 qubes-firewall\\n'\n")
new_clean = ("            'flush chain ip qubes-firewall qubes-forward\\n'\n"
             "            'flush chain ip6 qubes-firewall qubes-forward\\n'\n")
assert s.count(old_init) == 1 and s.count(old_clean) == 1
open(p, 'w').write(s.replace(old_init, new_init).replace(old_clean, new_clean))
print("applied: init() replaces the tables in one transaction, cleanup() flushes qubes-forward")
PY
echo "\$ diff -u firewall.py.stock firewall.py  (in $FW)"
inq "$FW" "diff -u /root/firewall.py.stock $FWPY"
inq "$FW" 'systemctl restart qubes-firewall'; sleep 3
partA fix
fi

say "B: IPv6 drop proto=udp vs a Destination Options header"
inq "$FW" "cp /root/firewall.py.stock $FWPY; systemctl restart qubes-firewall"; sleep 3
echo "stock firewall.py restored: md5 $(inq "$FW" "md5sum $FWPY" | cut -d' ' -f1)"
echo "\$ ip -6 addr show dev eth0; ip -6 route  (in $CL)"; inq "$CL" 'ip -6 -br addr show dev eth0; ip -6 route'

send6() { inq "$CL" "python3 -c '
import socket
opt = bytes([0, 0, 1, 4, 0, 0, 0, 0])  # Destination Options header, one PadN option
s = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
s.sendto(b\"p\", (\"$D6\", 9996))
e = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
e.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
e.sendto(b\"e\", (\"$D6\", 9997))
'"; }
probe6() {
    local bp be ap ae; bp=$(cnt u6plain); be=$(cnt u6ext)
    send6; sleep 1; ap=$(cnt u6plain); ae=$(cnt u6ext)
    printf 'RESULT %-40s plain UDP got out: %s, UDP with Destination Options got out: %s\n' "$1" $((ap - bp)) $((ae - be))
}
partB() {
    set_rules action=accept
    probe6 "[$1] rule accept"
    set_rules "action=drop proto=udp" action=accept
    echo "\$ nft list table ip6 qubes-firewall | grep 'reject with'  (in $FW)"
    inq "$FW" "nft list table ip6 qubes-firewall | grep 'reject with'"
    echo "\$ nft --debug=netlink list table ip6 qubes-firewall | grep -B1 -A1 'cmp eq reg 1 0x00000011'  (in $FW)"
    inq "$FW" "nft --debug=netlink list table ip6 qubes-firewall 2>/dev/null | grep -B2 'cmp eq reg 1 0x00000011' | head -4"
    probe6 "[$1] rules drop proto=udp, accept"
}
partB stock
inq "$FW" "sed -i \"s/' ip6 nexthdr {}'/' meta l4proto {}'/\" $FWPY"
echo "\$ diff -u firewall.py.stock firewall.py  (in $FW)"
inq "$FW" "diff -u /root/firewall.py.stock $FWPY"
inq "$FW" 'systemctl restart qubes-firewall'; sleep 3
partB fix
say "done $(date -u)"
