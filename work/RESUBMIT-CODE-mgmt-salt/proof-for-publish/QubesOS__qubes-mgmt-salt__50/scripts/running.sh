#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
echo "=== RUNNING $ARM: the restored qube $RESTORED is already running when qubesctl is called for $TARGET ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "qvm-shutdown --wait $TARGET; qvm-start $TARGET"
run_cmd "qvm-start --skip-if-running $RESTORED; qvm-run -p -u root $RESTORED 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming'"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $RESTORED"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$TARGET --show-output test.ping"
echo "--- after the run"
FOUND=$(qvm-run -p -u root $TARGET "cat $MARK 2>/dev/null" 2>/dev/null)
run_cmd "qvm-run -p -u root $TARGET 'cat $MARK'"
STATE=$(qvm-ls --raw-data --fields STATE $RESTORED)
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $RESTORED"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*$PFX' | head -20"
run_cmd "$policy"
if [ -n "$FOUND" ]; then
  echo "TEST_RESULT=FAIL arm=$ARM: root file in $TARGET: present; the restored qube is $STATE after the run"
else
  echo "TEST_RESULT=PASS arm=$ARM: root file in $TARGET: absent; the restored qube is $STATE after the run"
fi
run_cmd "qvm-shutdown --wait $RESTORED $TARGET"
echo SCRIPT_DONE running-$ARM
