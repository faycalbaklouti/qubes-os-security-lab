#!/bin/bash
# Live check in the lab dom0, throwaway qubes only:
#   client l1b-cl -> net qube l1b-fw (runs qubes-firewall) -> sys-firewall
# Counts packets that leave l1b-fw's uplink (eth0) with an nft counter
# inside l1b-fw, for:
#   i-5: qubes-firewall stop / restart with stock and patched firewall.py
#   i-2: IPv6 "drop proto=udp" + Destination Options header, stock and patched
# l1b-fw's root volume is not persistent, so the edited firewall.py is gone
# after the qubes are removed at the end.
set -u
FW=l1b-fw CL=l1b-cl
TPL=$(qvm-prefs sys-firewall template 2>/dev/null)
case $TPL in *-dvm) TPL=$(qvm-prefs "$TPL" template) ;; esac
STOCK_MD5=afb7ff8bb317bc5d9b07bda09a6d7b70
I2_MD5=ebc205ec425be1a1c290581ca265f86b
D6=2001:db8:77::1

say() { printf '\n### %s\n' "$*"; }
fw() { qvm-run -q -p --no-gui -u root "$FW" "$1"; }
cl() { qvm-run -q -p --no-gui -u root "$CL" "$1"; }

cleanup() {
    qvm-kill "$CL" >/dev/null 2>&1; qvm-kill "$FW" >/dev/null 2>&1
    qvm-remove -f "$CL" >/dev/null 2>&1; qvm-remove -f "$FW" >/dev/null 2>&1
}
trap cleanup EXIT
cleanup

say "versions"
rpm -q qubes-core-dom0 xen-runtime | tr '\n' ' '; echo
echo "template: $TPL"

qvm-create -q -C AppVM -t "$TPL" -l red --prop netvm=sys-firewall \
    --prop provides_network=True --prop memory=600 --prop maxmem=600 --prop qrexec_timeout=1200 "$FW"
qvm-service "$FW" qubes-firewall on
qvm-features "$FW" ipv6 1
qvm-create -q -C AppVM -t "$TPL" -l red --prop netvm="$FW" \
    --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=1200 "$CL"
qvm-start -q "$FW" && qvm-start -q "$CL" || { echo "START FAILED"; exit 1; }
sleep 5
fw 'rpm -q qubes-core-agent-networking nftables; uname -r'
FWPY=$(fw 'python3 -c "import qubesagent.firewall as f; print(f.__file__)"')
echo "firewall.py: $FWPY md5 $(fw "md5sum $FWPY" | cut -d' ' -f1) (upstream main/release4.3: $STOCK_MD5)"
CLIP=$(qvm-prefs "$CL" ip)
echo "client ip: $CLIP ip6: $(qvm-prefs "$CL" ip6 2>/dev/null)"

# counters on everything leaving l1b-fw through its uplink
fw 'nft -f - <<EOF
table inet l1b {
  counter u4 {}
  counter u6plain {}
  counter u6ext {}
  chain post {
    type filter hook postrouting priority 300; policy accept;
    oifname "eth0" udp dport 9998 counter name u4
    oifname "eth0" udp dport 9996 counter name u6plain
    oifname "eth0" udp dport 9997 counter name u6ext
  }
}
EOF'
# IPv6: no uplink route in the lab, so send 2001:db8:77::/64 out of eth0
# to a static neighbor (the frame is dropped by sys-firewall)
fw "ip -6 route add $D6/128 dev eth0; ip -6 neigh replace $D6 lladdr fe:ff:ff:ff:ff:fe dev eth0 nud permanent"
cnt() { fw "nft list counter inet l1b $1" | sed -n 's/.*packets \([0-9]*\).*/\1/p'; }

