#!/bin/bash
# R1: install a qubes-core-dom0-linux build in lab r1 dom0: install-build.sh stock|control|revision
set -uo pipefail
W=/root/completion-20261212/R1
case ${1:?} in
    stock)    t=4.3.26-1.fc41 ;;
    control)  t=4.4.1-1.r1main.fc41 ;;
    revision) t=4.4.1-1.r1key.fc41 ;;
esac
echo "=== install $1 ($t): $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -Uvh --oldpackage --replacepkgs "$W/in/qubes-core-dom0-linux-$t.x86_64.rpm" "$W/in/qubes-core-dom0-linux-kernel-install-$t.x86_64.rpm" 2>&1
rpm -q qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install
rpm -V qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install && echo "rpm -V: clean"
sha256sum /usr/bin/qubes-dom0-update /usr/libexec/qubes/qubes-receive-updates
