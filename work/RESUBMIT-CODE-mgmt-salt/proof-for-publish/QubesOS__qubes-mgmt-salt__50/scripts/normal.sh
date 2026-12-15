#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
echo "=== NORMAL USE ($ARM) ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools

echo "--- 1. a halted AppVM target, twice in a row: the management DispVM is created, used and removed each time, and the target is shut down again"
run_cmd "qvm-shutdown --wait $PLAIN; qvm-ls --raw-data --fields NAME,STATE $PLAIN"
for i in 1 2; do
  M=$(now)
  run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
  run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube|Removing volume private)'"
  run_cmd "$ls_mgmt; qvm-ls --raw-data --fields NAME,STATE $PLAIN"
done

echo "--- 2. a running AppVM target stays running"
run_cmd "qvm-start $PLAIN; qvm-ls --raw-data --fields NAME,STATE $PLAIN"
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "$ls_mgmt; qvm-ls --raw-data --fields NAME,STATE $PLAIN"

echo "--- 3. state.highstate on an AppVM, with a user top file and pillar"
cat > /srv/salt/$SALTNAME.sls <<'EOF'
/home/user/state-ok:
  file.managed:
    - user: user
    - contents: "state applied, pillar token: {{ salt['pillar.get']('e2etest:token', 'MISSING') }}"
EOF
cat > /srv/salt/$SALTNAME.top <<EOF
base:
  $PLAIN:
    - $SALTNAME
EOF
cat > /srv/pillar/base/$SALTNAME.sls <<'EOF'
e2etest:
  token: pillar-ok-7741
EOF
cp /srv/salt/$SALTNAME.top /srv/pillar/base/$SALTNAME.top
run_cmd "qubesctl top.enable $SALTNAME && qubesctl top.enable $SALTNAME pillar=true"
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output state.highstate"
run_cmd "qvm-run -p $PLAIN 'cat /home/user/state-ok'"
run_cmd "$ls_mgmt"
run_cmd "qubesctl top.disable $SALTNAME && qubesctl top.disable $SALTNAME pillar=true"
rm -f /srv/salt/$SALTNAME.sls /srv/salt/$SALTNAME.top /srv/pillar/base/$SALTNAME.sls /srv/pillar/base/$SALTNAME.top
run_cmd "qvm-shutdown --wait $PLAIN"

echo "--- 4. a dom0-only run: no management DispVM is involved"
cat > /srv/salt/$SALTNAME-dom0.sls <<EOF
$L/dom0-state-ok:
  file.managed:
    - contents: "dom0 state applied"
EOF
M=$(now)
run_cmd "qubesctl --show-output state.sls $SALTNAME-dom0 test=True"
run_cmd "qubesctl --show-output state.sls $SALTNAME-dom0"
run_cmd "cat $L/dom0-state-ok"
run_cmd "qubesctl --dom0-only state.show_top"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -c 'disp-mgmt-$PFX'"
rm -f /srv/salt/$SALTNAME-dom0.sls $L/dom0-state-ok

echo "--- 5. two AppVMs at once"
M=$(now)
run_cmd "qubesctl --skip-dom0 --max-concurrency 2 --targets=$PLAIN,$OTHER --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-shutdown --wait $PLAIN $OTHER"

echo "--- 6. a target whose name is longer than 21 characters"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$SP1 --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "$ls_mgmt"
run_cmd "qvm-shutdown --wait $SP1"
echo SCRIPT_DONE normal-$ARM
