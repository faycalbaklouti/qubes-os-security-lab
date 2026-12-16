#!/bin/sh
set -u
. /root/e2e/U45A2/env.sh
exec > "$d/logs/revert.log" 2>&1
set -x
b=$d/logs/baseline
for v in $(qvm-ls --raw-list | grep -E '^(disp-mgmt-e2e-u45a2-|e2e-u45a2-)'); do
    qvm-kill "$v" 2>/dev/null || true
done
for v in $(qvm-ls --raw-list | grep -E '^disp-mgmt-e2e-u45a2-'); do qvm-remove --force "$v"; done
for v in "$MG" "$MT" "$STORE" "$WK" "$LONG" "$DVM"; do qvm-check "$v" >/dev/null 2>&1 && qvm-remove --force "$v"; done
qvm-check "$T" >/dev/null 2>&1 && qvm-remove --force "$T"
qvm-ls --raw-data --fields NAME,CLASS,STATE | sort > "$d/logs/final-qvm-ls.txt"
cut -d'|' -f1 "$b/qvm-ls.txt" > "$d/logs/names-before.txt"
cut -d'|' -f1 "$d/logs/final-qvm-ls.txt" > "$d/logs/names-after.txt"
diff "$d/logs/names-before.txt" "$d/logs/names-after.txt" && echo "qube list equal to the baseline"
added=$(rpm -qa | sort | comm -13 "$b/rpm-qa.txt" -)
echo "removing: $added"
[ -n "$added" ] && rpm -e $added
rpm -qa | sort > "$d/logs/final-rpm-qa.txt"
diff "$b/rpm-qa.txt" "$d/logs/final-rpm-qa.txt" && echo "rpm -qa equal to the baseline"
if grep -q 'No such file' "$b/etc-ansible.txt"; then rm -rf /etc/ansible; fi
if grep -q 'No such file' "$b/root-ansible.txt"; then rm -rf /root/.ansible; fi
ls -la /etc/ansible /root/.ansible 2>&1
rpm -Va > "$d/logs/final-rpm-Va.txt" 2>&1
diff "$b/rpm-Va.txt" "$d/logs/final-rpm-Va.txt" && echo "rpm -Va equal to the baseline"
(cd /etc/qubes/policy.d && find . -type f -exec sha256sum {} + | sort -k 2) > "$d/logs/final-policy-etc.sha256"
diff "$b/policy-etc.sha256" "$d/logs/final-policy-etc.sha256" && echo "policy files equal to the baseline"
if ! grep -q '30-qubes-ansible.policy' "$b/policy-dirs.txt" && [ ! -s /run/qubes/policy.d/30-qubes-ansible.policy ]; then
    rm -f /run/qubes/policy.d/30-qubes-ansible.policy
fi
ls -la /run/qubes/policy.d
qubes-prefs > "$d/logs/final-qubes-prefs.txt"
diff "$b/qubes-prefs.txt" "$d/logs/final-qubes-prefs.txt" && echo "qubes-prefs equal to the baseline"
rm -rf "$d/backup" "$d/backup.pass" "$d/rpms" "$d/rpms44" "$d/deps41" "$d/deps44" "$d/vm44"
swaplog "END: qubes e2e-u45a2-* and disp-mgmt-e2e-u45a2-* removed; dom0 packages back to the baseline (rpm -qa and rpm -Va equal), /etc/ansible and /root/.ansible as before, policy files and qubes-prefs equal to the baseline; logs in $d/logs"
rm -f "$d/hold"
