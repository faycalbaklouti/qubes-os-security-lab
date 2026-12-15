#!/bin/bash
# R1-254-REWORK: install a qubes-core-dom0-linux build in the lab dom0: install-build.sh main|bd41250|rework
set -uo pipefail
W=/root/completion-20261212/R1-254-REWORK
case ${1:?} in
    main)    t=r2main ;;
    bd41250) t=r2bd ;;
    rework)  t=r2v2 ;;
    *) echo "unknown build $1" >&2; exit 2 ;;
esac
echo "=== install $1 (4.4.1-1.$t.fc41): $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "$(date -u +%FT%TZ) install $1" >> "$W/logs/SWAP.log"
rpm -Uvh --oldpackage --replacepkgs "$W/in/qubes-core-dom0-linux-4.4.1-1.$t.fc41.x86_64.rpm" \
    "$W/in/qubes-core-dom0-linux-kernel-install-4.4.1-1.$t.fc41.x86_64.rpm" 2>&1
rpm -q qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install
rpm -V qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install && echo "rpm -V: clean"
sha256sum /usr/bin/qubes-dom0-update /usr/libexec/qubes/qubes-receive-updates
if [ -e /usr/lib/qubes/qubes-export-repo-keys ]; then sha256sum /usr/lib/qubes/qubes-export-repo-keys; fi
