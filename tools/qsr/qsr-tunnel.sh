#!/bin/bash
# Runs on the omo machine. Publishes omo's local model gateway (localhost:4001) to the lab host
# as a Unix socket only the lab account can open, and restarts the tunnel if it drops.
# Needs QSR_HOST (user@host) and QSR_SSH_KEY. Then run bin/qsr-shim on the lab host.
set -u
: "${QSR_HOST:?set QSR_HOST to user@labhost}" "${QSR_SSH_KEY:?set QSR_SSH_KEY to the SSH key path}"
SOCK=/home/ubuntu/.omo-gw/gw.sock
while :; do
  ssh -i "$QSR_SSH_KEY" -o BatchMode=yes -o ConnectTimeout=15 "$QSR_HOST" "install -d -m 700 /home/ubuntu/.omo-gw && rm -f $SOCK"
  ssh -i "$QSR_SSH_KEY" -N -o BatchMode=yes -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 \
    -o ServerAliveCountMax=4 -R "$SOCK:localhost:4001" "$QSR_HOST"
  echo "tunnel exited with status $? at $(date -u +%H:%M:%S); restarting in 5 seconds"
  sleep 5
done
