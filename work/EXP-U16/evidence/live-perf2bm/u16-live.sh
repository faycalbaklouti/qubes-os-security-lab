#!/bin/bash
# EXP-U16 live checks on a real Qubes 4.3.2 dom0 (read-only for the system; one throwaway qube).
set -u
VM=u16cons
OUT=/tmp/u16; mkdir -p $OUT; cd $OUT
log() { echo "$ $*"; }
log 'date -u; hostname; cat /proc/sys/kernel/random/boot_id; cat /etc/qubes-release; rpm -q xen-runtime xen-hypervisor'
date -u; hostname; cat /proc/sys/kernel/random/boot_id; cat /etc/qubes-release; rpm -q xen-runtime xen-hypervisor
log 'systemctl show xenconsoled -p Environment'; systemctl show xenconsoled -p Environment
log 'df -h /'; df -h /
log "qvm-create --class DispVM --template default-dvm --label red $VM && qvm-start $VM"
qvm-create --class DispVM --template default-dvm --label red $VM && qvm-start $VM || { echo START-FAILED; exit 1; }
qvm-run -u root -p $VM 'uname -r; ls -l /dev/hvc0'
LOGF=/var/log/xen/console/guest-$VM.log
# ---- test 1: xl console ESC replacement (default vs -e) and C1 controls ----
for mode in default dash-e; do
  rm -f cons-$mode.raw
  if [ $mode = default ]; then CMD="xl console $VM"; else CMD="xl console -e ^] $VM"; fi
  log "script -q -c '$CMD' cons-$mode.raw   (guest writes a test line to /dev/hvc0)"
  timeout 25 script -q -c "$CMD" cons-$mode.raw >/dev/null 2>&1 &
  SP=$!
  for i in $(seq 1 40); do
    qvm-run -u root -p $VM "printf 'U16-$mode-BEGIN \033[31mESC-RED \302\23332mC1-UTF8-GREEN \23333mRAW-9B U16-$mode-END\r\n' > /dev/hvc0"
    if grep -aq "U16-$mode-END" cons-$mode.raw 2>/dev/null; then break; fi
  done
  kill $SP 2>/dev/null; wait $SP 2>/dev/null
  log "grep -a -m1 U16-$mode-BEGIN cons-$mode.raw | xxd"
  grep -a -m1 "U16-$mode-BEGIN" cons-$mode.raw | xxd
done
# ---- test 2: how fast a qube can grow its dom0 console log ----
S0=$(stat -c %s $LOGF); T0=$(date +%s.%N)
log "guest: 10 s of newline-only writes to /dev/hvc0"
qvm-run -u root -p $VM 'timeout 10 sh -c "while :; do printf \"\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\"; done > /dev/hvc0"; echo guest-done'
T1=$(date +%s.%N); S1=$(stat -c %s $LOGF)
python3 -c "import sys; s0,s1,t0,t1=map(float,sys.argv[1:]); d=s1-s0; print(f'newline flood: log grew {int(d)} bytes in {t1-t0:.1f} s = {d/(t1-t0)/1e6:.2f} MB/s = {d/(t1-t0)*86400/1e9:.1f} GB/day')" $S0 $S1 $T0 $T1
log "tail -c 200 $LOGF | xxd | tail -4"; tail -c 200 $LOGF | xxd | tail -4
S0=$(stat -c %s $LOGF); T0=$(date +%s.%N)
log "guest: 10 s of 4 KiB 'A' blocks (no newlines) to /dev/hvc0"
qvm-run -u root -p $VM 'timeout 10 sh -c "head -c 4096 /dev/zero | tr \"\\0\" A > /tmp/a; while :; do cat /tmp/a; done > /dev/hvc0"; echo guest-done'
T1=$(date +%s.%N); S1=$(stat -c %s $LOGF)
python3 -c "import sys; s0,s1,t0,t1=map(float,sys.argv[1:]); d=s1-s0; print(f'bulk data: log grew {int(d)} bytes in {t1-t0:.1f} s = {d/(t1-t0)/1e6:.2f} MB/s = {d/(t1-t0)*86400/1e9:.1f} GB/day')" $S0 $S1 $T0 $T1
log "ls -l $LOGF"; ls -l $LOGF
# ---- cleanup ----
log "qvm-kill $VM; qvm-remove -f $VM; rm -f $LOGF"
qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM >/dev/null 2>&1; rm -f $LOGF
xl list | grep -c $VM; ls $LOGF 2>&1 | tail -1
