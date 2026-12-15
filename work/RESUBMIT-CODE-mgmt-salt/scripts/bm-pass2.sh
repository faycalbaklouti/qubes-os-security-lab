set -u
L=/root/e2e/RESUBMIT-CODE-mgmt-salt
[ "$(cat /proc/sys/kernel/random/boot_id)" = "2b9452b8-8c8e-474c-81a2-e988c10e27da" ] || { echo WRONG_HOST; exit 1; }
pgrep -af "$L/(chain|phase|window|after)\.sh" | grep -v pgrep && { echo "STILL_RUNNING"; exit 1; }
cd $L/logs
mkdir -p pass1
cp -p *.log *.out *.txt pass1/ 2>/dev/null
rm -f arm-*.log running-*.log parallel-main.log restore-.log removed-fix.log probe-*.log probe-*.out \
  *-fix.log *-fix.out *-fix-*.log *-fix-*.out window-fix-*.log window-revert.log window-stock.log \
  window-main-1.log window-main-7.log window-restore.log chain-*.out
echo "--- kept in logs/ (main steps of the first pass)"
ls
echo "--- pass1/: $(ls pass1 | wc -l) files"
echo "--- qubes"
qvm-ls --raw-data --fields NAME,STATE,CLASS | grep -E '^(disp-mgmt-|disp-backup-restore|e2e-rcms)'
rpm -q qubes-mgmt-salt-admin-tools; rpm -V qubes-mgmt-salt-admin-tools; echo "rpm -V exit $?"
qubes-prefs | grep '^management_dispvm '
ls /run/qubes/policy.d/ | grep -c salt
sha256sum $L/rpms/*.rpm
echo PASS2_READY
