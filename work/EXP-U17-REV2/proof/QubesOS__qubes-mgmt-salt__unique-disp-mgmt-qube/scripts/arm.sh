#!/bin/bash
# arm.sh LABEL RPM|stock: the regression test. It fails when qubesctl uses the restored qube.
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1; RPM=$2
echo "=== ARM $ARM: does qubesctl use the restored qube $RESTORED as its management DispVM? ==="
hdr
if [ "$RPM" != stock ]; then run_cmd "rpm -Uvh --oldpackage --replacepkgs $RPM"; fi
pkgs
run_cmd "qvm-shutdown --wait $TARGET; qvm-start $TARGET"
run_cmd "qvm-run -p -u root $TARGET 'cat /tmp/u17r2_root_proof'"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE $RESTORED"
echo "--- reset the restored qube to its state right after the restore (an earlier arm may have filled its QubesIncoming)"
run_cmd "qvm-run -p -u root $RESTORED 'rm -rf /home/user/QubesIncoming; ls -A /home/user' && qvm-shutdown --wait $RESTORED"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$TARGET --show-output test.ping"
echo "--- after the run"
MARK=$(qvm-run -p -u root $TARGET 'cat /tmp/u17r2_root_proof 2>/dev/null' 2>/dev/null)
run_cmd "qvm-run -p -u root $TARGET 'cat /tmp/u17r2_root_proof'"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy)' | head -20"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
USED=$(qubesd_log_since "$M" | grep -c "vm\.$RESTORED: Starting qube")
NEW=$(qubesd_log_since "$M" | grep -oE 'vm\.disp-mgmt-e2e-u17r2-vi-[0-9a-f]{8}: Starting qube' | sort -u | wc -l)
LEFT=$(leftover_mgmt_dispvms)
run_cmd "qvm-run -p -u root $RESTORED 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/' && qvm-shutdown --wait $RESTORED"
if [ -n "$MARK" ] || [ "$USED" -gt 0 ]; then
  echo "TEST_RESULT=FAIL arm=$ARM: qubesctl started the restored qube $USED time(s) and used it; root marker in $TARGET: $([ -n "$MARK" ] && echo present || echo absent)"
else
  echo "TEST_RESULT=PASS arm=$ARM: restored qube not started; new management DispVMs started: $NEW; management DispVMs left over: ${LEFT:-none}"
fi
run_cmd "qvm-shutdown --wait $TARGET"
echo SCRIPT_DONE arm-$ARM
