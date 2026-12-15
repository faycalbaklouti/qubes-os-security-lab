#!/bin/bash
# Cases added after the round-2 review: a netvm change while paused with a
# hostname rule (R15), a net qube with a running client stopped while its own
# net qube shuts down (R16), and clients or disposables stopped 0.2 to 1.0 s
# into their net qube's shutdown (R08b). Counts qubesd's "Cannot remove
# firewall rules" warnings, which only the patched package can log.
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/regress3
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
T_ARM=$(now)
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0)"
wait_halted() { for _ in $(seq 1 160); do [ "$(state "$1")" = Halted ] && return 0; sleep 0.25; done; return 1; }
warns() { journalctl -u qubesd --since "@$1" --no-pager -o cat 2>/dev/null | grep -c 'Cannot remove firewall rules' || true; }
up_dns() {
    local upip
    upip=$(ipof "$UP")
    qr "$UP" "
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 udp dport 53 accept
nft flush chain ip qubes dnat-dns
nft add rule ip qubes dnat-dns ip daddr 10.139.1.1 udp dport 53 dnat to $upip
nft add rule ip qubes dnat-dns ip daddr 10.139.1.2 udp dport 53 dnat to $upip
systemctl is-active test-dns >/dev/null 2>&1 || systemd-run --unit=test-dns python3 -u /rw/config/dnsd.py; sleep 1; systemctl is-active test-dns
" >> "$LOG/up-dns.txt" 2>&1
}

qvm-shutdown --wait --force "$C1" "$C2" >/dev/null 2>&1 || true
qvm-start --skip-if-running "$UP"; qvm-start --skip-if-running "$FW1"; qvm-start --skip-if-running "$FW2"
up_dns
qvm-prefs "$C1" netvm "$FW1"; qvm-prefs "$C2" netvm "$FW1"
set_strict_host "$C1" fast.example.com; set_open "$C2"
qvm-start "$C1"
IP=$(ipof "$C1")
sniff_start "$LOG/arrivals.log"
sleep 3
check "R15a baseline: hostname rules on fw1" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
qvm-pause "$C1"
qvm-prefs "$C1" netvm "$FW2"; ev "R15: netvm changed while paused rc=$?"
ev "R15: while paused, fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP"); fw2: $(qdbfw "$FW2" "$IP")"
flushdns "$FW2"
qvm-unpause "$C1"; sleep 5
check "R15b hostname rules, netvm changed while paused, then unpaused: traffic via fw2" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
ev "R15: netvm=$(qvm-prefs "$C1" netvm); fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP"); fw2: $(qdbfw "$FW2" "$IP"); chain on fw2: [$(chainsum "$FW2" "$IP")]"
qvm-prefs "$C1" netvm "$FW1"; sleep 3
check "R15c back on fw1" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
sniff_stop

T8=$(now)
for delay in 0.2 0.4 0.6 0.8 1.0; do
    T=$(now)
    qvm-shutdown --force "$FW1" >/dev/null 2>&1 &
    SPID=$!
    sleep "$delay"
    qvm-kill "$C1"
    wait "$SPID"
    wait_halted "$FW1"; wait_halted "$C1"
    ev "R08b client killed $delay s into the net qube's shutdown: states $C1=$(state "$C1") $FW1=$(state "$FW1") warnings=$(warns "$T") errors=$(jscan "$T")"
    qvm-start "$FW1"; qvm-start "$C1"
done
for delay in 0.5 1.0; do
    timeout 120 qvm-run --no-gui --pass-io --dispvm="$DVM" 'sleep 100' < /dev/null >/dev/null 2>&1 &
    DPID=$!
    DISP=
    for _ in $(seq 1 80); do
        DISP=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE | grep "|DispVM|$DVM|Running" | cut -d'|' -f1 | head -1)
        [ -n "$DISP" ] && break; sleep 0.5
    done
    sleep 6
    T=$(now)
    qvm-shutdown --force "$FW1" >/dev/null 2>&1 &
    SPID=$!
    sleep "$delay"
    [ -n "$DISP" ] && qvm-kill "$DISP"
    wait "$SPID"
    wait "$DPID" 2>/dev/null
    wait_halted "$FW1"
    sleep 4
    LEFT=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c "|DispVM|$DVM" || true)
    ev "R08b disposable $DISP killed $delay s into the net qube's shutdown: disposables left=$LEFT warnings=$(warns "$T") errors=$(jscan "$T")"
    qvm-shutdown --wait --force "$C1" >/dev/null 2>&1
    qvm-start "$FW1"; qvm-start "$C1"
done
sleep 3
LEFT8=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c "|DispVM|$DVM" || true)
check "R08b clients and disposables stopped 0.2 to 1.0 s into their net qube's shutdown: no traceback, no disposable left" "errors=0 left=0" "errors=$(jscan "$T8") left=$LEFT8"
ev "R08b: guard warnings logged by qubesd in these rounds: $(warns "$T8")"
for q in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep "|DispVM|$DVM" | cut -d'|' -f1); do qvm-kill "$q" 2>/dev/null; qvm-remove -f "$q" 2>/dev/null; done

T16=$(now)
for delay in 0.3 0.6 1.0; do
    T=$(now)
    qvm-shutdown --force "$UP" >/dev/null 2>&1 &
    SPID=$!
    sleep "$delay"
    qvm-shutdown --force "$FW1" >/dev/null 2>&1
    wait "$SPID"
    wait_halted "$UP"; wait_halted "$FW1"
    ev "R16 net qube with a running client stopped $delay s into its own net qube's shutdown: states $UP=$(state "$UP") $FW1=$(state "$FW1") $C1=$(state "$C1") warnings=$(warns "$T") errors=$(jscan "$T")"
    qvm-start "$UP"; up_dns
    qvm-start --skip-if-running "$FW2"; qvm-start "$FW1"
    qvm-start --skip-if-running "$C1"
    sleep 5
done
sniff_start "$LOG/arrivals-2.log"
sleep 3
check "R16 after it: client on the restarted net qubes, hostname rules apply" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
check "R16 no traceback in these rounds" "errors=0" "errors=$(jscan "$T16")"
ev "R16: guard warnings logged by qubesd in these rounds: $(warns "$T16")"
sniff_stop

qvm-start --skip-if-running "$C1"; set_open "$C1"
ev "qubesd journal lines with a traceback or QubesDB error during this run: $(jscan "$T_ARM")"
journalctl -u qubesd --since "@$T_ARM" --no-pager -o short-iso > "$LOG/qubesd-journal.txt" 2>&1
grep -B2 -A25 -E 'Traceback|never retrieved|Cannot remove firewall rules' "$LOG/qubesd-journal.txt" | head -200 > "$LOG/journal-excerpt.txt"
ev "pkg=$(rpm -q qubes-core-dom0)"
grep -E ' (PASS|FAIL) ' "$EV" | cut -d' ' -f3- | tee "$LOG/results.txt"
echo "REGRESS3-DONE $ARM pass=$(grep -c ' PASS ' "$EV") fail=$(grep -c ' FAIL ' "$EV")"
