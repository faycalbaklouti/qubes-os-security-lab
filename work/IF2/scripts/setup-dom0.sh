#!/bin/bash
set -u
LAB=if2; DIR=/srv/e2e/$LAB; VM=$DIR/vm
hostname; cat /proc/sys/kernel/random/boot_id
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
timeout 120 python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && (grep -qF '$PUBKEY' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUBKEY' >> /root/.ssh/authorized_keys) && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd && systemctl is-active sshd && cat /proc/sys/kernel/random/boot_id" 60
echo "dom0-exec rc=$?"
