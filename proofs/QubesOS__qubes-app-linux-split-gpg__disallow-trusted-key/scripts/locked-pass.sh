#!/bin/bash
# Runs under /root/e2e/LOCK (from integ-runs.sh): the three builds end to
# end, sops across the update, then the new test with each build and the
# whole TC_00_Direct class with the fix, through integ-adapter.py, and the
# clean-up. Each test log ends with the number of dom0 clock changes and
# whether qubesd restarted during its run.
cd /root/e2e/SG11398B; . ./lib.sh
swaplog() {
    echo "$(date -u +%FT%TZ) SPLIT-GPG-11398-PR $* (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
}
qubesd_since() {
    systemctl show qubesd -p ActiveEnterTimestamp --value
}
clock_changes() {
    journalctl -b --no-pager -o short-monotonic 2>/dev/null | grep -c 'op=change-system-time'
}
swaplog "START (holding LOCK): second pass of the QubesOS/qubes-issues#11398 runs in throwaway qubes e2e-sg11398-*, then the integration tests in e2e-sg11398-t-*; no dom0 package or pref changed"
mkdir -p logs/first-pass
mv logs/10-arm-stock.log logs/11-arm-fix.log logs/12-arm-revert.log logs/20-sops.log logs/first-pass/ 2>/dev/null
qubesd_start=$(qubesd_since)
clock_start=$(clock_changes)
echo "locked pass from $(date -u +%FT%TZ), qubesd running since $qubesd_start" > logs/locked-pass.txt
bash scripts/arm.sh stock > logs/10-arm-stock.log 2>&1
bash scripts/arm.sh fix > logs/11-arm-fix.log 2>&1
bash scripts/arm.sh revert > logs/12-arm-revert.log 2>&1
bash scripts/sops.sh > logs/20-sops.log 2>&1
qvm-shutdown --wait --quiet "$V" "$A" "$B" 2>/dev/null
run() {
    local log=$1 template=$2; shift 2
    local before qb
    before=$(clock_changes)
    qb=$(qubesd_since)
    { header; echo "tests: $(sha256sum tests-branch/splitgpg/tests.py | cut -c1-16) tests-branch/splitgpg/tests.py, template $template, methods: ${*:-all}"; } > "$log"
    PYTHONPATH=/root/e2e/SG11398B/tests-branch timeout 3000 python3 scripts/integ-adapter.py "$template" "$@" < /dev/null >> "$log" 2>&1
    echo "adapter exit $?" >> "$log"
    echo "dom0 clock changes during this run: $(( $(clock_changes) - before ))" >> "$log"
    echo "qubesd restarted during this run: $([ "$(qubesd_since)" = "$qb" ] && echo no || echo yes)" >> "$log"
    echo "left: $(qvm-ls --raw-list | grep -c '^e2e-sg11398-t-') test qubes, policy file: $(ls /etc/qubes/policy.d/29-e2e-sg11398-tests.policy 2>/dev/null | wc -l)" >> "$log"
}
for arm in stock fix revert; do
    run logs/integ-$arm.log "$(tpl $arm)" test_090
done
run logs/integ-full-fix.log "$(tpl fix)"
grep -H -E '(\.\.\. |^Ran|^OK|^FAILED|adapter exit|clock changes|qubesd restarted|^left)' logs/integ-*.log
{
    echo "locked pass until $(date -u +%FT%TZ)"
    echo "qubesd restarted during the locked pass: $([ "$(qubesd_since)" = "$qubesd_start" ] && echo no || echo yes)"
    echo "dom0 clock changes during the locked pass: $(( $(clock_changes) - clock_start ))"
} >> logs/locked-pass.txt
bash scripts/cleanup.sh > logs/90-cleanup.log 2>&1
rpm -V qubes-gpg-split-dom0 >> logs/90-cleanup.log 2>&1 && echo "rpm -V qubes-gpg-split-dom0 clean" >> logs/90-cleanup.log
swaplog "END (releasing LOCK): $(tail -2 logs/90-cleanup.log | tr '\n' ' ') $(tail -2 logs/locked-pass.txt | tr '\n' ' ')"
