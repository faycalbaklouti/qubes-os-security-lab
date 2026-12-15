P=e2e-f2f
D=/root/e2e/EXP-11352-F2-FABLE
UP=$P-up; FW1=$P-fw1; FW2=$P-fw2; C1=$P-c1; C2=$P-c2; DVM=$P-dvm; FWDEB=$P-fwdeb
TPL=fedora-44-xfce
EV=/dev/null
ARR=/dev/null

ev() { printf '%s %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"; }
now() { date +%s.%3N; }
qr() { local vm=$1; shift; timeout 90 qvm-run --no-gui --pass-io -u root "$vm" "$*" < /dev/null; }
state() { qvm-ls --raw-data --fields STATE "$1" 2>/dev/null | tr -d '\n'; }
ipof() { qvm-prefs "$1" ip; }
chain() { qr "$1" 'nft list table ip qubes-firewall' 2>&1; }
chain6() { qr "$1" 'nft list table ip6 qubes-firewall' 2>&1; }
chainsum() { chain "$1" | awk -v c="qbs-$(echo "$2" | tr '.:' '--')" '$1=="chain" && $2==c {f=1; next} f && /}/ {f=0} f {gsub(/^[ \t]+/,""); printf "%s; ", $0}'; }
qdbfw() { qubesdb-multiread -d "$1" "/qubes-firewall/$2/" 2>&1 | sort | tr '\n' ';'; }
flushdns() { qr "$1" 'resolvectl flush-caches 2>/dev/null || true' >/dev/null 2>&1 || true; }

set_open() { qvm-firewall "$1" reset; }
set_strict_ip() {
    qvm-firewall "$1" reset
    qvm-firewall "$1" add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
    qvm-firewall "$1" del --rule-no 1
    qvm-firewall "$1" add drop
}
set_strict_host() {
    qvm-firewall "$1" reset
    qvm-firewall "$1" add --before 0 accept "dsthost=$2" proto=udp dstports=9999
    qvm-firewall "$1" del --rule-no 1
    qvm-firewall "$1" add drop
}

sniff_start() {
    ARR=$1
    : > "$ARR"
    qr "$UP" 'pkill -f /rw/config/sniff.py 2>/dev/null; true' >/dev/null 2>&1 || true
    qvm-run --no-gui --pass-io -u root "$UP" 'python3 -u /rw/config/sniff.py' < /dev/null 2>/dev/null | python3 -u "$D/stamp.py" > "$ARR" &
    SNIFF_PID=$!
    for _ in $(seq 1 50); do grep -q ' start ' "$ARR" 2>/dev/null && break; sleep 0.2; done
    ev "observer started"
}
sniff_stop() {
    qr "$UP" 'pkill -f /rw/config/sniff.py 2>/dev/null; true' >/dev/null 2>&1 || true
    kill "$SNIFF_PID" 2>/dev/null || true
    wait "$SNIFF_PID" 2>/dev/null || true
}
win() { python3 "$D/count.py" window "$ARR" "$1" "$2"; }
measure() { local t0; t0=$(now); sleep "$1"; win "$t0" "$(now)"; }
wait_strict() {
    local w
    for _ in $(seq 1 20); do
        w=$(measure 1)
        python3 "$D/count.py" expect "ok>0 b77=0 b78=0 syn=0" "$w" && { echo "$w"; return 0; }
    done
    echo "still not strict after 20 s: $w"
    return 1
}
check() {
    local name=$1 want=$2 got=$3
    if python3 "$D/count.py" expect "$want" "$got"; then ev "PASS $name: $got"; else ev "FAIL $name: wanted [$want], got [$got]"; fi
}
jscan() {
    journalctl -u qubesd --since "@$1" --no-pager -o short-iso 2>/dev/null | grep -E 'Traceback|unhandled exception|exception was never retrieved|qubesdb.Error|Connection reset' | grep -v 'admin.vm.device' | wc -l
}
