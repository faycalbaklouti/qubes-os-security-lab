#!/bin/bash
# mustkeep.sh LABEL: normal qubesctl use that goes through the patched code, or right past it
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1
echo "=== MUST KEEP WORKING ($ARM) ==="
hdr
remove_stale_mgmt_dispvm $PLAIN
rpm -q qubes-mgmt-salt-admin-tools

echo "--- 1. an AppVM target: the management DispVM is created, used and removed"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"

echo "--- 2. state.highstate on an AppVM, with a user top file and pillar enabled by top.enable"
cat > /srv/salt/e2e-u17r2.sls <<'EOF'
/home/user/u17r2-state-ok:
  file.managed:
    - user: user
    - contents: "state applied, pillar token: {{ salt['pillar.get']('u17r2:token', 'MISSING') }}"
EOF
cat > /srv/salt/e2e-u17r2.top <<'EOF'
base:
  e2e-u17r2-plain:
    - e2e-u17r2
EOF
cat > /srv/pillar/base/e2e-u17r2.sls <<'EOF'
u17r2:
  token: pillar-ok-7741
EOF
cp /srv/salt/e2e-u17r2.top /srv/pillar/base/e2e-u17r2.top
run_cmd "qubesctl top.enable e2e-u17r2 && qubesctl top.enable e2e-u17r2 pillar=true"
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output state.highstate"
run_cmd "qvm-run -p $PLAIN 'cat /home/user/u17r2-state-ok'"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
run_cmd "qubesctl top.disable e2e-u17r2 && qubesctl top.disable e2e-u17r2 pillar=true"
rm -f /srv/salt/e2e-u17r2.sls /srv/salt/e2e-u17r2.top /srv/pillar/base/e2e-u17r2.sls /srv/pillar/base/e2e-u17r2.top
run_cmd "qvm-shutdown --wait $PLAIN"

echo "--- 3. a dom0-only run: no management DispVM is involved"
cat > /srv/salt/e2e-u17r2-dom0.sls <<'EOF'
/root/completion-20261212/EXP-U17-REV2/dom0-state-ok:
  file.managed:
    - contents: "dom0 state applied"
EOF
M=$(now)
run_cmd "qubesctl --show-output state.sls e2e-u17r2-dom0"
run_cmd "cat $L/dom0-state-ok"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -c 'disp-mgmt'"
rm -f /srv/salt/e2e-u17r2-dom0.sls $L/dom0-state-ok

echo "--- 4. two templates at once, Fedora and Debian"
M=$(now)
run_cmd "qubesctl --skip-dom0 --max-concurrency 2 --targets=fedora-44-xfce,debian-13-xfce --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"

echo "--- 5. a management DispVM template that can't be used: clear error, no qube left behind"
run_cmd "qvm-prefs default-mgmt-dvm template_for_dispvms False"
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
run_cmd "qvm-prefs default-mgmt-dvm template_for_dispvms True"
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE mustkeep-$ARM
