#!/bin/bash
set -u
D=/srv/qubes-lab/runs/completion-20261212/LHF-SWEEP-SH-RUST-20261217-ver/raw
R=/srv/qubes-lab/repos
{
echo "== host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "== stubdom rootfs scripts calling tar/cpio/awk/blkid/findfs/volume"
grep -rn -w -E "tar|cpio|awk|blkid|findfs" "$R/qubes-vmm-xen-stubdom-linux/rootfs" "$R/qubes-vmm-xen-stubdom-linux/helpers" 2>/dev/null | grep -v "^Binary" | head -20
echo "(end of matches)"
echo "== notification-proxy: rpm spec build lines (dom0 server build)"
grep -n -i -E "cargo|Cargo.lock|offline|BuildRequires: *(rust|cargo)|crate\(|%cargo" "$R/qubes-notification-proxy"/*.spec.in | head -30
echo "== notification-proxy: which package ships the server binary"
grep -n -E "notification-proxy-server|notification-proxy-client|%files|%package" "$R/qubes-notification-proxy"/*.spec.in | head -20
} > "$D/lead3-7-extra.log" 2>&1
cat "$D/lead3-7-extra.log"
