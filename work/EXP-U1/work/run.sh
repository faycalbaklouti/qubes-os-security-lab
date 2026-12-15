#!/bin/bash
# rpmcanon needs O_TMPFILE, which overlayfs lacks: the work dir is a tmpfs (/var/tmp), as noted in the log.
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
cd /tmp && dnf -q download qubes-rpm-oxide --repo=qubes-dom0-current --arch=x86_64 2>/dev/null; dnf -q download --repo=fedora basesystem 2>/dev/null; ls -la *.rpm
rpm -q rpm rpm-sequoia qubes-rpm-oxide
for f in qubes-rpm-oxide-*.rpm basesystem-*.rpm; do python3 /work/fuzz.py /tmp/$f ${ITERS:-3000} ${SEED:-1}; done
