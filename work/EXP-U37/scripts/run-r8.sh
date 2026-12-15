#!/bin/bash
set -uo pipefail
while kill -0 $(cat /srv/e2e/u37/run-r7.pid) 2>/dev/null; do sleep 20; done
echo "R7_EXITED $(date -u +%FT%TZ)"
ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=60 -i /srv/e2e/lab1/vm/mux/id_ed25519 -o 'ProxyCommand=/srv/e2e/scripts/mux/serial-proxy.py /srv/e2e/u37/vm/dom0-ssh.sock' root@dom0 'bash /root/exp-u37/dom0_runner_r8.sh </dev/null' </dev/null
echo "HOST_R8_RC=$?"
