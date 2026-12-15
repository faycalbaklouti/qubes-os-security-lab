#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/f2
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
T_ARM=$(now)
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0) qubesd_since=$(systemctl show qubesd -p ActiveEnterTimestamp --value)"

qvm-shutdown --wait --force "$C1" "$C2" "$FW1" "$FW2" >/dev/null 2>&1 || true
qvm-start --skip-if-running "$UP"
qvm-start "$FW1"; qvm-start "$FW2"
qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"
qvm-prefs "$C2" netvm "$FW1"; set_open "$C2"
qvm-start "$C1"; qvm-start "$C2"
qr "$UP" 'systemctl is-active test-dns' > "$LOG/dns-active.txt" 2>&1
IP=$(ipof "$C1")
ev "client address $IP"
sniff_start "$LOG/arrivals.log"

qvm-prefs "$C1" netvm ''
set_strict_host "$C1" allow.example.com
flushdns "$FW2"
chain "$FW2" > "$LOG/f2-1-fw2-before.txt"
ev "F2-1: connect the client to fw2, which never saw its address (hostname rule, 2.5 s lookup)"
ev "BEGIN F2-1"
qvm-prefs "$C1" netvm "$FW2"; ev "F2-1: qvm-prefs rc=$?"
sleep 1; chain "$FW2" > "$LOG/f2-1-fw2-during.txt"; ev "F2-1: chain on fw2 1 s after connecting: [$(chainsum "$FW2" "$IP")]"
sleep 4; chain "$FW2" > "$LOG/f2-1-fw2-after.txt"; ev "F2-1: chain on fw2 5 s after connecting: [$(chainsum "$FW2" "$IP")]"
ev "END F2-1"

qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"; sleep 3
flushdns "$FW1"
chain "$FW1" > "$LOG/f2-2-fw1-open.txt"
ev "F2-2: move the client to fw2 and tighten it there (hostname accept + drop)"
qvm-prefs "$C1" netvm "$FW2"
set_strict_host "$C1" allow.example.com
ev "F2-2: on fw2 with strict rules: $(wait_strict)"
chain "$FW1" > "$LOG/f2-2-fw1-while-away.txt"
ev "F2-2: while away, fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP") chain on fw1: [$(chainsum "$FW1" "$IP")]"
ev "BEGIN F2-2"
qvm-prefs "$C1" netvm "$FW1"; ev "F2-2: qvm-prefs back to fw1 rc=$?"
sleep 1; chain "$FW1" > "$LOG/f2-2-fw1-during.txt"; ev "F2-2: chain on fw1 1 s after returning: [$(chainsum "$FW1" "$IP")]"
sleep 4; chain "$FW1" > "$LOG/f2-2-fw1-after.txt"; ev "F2-2: chain on fw1 5 s after returning: [$(chainsum "$FW1" "$IP")]"
ev "END F2-2"

set_open "$C1"; sleep 3
qvm-prefs "$C1" netvm "$FW2"
set_strict_ip "$C1"
ev "F2-3: on fw2 with strict rules: $(wait_strict)"
flushdns "$FW1"
ev "F2-3: while away, fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP") chain on fw1: [$(chainsum "$FW1" "$IP")]"
ev "F2-3: another client on fw1 gets a hostname rule (3 s lookup), then the first client returns with address-only rules"
ev "BEGIN F2-3"
qvm-firewall "$C2" add --before 0 accept dsthost=busy.example.com proto=udp dstports=9999
qvm-prefs "$C1" netvm "$FW1"; ev "F2-3: qvm-prefs back to fw1 rc=$?"
sleep 1; chain "$FW1" > "$LOG/f2-3-fw1-during.txt"; ev "F2-3: chain on fw1 1 s after returning: [$(chainsum "$FW1" "$IP")]"
sleep 5; chain "$FW1" > "$LOG/f2-3-fw1-after.txt"; ev "F2-3: chain on fw1 6 s after returning: [$(chainsum "$FW1" "$IP")]"
ev "END F2-3"
set_open "$C2"

set_open "$C1"; sleep 3
qvm-shutdown --wait "$C1"
set_strict_host "$C1" slowboot.example.com
sleep 2
flushdns "$FW1"
chain "$FW1" > "$LOG/f2-4-fw1-before.txt"
ev "F2-4: while halted, fw1 QubesDB for $IP: $(qdbfw "$FW1" "$IP") chain on fw1: [$(chainsum "$FW1" "$IP")]"
ev "F2-4: start the halted client (hostname rule, lookup answered after about 10 s)"
ev "BEGIN F2-4"
qvm-start "$C1"; ev "F2-4: qvm-start rc=$?"
sleep 1; chain "$FW1" > "$LOG/f2-4-fw1-during.txt"; ev "F2-4: chain on fw1 1 s after qvm-start returned: [$(chainsum "$FW1" "$IP")]"
sleep 9; chain "$FW1" > "$LOG/f2-4-fw1-after.txt"; ev "F2-4: chain on fw1 10 s after qvm-start returned: [$(chainsum "$FW1" "$IP")]"
ev "END F2-4"

