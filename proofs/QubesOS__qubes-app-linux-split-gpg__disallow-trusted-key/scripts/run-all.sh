#!/bin/bash
# The whole end-to-end run: bash scripts/run-all.sh
# It swaps no dom0 package; it adds and removes only its own qubes and
# policy files. Clean-up runs on every exit, and the log records whether
# qubesd or the qrexec policy agent changed while it ran.
set -u
cd /root/e2e/SG11398B
mkdir -p logs
swaplog() {
    echo "$(date -u +%FT%TZ) SPLIT-GPG-11398-PR $* (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
}
dom0_state() {
    echo "qubesd $(systemctl show qubesd -p ActiveEnterTimestamp --value), policy agent pid $(pgrep -d, -f /usr/bin/qrexec-policy-agent)"
}
rpm -qa | sort | sha256sum > logs/dom0-rpms-before.txt
dom0_state > logs/dom0-state-before.txt
finish() {
    bash scripts/cleanup.sh > logs/90-cleanup.log 2>&1
    {
        rpm -V qubes-gpg-split-dom0 && echo "rpm -V qubes-gpg-split-dom0 clean"
        rpm -qa | sort | sha256sum | cmp -s - logs/dom0-rpms-before.txt \
            && echo "dom0 package list unchanged"
        echo "before: $(cat logs/dom0-state-before.txt)"
        echo "after:  $(dom0_state)"
    } >> logs/90-cleanup.log 2>&1
    swaplog "END: $(tail -5 logs/90-cleanup.log | tr '\n' ' ')"
    echo "RUN-ALL DONE"
}
trap finish EXIT
swaplog "START (LOCK not taken, see the NOTE above): QubesOS/qubes-issues#11398 fix, end-to-end run of three qubes-gpg-split builds (stock, fix, revert) in throwaway templates and qubes e2e-sg11398-* (clones and AppVMs of fedora-44-xfce, no network), then the integration tests in e2e-sg11398-t-*; no dom0 package or pref changed, only the policy files 29-e2e-sg11398*.policy added and removed"
bash scripts/setup.sh > logs/05-setup.log 2>&1 || { echo "setup failed"; exit 1; }
bash scripts/arm.sh stock > logs/10-arm-stock.log 2>&1
bash scripts/arm.sh fix > logs/11-arm-fix.log 2>&1
bash scripts/arm.sh revert > logs/12-arm-revert.log 2>&1
bash scripts/sops.sh > logs/20-sops.log 2>&1
bash scripts/integ-runs.sh > logs/30-integ-summary.log 2>&1
