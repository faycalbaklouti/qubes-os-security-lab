#!/bin/bash
# EXP-U25-ver, finding 01 on a Btrfs dom0: the "Creating LVM devices cache" step of qubes-dist-upgrade, official code
# against patched code. Both snippets are cut verbatim from the two packages (stage5-stock.sh, stage5-patched.sh) and
# run with bash -e, as the upgrade script runs them. This lab is a fresh R4.3.2 Btrfs install, NOT an upgraded R4.2
# system: same lvm2 and same starting state (no devices file) as an upgraded Btrfs system at stage 5, but the full
# upgrade of an R4.2 Btrfs install was not run.
set -u
R=/root/ver; Q=e2e-u25v-s5; DF=/etc/lvm/devices/system.devices
wait_qrexec() { local i; for i in $(seq 1 120); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 120 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
state() {
  if [ -e $DF ]; then echo "   devices file entries: $(grep -cE '^IDTYPE=' $DF)"; grep -E '^IDTYPE=' $DF | sed 's/^/     /'
  else echo "   devices file: absent"; fi
  echo "   dom0 pvs: $(pvs --nohints --noheadings -o pv_name,vg_name 2>&1 | sed 's/^ *//' | paste -sd';')"; }
run() { echo "-- run $1"; bash -e "$R/$1" 2>&1 | sed 's/^/   | /'; echo "   exit status: ${PIPESTATUS[0]}"; state; }
plant() { timeout 120 qvm-run -p -u root $Q 'cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo GUEST_WROTE_PV' < $R/pv-ver-guestvg.img; }

echo "## TAG=VB-06-STAGE5-CODE-ON-BTRFS start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q lvm2 qubes-core-dom0 | paste -sd' '
qvm-pool list | sed 's/^/   /'
sha256sum $R/stage5-stock.sh $R/stage5-patched.sh
echo "## stage5-stock.sh"; sed 's/^/   /' $R/stage5-stock.sh
echo "## stage5-patched.sh"; sed 's/^/   /' $R/stage5-patched.sh
lvmconfig --typeconfig full devices/use_devicesfile devices/global_filter 2>&1 | paste -sd' '
lvmconfig --typeconfig current devices/global_filter >/dev/null 2>&1; echo "global_filter set in lvm.conf: $([ $? -eq 0 ] && echo yes || echo no)"
rm -f $DF /run/lvm/hints

echo; echo "=== B1: no qube running, no VG anywhere (a clean Btrfs system) ==="
state
run stage5-stock.sh;   rm -f $DF /run/lvm/hints
run stage5-patched.sh; rm -f $DF /run/lvm/hints

echo; echo "=== B2: a running qube has written an LVM PV onto its own volatile volume (stands for a compromised sys-net at stage 5) ==="
qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 $Q
timeout 900 qvm-start $Q; echo "qube start rc=$?"; wait_qrexec $Q
plant
losetup -l -n -O NAME,BACK-FILE | grep "$Q" | sed 's/^/   /'
state
echo "--- ARM 1: official code"
run stage5-stock.sh
echo "--- the qube restarts and writes its PV again: is its volume still trusted?"
stop_vm $Q; timeout 900 qvm-start $Q; echo "qube start rc=$?"; wait_qrexec $Q; plant
losetup -l -n -O NAME,BACK-FILE | grep "$Q.*volatile" | sed 's/^/   /'
state
rm -f $DF /run/lvm/hints
echo "--- ARM 2: patched code (same running qube, PV still on its volume)"
run stage5-patched.sh
rm -f $DF /run/lvm/hints
echo "--- ARM 3: official code again"
run stage5-stock.sh
rm -f $DF /run/lvm/hints

echo; echo "## cleanup (back to the fresh-install state: no devices file)"
stop_vm $Q; qvm-remove -f $Q 2>&1 | tail -1
ls -la /etc/lvm/devices/ | sed 's/^/   /'
echo "VB-06 DONE $(date -u +%FT%TZ)"
