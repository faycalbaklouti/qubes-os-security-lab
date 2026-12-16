#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/mgmt-teardown.log" 2>&1
set -x
qvm-shutdown --wait "$MG" || true
qvm-remove --force "$MG" "$MT"
inc=/etc/qubes/policy.d/include
cp -a "$d/policy-backup/admin-local-rwx" "$d/policy-backup/admin-global-ro" "$d/policy-backup/admin-local-ro" "$inc/"
rm -f "$MGPOL"
(cd /etc/qubes/policy.d && find . -type f -exec sha256sum {} + | sort -k 2) > "$d/logs/policy-etc-after-mgmt.sha256"
diff "$d/logs/baseline/policy-etc.sha256" "$d/logs/policy-etc-after-mgmt.sha256" && echo "policy files equal to the baseline"
python3 -c 'from qrexec.policy.parser import FilePolicy; FilePolicy(); print("policy parses")'
