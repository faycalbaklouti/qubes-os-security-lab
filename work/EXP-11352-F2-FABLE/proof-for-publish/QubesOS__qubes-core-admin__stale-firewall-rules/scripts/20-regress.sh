#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/regress
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
T_ARM=$(now)
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0)"

qvm-shutdown --wait --force "$C1" "$C2" "$FW1" "$FW2" >/dev/null 2>&1 || true
qvm-start --skip-if-running "$UP"
qvm-start "$FW1"; qvm-start "$FW2"
qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"
qvm-prefs "$C2" netvm "$FW1"; set_open "$C2"
qvm-start "$C1"
IP=$(ipof "$C1")
sniff_start "$LOG/arrivals.log"
sleep 3

if [ -z "${R08_ONLY:-}" ]; then
check "R01 open rules, running qube: everything passes" "ok>0 b77>0 b78>0" "$(measure 3)"

set_strict_ip "$C1"; sleep 2
check "R02 rules tightened on a running qube (address rules)" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

qvm-shutdown --wait "$C1"; ev "R03: fw1 QubesDB for $IP after the qube stopped: $(qdbfw "$FW1" "$IP")"
qvm-start "$C1"; sleep 3
check "R03 restart with address rules" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

set_strict_host "$C1" fast.example.com; sleep 2
qvm-shutdown --wait "$C1"; qvm-start "$C1"; sleep 3
check "R04 restart with a hostname rule" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
chain "$FW1" > "$LOG/r04-fw1-chain.txt"

qr "$C1" 'systemd-run --on-active=1 poweroff' >/dev/null 2>&1
for _ in $(seq 1 120); do [ "$(state "$C1")" = Halted ] && break; sleep 0.5; done
ev "R05: state after poweroff from inside: $(state "$C1"); fw1 QubesDB: $(qdbfw "$FW1" "$IP")"
qvm-start "$C1"; sleep 3
check "R05 poweroff from inside the qube, then start" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

set_strict_ip "$C1"; sleep 2
VIF1=$(measure 2 | sed 's/.*vifs=\([^ ]*\).*/\1/')
qvm-prefs "$C1" netvm "$FW2"; sleep 3
R=$(measure 3); VIF2=$(echo "$R" | sed 's/.*vifs=\([^ ]*\).*/\1/')
check "R06a moved to fw2: allowed traffic flows, blocked does not" "ok>0 b77=0 b78=0 syn=0" "$R"
ev "R06a: uplink interface before the move $VIF1, after $VIF2; fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP")"
qvm-prefs "$C1" netvm ''; sleep 2
check "R06b netvm none: nothing arrives" "ok=0 b77=0 b78=0 syn=0" "$(measure 3)"
ev "R06b: fw2 QubesDB for $IP: $(qdbfw "$FW2" "$IP")"
qvm-prefs "$C1" netvm "$FW1"; sleep 3
check "R06c back on fw1" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

qvm-shutdown --wait --force "$FW1"; qvm-start "$FW1"; sleep 6
check "R07 net qube restarted under a running client" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

fi

T8=$(now)
for i in 1 2; do
    qvm-shutdown --wait --force "$C1" "$FW1"
    ev "R08 together $i: states $C1=$(state "$C1") $FW1=$(state "$FW1")"
    qvm-start "$FW1"; qvm-start "$C1"
done
for delay in 1 2 3 4 5 6; do
    qvm-shutdown --force "$FW1" >/dev/null 2>&1 &
    SPID=$!
    sleep "$delay"
    qvm-kill "$C1"
    wait "$SPID"
    for _ in $(seq 1 80); do [ "$(state "$FW1")" = Halted ] && [ "$(state "$C1")" = Halted ] && break; sleep 0.5; done
    ev "R08 client killed $delay s into the net qube's shutdown: states $C1=$(state "$C1") $FW1=$(state "$FW1")"
    qvm-start "$FW1"; qvm-start "$C1"
done
for delay in 2 3 4; do
    timeout 120 qvm-run --no-gui --pass-io --dispvm="$DVM" 'sleep 100' < /dev/null >/dev/null 2>&1 &
    DPID=$!
    DISP=
    for _ in $(seq 1 80); do
        DISP=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE | grep "|DispVM|$DVM|Running" | cut -d'|' -f1 | head -1)
        [ -n "$DISP" ] && break; sleep 0.5
    done
    sleep 6
    qvm-shutdown --force "$FW1" >/dev/null 2>&1 &
    SPID=$!
    sleep "$delay"
    [ -n "$DISP" ] && qvm-kill "$DISP"
    wait "$SPID"
    wait "$DPID" 2>/dev/null
    for _ in $(seq 1 80); do [ "$(state "$FW1")" = Halted ] && break; sleep 0.5; done
    sleep 3
    LEFT=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c "|DispVM|$DVM" || true)
    ev "R08 disposable $DISP killed $delay s into the net qube's shutdown: disposables left=$LEFT"
    qvm-shutdown --wait --force "$C1" >/dev/null 2>&1
    qvm-start "$FW1"; qvm-start "$C1"
