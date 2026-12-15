#!/bin/bash
set -u
VM=/srv/e2e/u65/vm
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && grep -qF '$PUBKEY' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUBKEY' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys && systemctl start sshd && systemctl is-active sshd && ss -ltnp | grep ':22 ' ; systemctl list-units --no-pager | grep -i -E 'ssh|serial' | head" 90
systemctl --user start dom0-mux@u65
for i in $(seq 1 30); do [ -S $VM/mux/dom0.cm ] && break; sleep 2; done
ls -la $VM/mux/
tail -5 $VM/mux/master.log 2>/dev/null
/srv/e2e/u65/d0 'hostname; cat /proc/sys/kernel/random/boot_id; uptime; whoami'
