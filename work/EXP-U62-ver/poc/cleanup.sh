#!/bin/bash
set -u
L=/root/e2e/EXP-U62-ver
V=/var/tmp/exp-u62-ver
exec > >(tee -a "$L/logs/99-cleanup.log") 2>&1
echo "== cleanup $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for q in e2e-exp-u62-ver-sa e2e-exp-u62-ver-tm; do
    if qvm-check -q "$q" 2>/dev/null; then
        qvm-shutdown --wait --timeout 120 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null
        qvm-remove -f "$q"
    fi
done
rm -f /etc/qubes/policy.d/29-e2e-exp-u62-ver.policy
rm -f /var/log/qubes/update-e2e-exp-u62-ver-sa.log /var/log/qubes/update-e2e-exp-u62-ver-tm.log
if [ -f "$L/tmpdirs.before" ]; then
    for d in /tmp/tmp*; do
        [ -f "$d/agent.tar.gz" ] || continue
        grep -qxF "$d" "$L/tmpdirs.before" && continue
        rm -rf -- "$d"
        echo "removed leaked agent archive dir $d"
    done
fi
rm -rf "$V"
rpm -V qubes-core-dom0-linux qubes-desktop-linux-manager qubes-core-admin-client && echo RPMV_CLEAN
echo "suspended dm devices: $(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | wc -l)"
qvm-ls --raw-list | grep -c '^e2e-exp-u62-ver' || true
ls /etc/qubes/policy.d/ | grep -c u62 || true
echo "== cleanup done $(date -u +%FT%TZ)"