done
sleep 3
J8=$(jscan "$T8")
LEFT8=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c "|DispVM|$DVM" || true)
check "R08 client or disposable stopped while its net qube shuts down, 11 rounds: qubesd journal clean, no disposable left" "errors=0 left=0" "errors=$J8 left=$LEFT8"
journalctl -u qubesd --since "@$T8" --no-pager -o short-iso | grep -B2 -A25 -E 'Traceback|never retrieved' | head -200 > "$LOG/r08-journal-excerpt.txt"
for q in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep "|DispVM|$DVM" | cut -d'|' -f1); do qvm-kill "$q" 2>/dev/null; qvm-remove -f "$q" 2>/dev/null; done
check "R08 network works afterwards" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

if [ -z "${R08_ONLY:-}" ]; then
T9=$(now)
OUT9=$(timeout 180 qvm-run --no-gui --pass-io --dispvm="$DVM" 'echo disposable-ran; ip -4 -o addr show eth0 | tr -s " " | cut -d" " -f4' < /dev/null 2>/dev/null | tr '\n' ' ')
sleep 4
LEFT=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c "|DispVM|$DVM" || true)
DIP=$(echo "$OUT9" | grep -o '10\.138\.[0-9]*\.[0-9]*' | head -1)
check "R09 disposable with this net qube runs and is removed afterwards" "left=0 errors=0" "left=$LEFT errors=$(jscan "$T9")"
ev "R09: output [$OUT9]; fw1 QubesDB for $DIP: $(qdbfw "$FW1" "$DIP")"

qvm-pause "$C1"
qvm-prefs "$C1" netvm "$FW2"; ev "R10: netvm changed while paused rc=$?; fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP")"
qvm-unpause "$C1"; sleep 5
check "R10 netvm changed while paused, then unpaused: traffic via the new net qube" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
ev "R10: netvm=$(qvm-prefs "$C1" netvm); fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP"); fw2: $(qdbfw "$FW2" "$IP")"

qvm-prefs --default "$C1" netvm; sleep 2
check "R11a netvm reset to the default (none on this host): nothing arrives" "ok=0 b77=0 b78=0 syn=0" "$(measure 3)"
qvm-prefs "$C1" netvm "$FW1"; sleep 3
check "R11b netvm set again" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

qr "$FW1" 'systemctl restart qubes-firewall; sleep 2; systemctl is-active qubes-firewall' > "$LOG/r13-restart.txt" 2>&1
sleep 2
check "R13 qubes-firewall restarted in the net qube" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
chain "$FW1" > "$LOG/r13-fw1-chain.txt"

qvm-shutdown --wait "$C1" "$C2"
qvm-prefs "$C1" ip 10.137.250.250; qvm-prefs "$C2" ip 10.137.250.250
set_open "$C2"; set_strict_ip "$C1"
qvm-start "$C2"; qr "$C2" 'systemd-run --unit=test-probe python3 -u /rw/config/probe.py' >/dev/null 2>&1; sleep 3
check "R12a two qubes with one manual address, used in turn: first one (open rules)" "ok>0 b77>0" "$(measure 3)"
qvm-shutdown --wait "$C2"; ev "R12: fw1 QubesDB for the shared address after the first qube stopped: $(qdbfw "$FW1" 10.137.250.250)"
qvm-start "$C1"; sleep 3
check "R12b second one (strict rules)" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
qvm-start "$C2"; qr "$C2" 'systemd-run --unit=test-probe python3 -u /rw/config/probe.py' >/dev/null 2>&1; sleep 3
ev "R12c (both running at once, not supported): $(measure 3)"
qvm-shutdown --wait "$C1"; sleep 2
ev "R12d (the strict one stopped while the open one keeps running): $(measure 3); fw1 QubesDB: $(qdbfw "$FW1" 10.137.250.250)"
qvm-shutdown --wait "$C2"
qvm-prefs --default "$C1" ip; qvm-prefs --default "$C2" ip
qvm-start "$C1"; set_open "$C1"

fi

sniff_stop
ev "qubesd journal lines with a traceback or QubesDB error during this run: $(jscan "$T_ARM")"
journalctl -u qubesd --since "@$T_ARM" --no-pager -o short-iso > "$LOG/qubesd-journal.txt" 2>&1
ev "pkg=$(rpm -q qubes-core-dom0)"
grep -E ' (PASS|FAIL) ' "$EV" | cut -d' ' -f3- | tee "$LOG/results.txt"
echo "REGRESS-DONE $ARM pass=$(grep -c ' PASS ' "$EV") fail=$(grep -c ' FAIL ' "$EV")"
