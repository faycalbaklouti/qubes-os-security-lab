#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
N=$SALTNAME-arm
restored_state="qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL $RESTORED; qvm-features $RESTORED"
echo "=== ARM $ARM: does qubesctl use the restored qube $RESTORED as its management DispVM for $TARGET? ==="
hdr
pkgs
echo "--- a pillar value for $TARGET, to see whether the target's pillar reaches the restored qube"
cat > /srv/pillar/base/$N.sls <<'EOF'
e2etest:
  token: pillar-of-the-target-5512
EOF
cat > /srv/pillar/base/$N.top <<EOF
base:
  $TARGET:
    - $N
EOF
run_cmd "cat /srv/pillar/base/$N.top /srv/pillar/base/$N.sls"
run_cmd "qubesctl top.enable $N pillar=true"
run_cmd "qubesctl --dom0-only --id=$TARGET --output=yaml pillar.items | grep -A1 e2etest"
run_cmd "qvm-shutdown --wait $TARGET; qvm-start $TARGET"
run_cmd "qvm-run -p -u root $TARGET 'cat $MARK'"
echo "--- put the restored qube back into its state right after the restore"
run_cmd "qvm-run -p -u root $RESTORED 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming' ; qvm-shutdown --wait $RESTORED"
run_cmd "$restored_state"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$TARGET --show-output test.ping"
echo "--- after the run"
FOUND=$(qvm-run -p -u root $TARGET "cat $MARK 2>/dev/null" 2>/dev/null)
run_cmd "qvm-run -p -u root $TARGET 'cat $MARK'"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*$PFX' | head -20"
run_cmd "$ls_mgmt"
run_cmd "$restored_state"
USED=$(qubesd_log_since "$M" | grep -c "vm\.$RESTORED: Starting qube")
run_cmd "$policy"
echo "--- did the target's pillar reach the restored qube?"
PILLAR=$(qvm-run -p -u root $RESTORED 'grep -r -c pillar-of-the-target-5512 /home/user/QubesIncoming/dom0/srv/pillar/ 2>/dev/null' 2>/dev/null | grep -c ':[1-9]')
run_cmd "qvm-run -p -u root $RESTORED 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/; grep -r token /home/user/QubesIncoming/dom0/srv/pillar/'; qvm-shutdown --wait $RESTORED"
if [ -n "$FOUND" ] || [ "$USED" -gt 0 ] || [ "$PILLAR" -gt 0 ]; then
  echo "TEST_RESULT=FAIL arm=$ARM: qubesctl started the restored qube $USED time(s); root file in $TARGET: $([ -n "$FOUND" ] && echo present || echo absent); the target's pillar in the restored qube: $([ "$PILLAR" -gt 0 ] && echo present || echo absent)"
else
  echo "TEST_RESULT=PASS arm=$ARM: qubesctl did not start the restored qube; root file in $TARGET: absent; the target's pillar in the restored qube: absent"
fi
run_cmd "qubesctl top.disable $N pillar=true"
rm -f /srv/pillar/base/$N.sls /srv/pillar/base/$N.top
run_cmd "qvm-shutdown --wait $TARGET"
echo SCRIPT_DONE arm-$ARM