send4() { cl 'python3 -c "import socket; socket.socket(socket.AF_INET, socket.SOCK_DGRAM).sendto(b\"x\", (\"198.51.100.77\", 9998))"'; }
probe4() {
    local b a; b=$(cnt u4); send4; sleep 1; a=$(cnt u4)
    printf '%-58s packets out of l1b-fw: %s\n' "$1" $((a - b))
}

set_rules() { # $1 = rule list for qvm-firewall add, separated by ;
    qvm-firewall "$CL" reset >/dev/null
    qvm-firewall "$CL" del --rule-no 0 >/dev/null
    local IFS=';' r
    for r in $1; do eval qvm-firewall "$CL" add action=$r; done
    sleep 3
}

run_i5() { # $1 = label
    set_rules "accept"
    probe4 "[$1] rule accept, service running (positive control)"
    set_rules "drop"
    probe4 "[$1] rule drop, service running"
    fw 'systemctl stop qubes-firewall'
    probe4 "[$1] rule drop, after systemctl stop qubes-firewall"
    fw 'systemctl start qubes-firewall'; sleep 3
    probe4 "[$1] rule drop, after start again"
    local b a; b=$(cnt u4)
    cl 'python3 -c "
import socket, time
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
end = time.time() + 12
while time.time() < end:
    s.sendto(b\"r\", (\"198.51.100.77\", 9998)); time.sleep(0.05)
"' &
    local p=$!
    sleep 1
    for i in 1 2 3 4 5; do fw 'systemctl restart qubes-firewall'; sleep 1; done
    wait $p; a=$(cnt u4)
    printf '%-58s packets out of l1b-fw: %s\n' "[$1] rule drop, 5 restarts during 12 s of 50 ms probes" $((a - b))
    fw 'systemctl is-active qubes-firewall; nft list chain ip qubes-firewall forward | grep -c "jump qubes-forward"'
}

say "i-5 stock firewall.py"
run_i5 stock

say "i-5 patched firewall.py (keep tables, flush qubes-forward on stop)"
fw "cp $FWPY /root/firewall.py.stock"
fw "python3 - $FWPY" <<'PY'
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
PY
echo "patched code only (comments differ from the PR): md5 $(fw "md5sum $FWPY" | cut -d' ' -f1)"
fw 'systemctl restart qubes-firewall'; sleep 3
run_i5 patched

say "i-2 IPv6 extension header vs drop proto=udp"
fw "cp /root/firewall.py.stock $FWPY"
echo "restored stock md5 $(fw "md5sum $FWPY" | cut -d' ' -f1)"
fw 'systemctl restart qubes-firewall'; sleep 3
echo "client: $(cl 'ip -6 -br addr show dev eth0; ip -6 route show default')"

send6() { cl "python3 -c '
import socket
opt = bytes([0, 0, 1, 4, 0, 0, 0, 0])
s = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
s.sendto(b\"p\", (\"$D6\", 9996))
e = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
e.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
e.sendto(b\"e\", (\"$D6\", 9997))
'"; }
probe6() {
    local bp be ap ae; bp=$(cnt u6plain); be=$(cnt u6ext)
    send6; sleep 1; ap=$(cnt u6plain); ae=$(cnt u6ext)
    printf '%-58s plain UDP out: %s, UDP with Destination Options out: %s\n' "$1" $((ap - bp)) $((ae - be))
}
run_i2() {
    set_rules "accept"
    probe6 "[$1] rule accept (positive control)"
    set_rules "drop proto=udp;accept"
    fw 'nft list table ip6 qubes-firewall | grep -E "nexthdr|l4proto|reject with" | grep -v "^\s*$"'
    probe6 "[$1] rules: drop proto=udp, accept"
}
run_i2 stock
fw "sed -i \"s/' ip6 nexthdr {}'/' meta l4proto {}'/\" $FWPY"
echo "patched md5 $(fw "md5sum $FWPY" | cut -d' ' -f1) (i-2 branch: $I2_MD5)"
fw 'systemctl restart qubes-firewall'; sleep 3
run_i2 patched
say "done"