set_open "$C1"; sleep 3
qvm-shutdown --wait "$C1"
OLD=$P-old; NEW=$P-new
for q in "$OLD" "$NEW"; do
    if qvm-check -q "$q" 2>/dev/null; then qvm-kill "$q" 2>/dev/null; qvm-remove -f "$q"; fi
done
qvm-create --class AppVM --template "$TPL" --label red "$OLD"
qvm-prefs "$OLD" netvm "$FW1"; qvm-prefs "$OLD" memory 500; qvm-prefs "$OLD" maxmem 0
OLD_ID="qid=$(qvm-prefs "$OLD" qid) ip=$(ipof "$OLD")"
OLDIP=$(ipof "$OLD")
qvm-start "$OLD"; sleep 4
ev "F2-5: first qube running with default rules, chain on fw1: [$(chainsum "$FW1" "$OLDIP")]"
qvm-shutdown --wait "$OLD"
qvm-remove -f "$OLD"
sleep 2
chain "$FW1" > "$LOG/f2-5-fw1-after-delete.txt"
qvm-create --class AppVM --template "$TPL" --label green "$NEW"
qvm-prefs "$NEW" memory 500; qvm-prefs "$NEW" maxmem 0
qvm-prefs "$NEW" netvm "$FW1"
NEWIP=$(ipof "$NEW")
ev "F2-5: deleted qube had $OLD_ID, new qube has qid=$(qvm-prefs "$NEW" qid) ip=$NEWIP"
ev "F2-5: after the deletion, fw1 QubesDB for $NEWIP: $(qdbfw "$FW1" "$NEWIP") chain on fw1: [$(chainsum "$FW1" "$NEWIP")]"
qvm-prefs "$NEW" netvm ''
qvm-start "$NEW"
qvm-run --no-gui --pass-io -u root "$NEW" 'cat > /rw/config/probe.py && chmod +x /rw/config/probe.py' < "$D/probe.py"
qr "$NEW" 'printf "#!/bin/sh\npython3 -u /rw/config/probe.py > /run/test-probe.log 2>&1 &\n" > /rw/config/rc.local; chmod +x /rw/config/rc.local'
qvm-shutdown --wait "$NEW"
set_strict_host "$NEW" allow.example.com
qvm-start "$NEW"
sleep 1
flushdns "$FW1"
ev "F2-5: connect the new qube, which never had open rules, to fw1 (hostname rule, 2.5 s lookup)"
ev "BEGIN F2-5"
qvm-prefs "$NEW" netvm "$FW1"; ev "F2-5: qvm-prefs rc=$?"
sleep 1; chain "$FW1" > "$LOG/f2-5-fw1-during.txt"; ev "F2-5: chain on fw1 1 s after connecting: [$(chainsum "$FW1" "$NEWIP")]"
sleep 4; chain "$FW1" > "$LOG/f2-5-fw1-after.txt"; ev "F2-5: chain on fw1 5 s after connecting: [$(chainsum "$FW1" "$NEWIP")]"
ev "END F2-5"
qvm-kill "$NEW" 2>/dev/null; qvm-remove -f "$NEW"

qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"; qvm-start "$C1"; sleep 4
flushdns "$FW1"
ev "L1: the worker on fw1 is busy with another client's hostname rule (3 s lookup) while the first client leaves, is tightened and returns"
qvm-firewall "$C2" add --before 0 accept dsthost=busy.example.com proto=udp dstports=9999
qvm-prefs "$C1" netvm "$FW2"
qvm-firewall "$C1" del --rule-no 0
ev "L1: on fw2 with no rule left (everything dropped): $(qvm-firewall --raw "$C1" list | wc -l) rules"
ev "BEGIN L1-leave-and-return-while-busy"
qvm-prefs "$C1" netvm "$FW1"; ev "L1: back on fw1 rc=$?"
sleep 1; ev "L1: chain on fw1 1 s after returning: [$(chainsum "$FW1" "$IP")]"
sleep 5; ev "L1: chain on fw1 6 s after returning: [$(chainsum "$FW1" "$IP")]"
ev "END L1-leave-and-return-while-busy"
set_open "$C2"; set_open "$C1"

sniff_stop
qr "$UP" 'journalctl -u test-dns --no-pager -o short-iso --since "-12min" | tail -80' > "$LOG/dns-journal.txt" 2>&1
ev "qubesd journal lines with a traceback or QubesDB error during this run: $(jscan "$T_ARM")"
journalctl -u qubesd --since "@$T_ARM" --no-pager -o short-iso > "$LOG/qubesd-journal.txt" 2>&1
ev "pkg=$(rpm -q qubes-core-dom0) qubesd_since=$(systemctl show qubesd -p ActiveEnterTimestamp --value)"
python3 "$D/count.py" scenarios "$LOG/arrivals.log" "$EV" | tee "$LOG/counts.txt"
echo "F2-DONE $ARM"
