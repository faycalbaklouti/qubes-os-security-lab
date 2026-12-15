#!/bin/bash
# R1-254-REWORK: run a command in lab r1v2's dom0 (private lab, one ssh session at a time over virtio-serial)
VM=/srv/e2e/r1v2/vm
exec ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
  -i /srv/e2e/lab1/vm/mux/id_ed25519 -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock" root@dom0 "$@"
