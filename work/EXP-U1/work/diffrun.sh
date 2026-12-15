#!/bin/bash
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
cd /tmp && dnf -q download qubes-rpm-oxide --repo=qubes-dom0-current --arch=x86_64 2>/dev/null; dnf -q download --repo=fedora basesystem 2>/dev/null
python3 /work/diffcheck.py /tmp/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm /work/e4-DIFF-2-1374.rpm /tmp/basesystem-11-21.fc41.noarch.rpm /work/e4-DIFF-4-2344.rpm
