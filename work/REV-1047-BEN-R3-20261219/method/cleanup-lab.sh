set -u
cd /srv/e2e/r1047r3
F=vm/mux/ssh_config
timeout 120 ssh -F $F dom0 'cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-dom0; rpm -V qubes-core-dom0; tail -2 /root/r3/SWAP.log'
timeout 300 ssh -F $F dom0 'qvm-shutdown --all --force --wait --timeout 200 >/dev/null 2>&1; sync; (sleep 2; poweroff) >/dev/null 2>&1 &'
P=$(cat vm/qemu.pid)
for i in $(seq 240); do kill -0 $P 2>/dev/null || break; sleep 1; done
kill -0 $P 2>/dev/null && { echo "QEMU still up, killing"; kill $P; sleep 5; }
kill -0 $P 2>/dev/null && { echo QEMU_STILL_RUNNING; exit 1; }
ssh -F $F -O exit dom0 2>/dev/null
cd /srv/e2e && rm -rf /srv/e2e/r1047r3 && rm -f /srv/e2e/p855/vm/BACKING-IN-USE-REV-1047-BEN-R3.txt
ls /srv/e2e; ls /srv/e2e/p855/vm/*.txt 2>/dev/null; qemu-img info /srv/e2e/p855/vm/p855.qcow2 | grep -E 'disk size|virtual'
echo CLEANUP_DONE