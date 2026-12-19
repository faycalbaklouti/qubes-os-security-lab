set -u
F=/srv/e2e/r1047r3/vm/mux/ssh_config
timeout 300 ssh -F $F dom0 'qvm-shutdown --all --wait --timeout 120; sync; (sleep 2; poweroff) >/dev/null 2>&1 &' ; echo "shutdown rc=$?"
P=$(cat /srv/e2e/r1047r3/vm/qemu.pid)
for i in $(seq 180); do kill -0 $P 2>/dev/null || break; sleep 1; done
kill -0 $P 2>/dev/null && { echo QEMU_STILL_RUNNING; exit 1; }
ssh -F $F -O exit dom0 2>/dev/null; rm -f /srv/e2e/r1047r3/vm/mux/cm-*
cd /srv/e2e/r1047r3 && LAB_SPARE_NIC=1 LAB_EXTRA_PCI=1 LAB_MEM=24576 bash boot.sh r1047r3 > boot2.log 2>&1; echo "boot rc=$?"; tail -3 boot2.log
