#!/bin/bash
# E2 after-patch run: same four parallel calls, qubes-receive-updates with the one-transfer lock.
# Then a regression check: one normal transfer of a signed package is still accepted.
set -e
cd /tmp && dnf -q download qubes-core-dom0-linux --arch=x86_64 2>/dev/null; rm -f *.src.rpm
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
mkdir x && cd x && rpm2cpio ../qubes-core-dom0-linux-*.rpm | cpio -idm --quiet
groupadd qubes; useradd -G qubes user
install -D -o root -g qubes -m 4750 usr/libexec/qubes/qfile-dom0-unpacker /usr/libexec/qubes/qfile-dom0-unpacker
install -D -m 755 usr/libexec/qubes/qubes-receive-updates /usr/libexec/qubes/qubes-receive-updates
mkdir -p /srcdir/dom0-updates && cp usr/libexec/qubes/qubes-receive-updates /srcdir/dom0-updates/
(cd /srcdir && patch -p1 < /work/0001-qubes-receive-updates-allow-one-transfer-at-a-time.patch)
install -m 755 /srcdir/dom0-updates/qubes-receive-updates /usr/libexec/qubes/qubes-receive-updates
python3 -m py_compile /usr/libexec/qubes/qubes-receive-updates && echo "patched script compiles"
mkdir -p /stub/qubesadmin /run/qubes /var/lib/qubes/updates
printf 'class _VM:  name = "sys-firewall"\nclass Qubes:\n    updatevm = _VM()\n' > /stub/qubesadmin/__init__.py
chgrp qubes /var/lib/qubes/updates /run/qubes; chmod 2775 /var/lib/qubes/updates /run/qubes; chmod 1777 /var/tmp
recv() { sudo -u user env PYTHONPATH=/stub QREXEC_REMOTE_DOMAIN=sys-firewall python3 /usr/libexec/qubes/qubes-receive-updates; }
free_mb() { df -BM --output=avail /var/tmp | tail -1 | tr -d ' M'; }
echo "=== patched: FOUR calls at once, each 100 MiB, connections held open ==="
F0=$(free_mb)
for i in 1 2 3 4; do ( python3 /work/sender.py p$i.rpm 100 12 2>/dev/null | recv >/tmp/recv$i.log 2>&1; echo "call $i exit: $?" >> /tmp/recv$i.log ) & sleep 0.3; done
sleep 7
echo "free before: ${F0} MiB, free while the calls are held open: $(free_mb) MiB"
ls -d /var/tmp/qubes-updates-tmp* | wc -l | sed 's/$/ transfer directory(ies) in \/var\/tmp/'
wait
for i in 1 2 3 4; do echo "call $i: $(grep -a -o 'Another update transfer is in progress\|call . exit: .*' /tmp/recv$i.log | tr '\n' ' ')"; done
echo "=== regression: one normal transfer of a signed package ==="
rm -rf /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
python3 /work/qfile_send.py /tmp/qubes-core-dom0-linux-*.x86_64.rpm | recv >/dev/null 2>&1; echo "exit: $?"
ls /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata | head -8
