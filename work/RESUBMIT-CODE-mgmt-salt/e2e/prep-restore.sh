#!/bin/bash
. "$(dirname "$0")/lib.sh"
echo "=== PREP-RESTORE: a management DVM template whose template has the restore tool ==="
echo "The paranoid-mode restore runs qvm-backup-restore inside a DispVM made from the global management_dispvm."
echo "This host's fedora-44-xfce has no qubes-core-admin-client, so a clone of it gets the package and its missing dependencies."
hdr
run_cmd "qubes-prefs | grep -E '^(management_dispvm|default_dispvm) '"
qvm-check -q $RTPL 2>/dev/null || run_cmd "qvm-clone fedora-44-xfce $RTPL && qvm-prefs $RTPL maxmem 1500 && qvm-prefs $RTPL netvm ''"
run_cmd "qvm-start --skip-if-running $RTPL"
run_cmd "qvm-run -p -u root $RTPL 'rpm -q qubes-core-admin-client scrypt qubes-repo-templates qubes-rpm-oxide python3-qubesadmin python3-pyyaml zstd xterm; mkdir -p /root/vmrpms' < /dev/null"
for f in $L/vmrpms/*.rpm; do
  run_cmd "qvm-run -p -u root $RTPL 'cat > /root/vmrpms/$(basename $f)' < $f"
done
run_cmd "sha256sum $L/vmrpms/*.rpm"
run_cmd "qvm-run -p -u root $RTPL 'cd /root/vmrpms && sha256sum *.rpm && rpm -K *.rpm && rpm -Uvh --replacepkgs *.rpm; rpm -q qubes-core-admin-client scrypt qubes-repo-templates qubes-rpm-oxide; command -v qvm-backup-restore scrypt' < /dev/null"
run_cmd "qvm-shutdown --wait $RTPL"
qvm-check -q $RDVM 2>/dev/null || run_cmd "qvm-create --class AppVM --template $RTPL --label black $RDVM && qvm-prefs $RDVM template_for_dispvms True && qvm-prefs $RDVM netvm '' && qvm-features $RDVM internal 1 && qvm-prefs $RDVM maxmem 1500"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE $RTPL $RDVM"
echo SCRIPT_DONE prep-restore
