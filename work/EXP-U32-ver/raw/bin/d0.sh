#!/bin/bash
set -euo pipefail
exec ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -o LogLevel=ERROR -o ConnectTimeout=30 \
  -i /srv/e2e/u32v/vm/u32v_ed25519 -o IdentitiesOnly=yes \
  -o ProxyCommand="/srv/e2e/scripts/dom0-ssh-proxy.sh u32v" \
  root@dom0 "$@"
