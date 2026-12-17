#!/bin/bash
# dom0 (testhost): normal-use checks for the kernel caller runs.
# usage: regression.sh KERNEL LOGDIR
set -u
K=$1 LOG=$2
SRC=caller DST=peer NET=netqube
mkdir -p "$LOG"
exec > "$LOG/regression.log" 2>&1
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
qvm-check -q "$NET" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red "$NET"
qvm-prefs "$NET" provides_network True
qvm-prefs "$NET" netvm ''
qvm-prefs "$NET" memory 600
qvm-prefs "$NET" maxmem 0
qvm-prefs "$NET" include_in_backups False
grep -q 'qubes.Filecopy.*caller' /etc/qubes/policy.d/30-gnttab-test.policy ||
    echo 'qubes.Filecopy  *  caller  peer  allow' >> /etc/qubes/policy.d/30-gnttab-test.policy
qvm-shutdown --wait --timeout 60 "$SRC" 2>/dev/null
qvm-prefs "$SRC" kernel "$K"
qvm-prefs "$SRC" netvm "$NET"

echo "== 1. qube start"
qvm-start --skip-if-running "$NET"
qvm-start --skip-if-running "$DST"
qvm-start "$SRC" && echo "start ok"
qvm-run -q -u root -p "$SRC" 'uname -r; systemctl is-system-running; /rw/gnttab-test/counters.sh arm'

echo "== 2. qrexec calls"
qvm-run -q -u root -p "$SRC" 'ok=0; for i in $(seq 100); do [ "$(echo x | qrexec-client-vm peer test.GnttabEcho)" = ok ] && ok=$((ok+1)); done; echo "vm-to-vm calls ok $ok/100"'
ok=0; for i in $(seq 20); do [ "$(qvm-run -q -p "$SRC" 'echo ok')" = ok ] && ok=$((ok+1)); done; echo "dom0-to-vm calls ok $ok/20"

echo "== 3. file copy"
qvm-run -q -p "$DST" 'rm -rf ~/QubesIncoming/caller'
qvm-run -q -p "$SRC" 'head -c 64M /dev/urandom > /tmp/blob && sha256sum /tmp/blob && qvm-copy-to-vm peer /tmp/blob && echo copy rc=$?'
qvm-run -q -p "$DST" 'sha256sum ~/QubesIncoming/caller/blob'

echo "== 4. network through the net qube"
GW=$(qvm-prefs "$SRC" visible_gateway)
echo "gateway $GW"
qvm-run -q -u root -p "$SRC" "ping -c 50 -i 0.05 -s 1400 $GW | tail -n 2"

echo "== 5. net qube restart during an active connection"
qvm-run -q -u root -p "$SRC" "(nohup ping -i 0.2 -w 90 $GW > /tmp/ping-during-restart.txt 2>&1 < /dev/null &)"
sleep 5
qvm-kill "$NET"
sleep 3
qvm-start "$NET"
sleep 20
qvm-run -q -u root -p "$SRC" "ip -br addr show eth0; ping -c 20 -i 0.2 $GW | tail -n 2"
qvm-run -q -u root -p "$SRC" 'sleep 65; tail -n 3 /tmp/ping-during-restart.txt'

echo "== 6. deferred grants are released"
qvm-run -q -u root -p "$SRC" 'echo "file drivers/xen/grant-table.c +p" > /proc/dynamic_debug/control; dmesg -C; TARGET=peer /rw/gnttab-test/load.sh kill 5 1; sleep 3; echo "file drivers/xen/grant-table.c -p" > /proc/dynamic_debug/control; echo "deferring lines $(dmesg | grep -c "deferring g.e.") freeing lines $(dmesg | grep -c "freeing g.e.") still-pending lines $(dmesg | grep -c "still pending")"; dmesg | grep "freeing g.e." | tail -n 1; dmesg | grep "Freed" | tail -n 1'

echo "== 7. windows open and close (GUI agent grants)"
exec 8>/root/e2e/LOCK.display
if flock -w 300 8; then
    sudo -u user DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority setsid qubes-guid -N "$SRC" -c 0xcc0000 -l 1 -q -d "$(xl domid "$SRC")" > "$LOG/guid.log" 2>&1 < /dev/null &
    GUID=$!
    qvm-run -q -u root -p "$SRC" 'for i in $(seq 60); do [ -e /tmp/.X11-unix/X0 ] && break; sleep 1; done; ls -la /tmp/.X11-unix/'
    sleep 5
    qvm-run -q -u root -p "$SRC" 'echo "file drivers/xen/grant-table.c +p" > /proc/dynamic_debug/control; dmesg -C'
    ok=0
    for i in $(seq 10); do
        timeout 60 qvm-run -q --gui -p "$SRC" 'xfce4-terminal --disable-server --command "sleep 2"' && ok=$((ok + 1))
    done
    echo "windows opened and closed: $ok/10"
    sleep 3
    qvm-run -q -u root -p "$SRC" 'echo "file drivers/xen/grant-table.c -p" > /proc/dynamic_debug/control; echo "deferring lines $(dmesg | grep -c "deferring g.e.") freeing lines $(dmesg | grep -c "freeing g.e.")"; dmesg | grep "freeing g.e." | tail -n 1'
    kill "$GUID" 2>/dev/null
    pkill -f "qubes-guid -N $SRC " 2>/dev/null
    flock -u 8
else
    echo "display lock busy, window check skipped"
fi
exec 8>&-

echo "== counters"
qvm-run -q -u root -p "$SRC" '/rw/gnttab-test/counters.sh show; dmesg | grep -E "WARNING|BUG|Oops" | head -n 5'
qvm-prefs "$SRC" netvm ''
echo "end=$(date -u +%FT%TZ)"
echo REGRESSION_DONE
