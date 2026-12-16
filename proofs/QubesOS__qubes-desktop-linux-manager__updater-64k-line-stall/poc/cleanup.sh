#!/bin/bash
set -u
L=/root/e2e/testrun-two
V=/var/tmp/testrun-two
exec > >(tee -a "$L/logs/99-cleanup.log") 2>&1
echo "== cleanup $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for q in test-standalone-sa test-template-tmpl; do
    if qvm-check -q "$q" 2>/dev/null; then
        qvm-shutdown --wait --timeout 120 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null
        qvm-remove -f "$q"
    fi
done
rm -f /etc/qubes/policy.d/29-e2e-testrun-two.policy
rm -f /var/log/qubes/update-test-standalone-sa.log /var/log/qubes/update-test-template-tmpl.log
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
qvm-ls --raw-list | grep -c -E '^test-(standalone-sa|template-tmpl)$' || true
ls /etc/qubes/policy.d/ | grep -c testrun-two || true
echo "== cleanup done $(date -u +%FT%TZ)"
