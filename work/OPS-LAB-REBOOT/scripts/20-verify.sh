#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only post-reboot checks from the aws host; no reboot, no QMP input, no changes.
set -u
L=/srv/qubes-lab/runs/completion-20261212/OPS-LAB-REBOOT
S=/srv/qubes-lab/scripts
VM=/srv/qubes-lab/vm
D=$VM/mux
cd "$L"
TS=$(date -u +%Y%m%dT%H%M%SZ)

{
echo "### aws host"
echo "hostname: $(hostname)"
echo "aws boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "now: $(date -u +%FT%TZ)"
echo "load: $(cut -d' ' -f1-3 /proc/loadavg)  nproc: $(nproc)"
echo
echo "### main lab QEMU process (a guest-level reboot keeps the same QEMU process)"
ps -o pid,lstart,etime -p "$(cat $VM/qubes.pid)"
echo
echo "### QEMU chardev sockets of the main lab (they live as long as QEMU)"
ls -l --time-style=+%FT%T $VM/hvc1.sock $VM/dom0-ssh.sock $VM/qmp.sock
echo
echo "### LABMUX on aws: user unit dom0-mux and its processes"
systemctl --user status dom0-mux --no-pager 2>&1 | sed -n 1,5p
pgrep -af 'mux/master.sh|dom0-master|serial-proxy' | cut -c1-140
echo
echo "### master.log (tail)"
tail -4 $D/master.log
} > "30-aws-side-$TS.txt" 2>&1

{
echo "### transport 1: hvc1 console (dom0-exec-locked.sh -> dom0-exec.py, under hvc1.lock)"
echo "\$ $S/dom0-exec-locked.sh 'cat /proc/sys/kernel/random/boot_id; uname -r; uptime' 60"
$S/dom0-exec-locked.sh 'cat /proc/sys/kernel/random/boot_id; uname -r; uptime' 60
echo "rc=$?"
} > "31-transport-hvc1-$TS.txt" 2>&1

{
echo "### transport 2: SSH over the dom0-ssh virtio-serial port through the LABMUX master"
echo "\$ ssh -F $D/ssh_config -o ControlMaster=no -o ProxyCommand=/bin/false -S $D/dom0.cm -O check dom0-master"
ssh -F $D/ssh_config -o ControlMaster=no -o ProxyCommand=/bin/false -S $D/dom0.cm -O check dom0-master
echo "rc=$?"
echo "\$ ssh -F $D/ssh_config dom0 'echo MUX_OK; cat /proc/sys/kernel/random/boot_id; uname -r'"
timeout 120 ssh -F $D/ssh_config dom0 'echo MUX_OK; cat /proc/sys/kernel/random/boot_id; uname -r'
echo "rc=$?"
echo "\$ 5 concurrent sessions: ssh -F $D/ssh_config dom0 'sleep 3; echo session-N'"
start=$(date +%s)
for i in 1 2 3 4 5; do timeout 120 ssh -F $D/ssh_config dom0 "sleep 3; echo session-$i" & done
wait
echo "5 sessions finished in $(( $(date +%s) - start )) s"
} > "32-transport-mux-$TS.txt" 2>&1

{
echo "### scripts/dom0-verify.sh run in dom0 through the mux"
timeout 900 ssh -F $D/ssh_config dom0 'cat > /root/e2e/ops-lab-reboot-verify.sh && bash /root/e2e/ops-lab-reboot-verify.sh; rc=$?; rm -f /root/e2e/ops-lab-reboot-verify.sh; exit $rc' < scripts/dom0-verify.sh
echo "rc=$?"
} > "33-dom0-and-qubes-$TS.txt" 2>&1

timeout 120 ssh -F $D/ssh_config dom0 'cat /root/e2e/rpmVa-pre-reboot-20261212.txt' > 34-rpmVa-pre-reboot-20261212.txt
timeout 120 ssh -F $D/ssh_config dom0 'cat /root/e2e/rpmVa-post-reboot-20261212.txt' > 35-rpmVa-post-reboot-20261212.txt
echo "DONE $TS"
