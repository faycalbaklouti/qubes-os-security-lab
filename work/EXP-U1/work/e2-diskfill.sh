#!/bin/bash
# E2: per-call size limit of qubes.ReceiveUpdates vs. several calls at once.
# Real binaries/scripts from qubes-core-dom0-linux 4.3.26 (qfile-dom0-unpacker, qubes-receive-updates);
# stubbed: qubesadmin (returns updatevm "sys-firewall"), qrexec transport (a pipe).
set -e
cd /tmp && dnf -q download qubes-core-dom0-linux 2>/dev/null; rm -f *.src.rpm; ls qubes-core-dom0-linux-*.rpm
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
rpmkeys -K qubes-core-dom0-linux-*.rpm
mkdir x && cd x && rpm2cpio ../qubes-core-dom0-linux-*.rpm | cpio -idm --quiet
groupadd qubes; useradd -G qubes user
install -D -o root -g qubes -m 4750 usr/libexec/qubes/qfile-dom0-unpacker /usr/libexec/qubes/qfile-dom0-unpacker
install -D -m 755 usr/libexec/qubes/qubes-receive-updates /usr/libexec/qubes/qubes-receive-updates
sha256sum /usr/libexec/qubes/qubes-receive-updates /usr/libexec/qubes/qfile-dom0-unpacker
mkdir -p /stub/qubesadmin && cat > /stub/qubesadmin/__init__.py <<'P'
class _VM:  name = "sys-firewall"
class Qubes:
    updatevm = _VM()
P
mkdir -p /var/lib/qubes/updates && chgrp qubes /var/lib/qubes/updates /var/tmp && chmod 2775 /var/lib/qubes/updates && chmod 1777 /var/tmp
recv() { sudo -u user env PYTHONPATH=/stub QREXEC_REMOTE_DOMAIN=sys-firewall python3 /usr/libexec/qubes/qubes-receive-updates; }
free_mb() { df -BM --output=avail /var/tmp | tail -1 | tr -d ' M'; }
echo "/var/tmp filesystem: $(df -h --output=size,avail /var/tmp | tail -1)   (stands in for the dom0 root filesystem)"
echo
echo "=== control: ONE call tries to send 290 MiB; the unpacker allows min(4 GiB, 90% of free space) ==="
F0=$(free_mb); python3 /work/sender.py a.rpm 290 3 | recv 2>&1 | tail -2 || true
echo "free before: ${F0} MiB, free after: $(free_mb) MiB"
echo
echo "=== attack: FOUR calls at once, each 100 MiB (each under the per-call limit), connections held open ==="
F0=$(free_mb)
for i in 1 2 3 4; do ( python3 /work/sender.py p$i.rpm 100 12 | recv >/tmp/recv$i.log 2>&1 || true ) & done
sleep 7
echo "free before: ${F0} MiB, free while the 4 calls are held open: $(free_mb) MiB"
ls -d /var/tmp/qubes-updates-tmp* | head; du -sm /var/tmp | cut -f1 | sed 's/$/ MiB used in \/var\/tmp/'
echo "write test by another dom0 process while held: $(dd if=/dev/zero of=/var/tmp/other-dom0-writer bs=1M count=20 2>&1 | tail -1)"
wait
rm -f /var/tmp/other-dom0-writer
echo "after the VM closes the connections: free $(free_mb) MiB"; tail -n 2 /tmp/recv1.log
