#!/bin/bash
exec ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ServerAliveInterval=30 \
  -i /srv/e2e/lab1/vm/mux/id_ed25519 -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py /srv/e2e/rcbv2/vm/dom0-ssh.sock" root@dom0 "$@"
