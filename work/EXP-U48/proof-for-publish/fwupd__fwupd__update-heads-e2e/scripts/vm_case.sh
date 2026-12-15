#!/bin/bash
# Runs as root in the throwaway UpdateVM: point fwupd.org at a local stand-in that serves one case directory.
set -euo pipefail
CASE="$1"
VMSCRIPT="${2:-shipped}"
grep -q ' fwupd.org$' /etc/hosts || echo '127.0.0.1 fwupd.org' >> /etc/hosts
if ! cmp -s /srv/standin/tls-ca.pem /etc/pki/ca-trust/source/anchors/exp-u48-test-tls-ca.pem; then
  cp /srv/standin/tls-ca.pem /etc/pki/ca-trust/source/anchors/exp-u48-test-tls-ca.pem
  update-ca-trust
fi
pkill -f /srv/standin/serve_case.py || true
sleep 1
rm -rf /home/user/.cache/fwupd
if [ "$VMSCRIPT" = upstream ]; then
  mountpoint -q /usr/libexec/qubes-fwupd || mount --bind /srv/upstream-vm /usr/libexec/qubes-fwupd
else
  if mountpoint -q /usr/libexec/qubes-fwupd; then umount /usr/libexec/qubes-fwupd; fi
fi
setsid nohup python3 /srv/standin/serve_case.py "/srv/standin/case-$CASE" > /tmp/serve-$CASE.log 2>&1 < /dev/null &
sleep 1
curl -fsS -o /dev/null -w "standin case-$CASE: HTTP %{http_code} for https://fwupd.org/downloads/firmware.xml.xz\n" https://fwupd.org/downloads/firmware.xml.xz
sha256sum /usr/libexec/qubes-fwupd/fwupd_download_updates.py
