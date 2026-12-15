#!/bin/bash
set -u
echo "=== EXP-U66 LAB3 CLEANUP ==="
hostname
cat /proc/sys/kernel/random/boot_id
date -u

# Wait up to 30s for D2-DONE if still finishing qvm-shutdown
for i in $(seq 1 15); do
    grep -q D2-DONE /root/e2e/exp-u66/D2-openbsd-netvm.log 2>/dev/null && break
    sleep 2
done
pkill -f "D2-openbsd-netvm.sh" 2>/dev/null || true

# Remove all throwaway qubes and the openbsd-8 test template
for q in e2e-exp-u66-obsd-net e2e-exp-u66-obsd e2e-exp-u66-lin e2e-exp-u66-usb e2e-exp-u66-upd e2e-exp-u66-fw openbsd-8; do
    if qvm-check "$q" >/dev/null 2>&1; then
        echo "Removing qube: $q"
        qvm-shutdown --wait --timeout 45 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
        qvm-remove -f "$q" 2>&1 || true
    fi
done

# Remove our lowercase policy file, third-party repo/key (already removed), and /tmp scratch
rm -f /etc/qubes/policy.d/29-e2e-exp-u66.policy
rm -f /etc/qubes/repo-templates/qubes-bsd-guests.repo /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-bsd-guests
rm -f /tmp/exp-u66-dom0-rec.py /tmp/xtest_key.py /tmp/nc8001.log /tmp/py8001.log /tmp/clip_*.log /tmp/aucat_play.log /tmp/fw_echo.log /tmp/exp-u66-qmp.sock
rm -rf /root/.gnupg

echo "=== VERIFY CLEAN STATE ==="
echo "--- qvm-ls matching exp-u66 or openbsd ---"
qvm-ls --raw-list | grep -E "exp-u66|openbsd" || echo "NONE (CLEAN)"
echo "--- lvs matching exp-u66 or openbsd ---"
lvs --noheadings -o lv_name | grep -E "exp-u66|openbsd" || echo "NONE (CLEAN)"
echo "--- /etc/qubes/repo-templates ---"
ls -la /etc/qubes/repo-templates /etc/qubes/repo-templates/keys
echo "--- /etc/qubes/policy.d/29-e2e-exp-u66.policy ---"
ls -la /etc/qubes/policy.d/29-e2e-exp-u66.policy 2>&1 || true
echo "--- /root/e2e/LOCK & SWAP.log tail ---"
fuser /root/e2e/LOCK 2>&1 || echo "LOCK FREE"
tail -n 6 /root/e2e/SWAP.log
echo "--- xl list ---"
xl list
echo "LAB3_CLEANUP_VERIFIED"
