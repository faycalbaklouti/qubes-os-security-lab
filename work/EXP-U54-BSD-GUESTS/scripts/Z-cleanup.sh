#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
echo "### cleanup: every qube and file this audit added to the shared lab"
run cat /proc/sys/kernel/random/boot_id
run date -u
for q in e2e-u54-obsd e2e-u54-lin e2e-u54-onet e2e-u54-upd e2e-u54-dl e2e-u54-fw openbsd-8; do
	if qvm-check -q "$q" 2>/dev/null; then
		qvm-check -q --running "$q" 2>/dev/null && { qvm-shutdown --wait --timeout 120 "$q" < /dev/null || qvm-kill "$q" < /dev/null; }
		run qvm-remove -f "$q"
	else
		echo "$q: not present"
	fi
done
run rm -f /etc/qubes/policy.d/20-e2e-u54.policy
run ls /etc/qubes/policy.d/
run ls -la /etc/qubes/repo-templates /etc/qubes/repo-templates/keys
echo "\$ qvm-ls (anything left from this audit?)"; qvm-ls --raw-data --fields NAME,STATE | grep -E 'e2e-u54|openbsd' ; echo "[grep rc=$? ; 1 means nothing left]"
echo "\$ volumes left"; lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -E 'e2e-u54|openbsd'; echo "[grep rc=$? ; 1 means nothing left]"
run ls -la /root/.cache/qvm-template /var/lib/qubes/vm-templates
run rm -rf "$L/repo" "$L/dl" "$L/chkdb" "$L/RPM-GPG-KEY-u54-demo" "$L/u54-thirdparty.repo" "$L/qubes-bsd-guests.repo" "$L/RPM-GPG-KEY-qubes-bsd-guests" "$L/marker.before"
flock -n /root/e2e/LOCK echo "lab lock: free" || echo "lab lock: HELD"
run xl info free_memory
echo "Z-RESULT done"
