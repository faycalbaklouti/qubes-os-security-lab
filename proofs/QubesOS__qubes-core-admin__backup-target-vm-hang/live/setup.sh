#!/bin/bash
# sec-track-a-9739 setup (throwaway resources only)
D=/root/e2e/sec-track-a-9739
L=$D/logs/00-setup.log
exec > >(tee -a "$L") 2>&1
run() { echo "### $(date -u +%FT%T.%3NZ) \$ $*"; local s=$(date +%s.%N); "$@"; local rc=$?; echo "### exit=$rc elapsed=$(echo "$(date +%s.%N) - $s" | bc)s"; return $rc; }
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
run rpm -q qubes-core-dom0 qubes-core-admin-client
printf 'e2e-9739-test-passphrase\n' > $D/pass; chmod 600 $D/pass
T=debian-13-xfce
run mkdir -p /var/tmp/e2e-9739-pool
run qvm-pool add e2e-9739-pool file -o dir_path=/var/tmp/e2e-9739-pool
run qvm-create -t $T -l red --prop netvm= e2e-9739-dest
run qvm-create -P e2e-9739-pool -t $T -l red --prop netvm= e2e-9739-hang
run qvm-create -t $T -l green --prop netvm= e2e-9739-ok
run qvm-volume list e2e-9739-hang
run qvm-start e2e-9739-ok
run qvm-run -p -u user e2e-9739-ok 'echo e2e-9739-marker-$(date -u +%s) > /home/user/marker.txt; cat /home/user/marker.txt; dd if=/dev/urandom of=/home/user/rand.bin bs=1M count=25 status=none; ls -l /home/user; sync'
run qvm-shutdown --wait e2e-9739-ok
run qvm-start e2e-9739-dest
run qvm-run -p -u user e2e-9739-dest 'mkdir -p /home/user/bk /home/user/bk-good; ls -ld /home/user/bk*'
run qvm-start e2e-9739-hang
run qvm-ls --raw-data --fields NAME,STATE,CLASS e2e-9739-dest e2e-9739-hang e2e-9739-ok
