#!/bin/bash
# lab-only: run a command in the nested xcsver dom0 over the dom0-ssh virtio-serial port
VM=/srv/e2e/xcsver/vm
exec ssh -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=40 \
  -o ServerAliveInterval=15 -o ServerAliveCountMax=8 -i "$VM/key/id_ed25519" \
  -o ProxyCommand="socat - UNIX-CONNECT:$VM/dom0-ssh.sock" root@xcsver-dom0 "$@"
