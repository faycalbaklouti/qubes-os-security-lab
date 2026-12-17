#!/bin/bash
# Runs as root in the throwaway UpdateVM: serve one case as fwupd.org and cdn.fwupd.org, and use one arm's VM scripts.
set -euo pipefail
CASE=$1
ARM=$2
grep -q ' fwupd.org cdn.fwupd.org$' /etc/hosts || echo '127.0.0.1 fwupd.org cdn.fwupd.org' >> /etc/hosts
if ! cmp -s /srv/standin/tls-ca.pem /etc/pki/ca-trust/source/anchors/e2e-u48f-tls-ca.pem; then
  cp /srv/standin/tls-ca.pem /etc/pki/ca-trust/source/anchors/e2e-u48f-tls-ca.pem
  update-ca-trust
fi
pkill -f /srv/standin/serve.py || true
while pgrep -f /srv/standin/serve.py > /dev/null; do sleep 0.2; done
rm -rf /home/user/.cache/fwupd
if mountpoint -q /usr/libexec/qubes-fwupd; then umount /usr/libexec/qubes-fwupd; fi
mount --bind "/srv/arms/$ARM/vm" /usr/libexec/qubes-fwupd
setsid nohup python3 /srv/standin/serve.py "/srv/standin/case-$CASE" > /tmp/serve.log 2>&1 < /dev/null &
for _ in $(seq 50); do
  curl -fsS -o /dev/null https://fwupd.org/downloads/firmware.xml.xz.jcat && break
  sleep 0.2
done
echo "updatevm: serving case $CASE, VM scripts of arm $ARM (fwupd_download_updates.py sha256 $(sha256sum /usr/libexec/qubes-fwupd/fwupd_download_updates.py | cut -c1-16))"
