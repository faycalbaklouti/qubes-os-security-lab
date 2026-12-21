#!/bin/bash
# XL-003: give this lane's key access to the lab dom0 (over hvc1, written into this lane's overlay
# only), check ssh over the dom0-ssh virtio-serial port, and unpack the test stage into /root/xl003.
set -euo pipefail
L=/srv/e2e/XL-003
SSH="ssh -F $L/vm/mux/ssh_config"
pub=$(cat "$L/vm/mux/id_xl003.pub")
python3 "$L/scripts/hvc1-exec.py" "mkdir -p /root/.ssh && chmod 700 /root/.ssh && (grep -qF '$pub' /root/.ssh/authorized_keys 2>/dev/null || echo '$pub' >> /root/.ssh/authorized_keys) && chmod 600 /root/.ssh/authorized_keys && systemctl is-active lab-virtio-sshd.service" 60
for i in $(seq 20); do
    timeout 60 $SSH dom0 'echo ssh-ok $(hostname) $(cat /proc/sys/kernel/random/boot_id)' && break
    sleep 5
done
scp -F "$L/vm/mux/ssh_config" -q "$L/stage.tgz" dom0:/root/xl003-stage.tgz
$SSH dom0 'set -e; rm -rf /root/xl003/bin /root/xl003/cfg; tar -C /root -xzf /root/xl003-stage.tgz; cd /root/xl003 && sha256sum -c --quiet SHA256SUMS && echo stage-ok; ls /usr/lib64/libxenctrl.so.*'
