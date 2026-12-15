#!/bin/bash
set -euo pipefail
ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i /srv/e2e/lab1/vm/mux/id_ed25519 \
  -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py /srv/e2e/u37/vm/dom0-ssh.sock" \
  root@dom0 'bash -s' <<'DOM0EOF'
set -euo pipefail
mkdir -p /root/exp-u37
exec > >(tee -a /root/exp-u37/provision.log) 2>&1
echo "=== START PROVISIONING $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
hostname; cat /proc/sys/kernel/random/boot_id

# Ensure user has a lingering systemd --user session for dbus/gio/securedrop-usb-attach
loginctl enable-linger user
for i in $(seq 1 20); do
  [ -S /run/user/1000/bus ] && break
  sleep 1
done
ls -la /run/user/1000/bus || true
mkdir -p /home/user/Desktop
chown user:user /home/user/Desktop

# Verify passwordless sudo for user
su - user -c "sudo -n id"

# Run documented Makefile target: make dev-all
echo "=== RUNNING make dev-all AS user ==="
su - user -c "export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus; cd /home/user/securedrop-workstation && make dev-all"
RC=$?
echo "=== make dev-all EXITED rc=$RC at $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
exit $RC
DOM0EOF
