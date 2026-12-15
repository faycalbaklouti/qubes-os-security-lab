#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: install a qubes-core-dom0-linux build in the lab dom0: install-build.sh main|prhead|new
# main = f2120f6 (r2main), prhead = #254 head 07d3c73, tree 50ac86da (built from cda98ad, same tree: r2v2),
# new = the revision c902ed3, tree fe2f62f3 (r3new)
set -uo pipefail
W=/root/completion-20261212/RESUBMIT-CODE-core-admin-linux
case ${1:?} in
    main)   t=r2main ;;
    prhead) t=r2v2 ;;
    new)    t=r3new ;;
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
exit 0
