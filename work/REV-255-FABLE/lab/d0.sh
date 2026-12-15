#!/bin/bash
# d0.sh <command>: run a command as root in the private lab's dom0 (ssh over its virtio-serial port)
VM=/srv/e2e/rev255f/vm
S=$VM/cm.sock
opts=(-F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
      -i /srv/e2e/lab1/vm/mux/id_ed25519 -o "ProxyCommand=/srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock"
      -o ServerAliveInterval=15 -o ServerAliveCountMax=8)
if ! ssh "${opts[@]}" -S "$S" -O check root@dom0 2>/dev/null; then
    rm -f "$S"
    ssh "${opts[@]}" -M -S "$S" -o ControlPersist=yes -fN root@dom0 < /dev/null > /dev/null 2>&1 || { echo "D0_MASTER_FAILED" >&2; exit 255; }
fi
exec ssh "${opts[@]}" -S "$S" root@dom0 "$@"
