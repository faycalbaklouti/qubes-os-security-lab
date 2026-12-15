#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/regress2
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
T_ARM=$(now)
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0)"
probe_on() { qr "$1" 'pgrep -f /rw/config/probe.py >/dev/null || systemd-run --unit=test-probe python3 -u /rw/config/probe.py' >/dev/null 2>&1; }
wait_halted() { for _ in $(seq 1 120); do [ "$(state "$1")" = Halted ] && return 0; sleep 0.25; done; return 1; }

qvm-shutdown --wait --force "$C1" "$C2" >/dev/null 2>&1 || true
qvm-start --skip-if-running "$UP"; qvm-start --skip-if-running "$FW1"; qvm-start --skip-if-running "$FW2"
qvm-prefs "$C1" netvm "$FW1"; qvm-prefs "$C2" netvm "$FW1"
set_strict_ip "$C1"; set_open "$C2"
qvm-start "$C1"
IP=$(ipof "$C1")
sniff_start "$LOG/arrivals.log"
sleep 3
check "S00 baseline: strict client on fw1" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

T=$(now)
qvm-shutdown --force "$FW1" >/dev/null 2>&1 &
SPID=$!
sleep 2
OUT=$(qvm-prefs "$C1" netvm "$FW2" 2>&1); RC=$?
wait "$SPID"
wait_halted "$FW1"
sleep 3
ev "S01 netvm changed while the old net qube shuts down: rc=$RC output=[$(echo "$OUT" | tr '\n' ' ' | cut -c1-200)] netvm now=$(qvm-prefs "$C1" netvm) qubesd errors=$(jscan "$T")"
ev "S01: traffic afterwards: $(measure 3)"
journalctl -u qubesd --since "@$T" --no-pager -o short-iso | grep -B2 -A22 -E 'Traceback|never retrieved|unhandled exception' | head -120 > "$LOG/s01-journal-excerpt.txt"
qvm-start "$FW1"
qvm-prefs "$C1" netvm "$FW2" 2>/dev/null; sleep 1
qvm-prefs "$C1" netvm "$FW1"; sleep 3
check "S01 after it: client back on the restarted net qube" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"

qvm-shutdown --wait "$C1"
qvm-prefs "$C1" ip 10.137.250.251; qvm-prefs "$C2" ip 10.137.250.251
qvm-start "$C2"; probe_on "$C2"; sleep 3
check "S02a shared address, old qube (open rules) alone" "ok>0 b77>0" "$(measure 3)"
qvm-start "$C1"; sleep 3
ev "S02b both running (overlap): $(measure 3)"
qvm-shutdown --wait "$C2"; sleep 2
ev "S02c: fw1 QubesDB for the shared address after the old qube stopped: $(qdbfw "$FW1" 10.137.250.251) chain: [$(chainsum "$FW1" 10.137.250.251)]"
check "S02c old qube stopped, new qube (strict rules) keeps working" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
qvm-shutdown --wait "$C1"

qvm-start "$C2"; probe_on "$C2"; sleep 3
T=$(now)
qr "$C2" 'systemd-run --on-active=1 poweroff' >/dev/null 2>&1
wait_halted "$C2"
qvm-start "$C1"; sleep 3
check "S03 shared address used in turn: first qube powers off from inside, second starts at once" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
ev "S03: fw1 QubesDB for the shared address: $(qdbfw "$FW1" 10.137.250.251); qubesd errors=$(jscan "$T")"
qvm-shutdown --wait "$C1"
qvm-prefs --default "$C1" ip; qvm-prefs --default "$C2" ip

qvm-features "$C1" net.fake-ip 192.168.1.128
qvm-features "$C1" net.fake-gateway 192.168.1.1
qvm-features "$C1" net.fake-netmask 255.255.255.0
qvm-start "$C1"; sleep 3
check "S04a qube with net.fake-ip: rules apply" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
qvm-shutdown --wait "$C1"; sleep 1
ev "S04: after it stopped, fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP")"
qvm-start "$C1"; sleep 3
check "S04b qube with net.fake-ip after a restart" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
qvm-shutdown --wait "$C1"
for f in net.fake-ip net.fake-gateway net.fake-netmask; do qvm-features --unset "$C1" "$f"; done

qvm-prefs "$C1" virt_mode hvm
T=$(now)
if qvm-start "$C1"; then
    sleep 5
    check "S05a HVM with a stubdomain interface: rules apply" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
    qvm-shutdown --wait "$C1"; sleep 1
    ev "S05: after it stopped, fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP")"
    qvm-start "$C1"; sleep 5
    check "S05b HVM after a restart" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
    qvm-shutdown --wait "$C1"
else
    ev "S05 HVM start failed"
fi
ev "S05: qubesd errors=$(jscan "$T")"
qvm-prefs --default "$C1" virt_mode

qvm-start --skip-if-running "$DVM"
qvm-run --no-gui --pass-io -u root "$DVM" 'cat > /rw/config/probe.py && chmod +x /rw/config/probe.py' < "$D/probe.py"
qvm-shutdown --wait "$DVM"
T=$(now)
T0=$(now)
timeout 120 qvm-run --no-gui --pass-io --dispvm="$DVM" 'timeout 4 python3 /rw/config/probe.py' < /dev/null >/dev/null 2>&1
check "S06a disposable (default rules): its traffic passes" "ok>0 b77>0" "$(win "$T0" "$(now)")"
# S06b: preloaded disposables of this template fail qubes.WaitForRunningSystem
# on this host with the stock package too (stock-before/regress2 journal), so
# the preload path is not run here; test_146_netvm_defer covers it.
ev "S06b not run: preloaded disposables of $DVM fail to start on this host (stock too)"
sleep 2
for q in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep "|DispVM|$DVM" | cut -d'|' -f1); do qvm-kill "$q" 2>/dev/null; sleep 1; qvm-remove -f "$q" 2>/dev/null; done
LEFT=$(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c "|DispVM|$DVM" || true)
check "S06c no disposable left, qubesd journal clean" "left=0 errors=0" "left=$LEFT errors=$(jscan "$T")"

qvm-start "$C1"; set_open "$C1"
sniff_stop
ev "qubesd journal lines with a traceback or QubesDB error during this run: $(jscan "$T_ARM")"
journalctl -u qubesd --since "@$T_ARM" --no-pager -o short-iso > "$LOG/qubesd-journal.txt" 2>&1
ev "pkg=$(rpm -q qubes-core-dom0)"
grep -E ' (PASS|FAIL) ' "$EV" | cut -d' ' -f3- | tee "$LOG/results.txt"
echo "REGRESS2-DONE $ARM pass=$(grep -c ' PASS ' "$EV") fail=$(grep -c ' FAIL ' "$EV")"
