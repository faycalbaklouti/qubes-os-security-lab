#!/bin/bash
# Undo setup.sh: the three qubes, the three templates and the policy file.
# The output also goes to logs/90-cleanup-all.log, so a second call (from
# run-all.sh) doesn't hide the first.
set -u
cd /root/e2e/SG11398B; . ./lib.sh
{
    echo "cleanup at $(date -u +%FT%TZ)"
    for q in "$V" "$A" "$B" "$(tpl stock)" "$(tpl fix)" "$(tpl revert)"; do
        if qvm-check --quiet "$q" 2>/dev/null; then
            qvm-shutdown --wait --quiet "$q" 2>/dev/null
            qvm-remove -f "$q"
        fi
    done
    rm -f /etc/qubes/policy.d/29-e2e-sg11398.policy
    rpm -V qubes-gpg-split-dom0 && echo "rpm -V qubes-gpg-split-dom0 clean"
    echo "dom0 package list: $(rpm -qa | sort | sha256sum | cmp -s - logs/dom0-rpms-before.txt && echo 'the same as at the start of the run' || echo 'differs from the start of the run')"
    echo "left: $(qvm-ls --raw-list | grep -c '^e2e-sg11398') qubes, policy file: $(ls /etc/qubes/policy.d/29-e2e-sg11398.policy 2>/dev/null | wc -l), test-inst qubes: $(qvm-ls --raw-list | grep -c '^test-inst-')"
} 2>&1 | tee -a logs/90-cleanup-all.log
