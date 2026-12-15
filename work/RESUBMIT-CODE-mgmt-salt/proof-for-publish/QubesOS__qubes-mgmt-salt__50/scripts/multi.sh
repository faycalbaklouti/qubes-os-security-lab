#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
T=$PLAIN,$OTHER,$TPL_FEDORA,$TPL_DEBIAN
N=$SALTNAME-multi
echo "=== MULTI $ARM: state.highstate on two AppVMs and a Fedora and a Debian template in one call, at the default concurrency ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
cat > /srv/salt/$N.sls <<'EOF'
/tmp/e2e-state-ok:
  file.managed:
    - contents: "state applied"
EOF
cat > /srv/salt/$N.top <<EOF
base:
  $PLAIN:
    - $N
  $OTHER:
    - $N
  $TPL_FEDORA:
    - $N
  $TPL_DEBIAN:
    - $N
EOF
run_cmd "cat /srv/salt/$N.top /srv/salt/$N.sls"
run_cmd "qubesctl top.enable $N"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $PLAIN $OTHER $TPL_FEDORA $TPL_DEBIAN"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$T --show-output state.highstate test=True"
run_cmd "$ls_mgmt; $policy"
run_cmd "qubesctl --skip-dom0 --targets=$T --show-output state.highstate"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $PLAIN $OTHER $TPL_FEDORA $TPL_DEBIAN"
run_cmd "qubesctl top.disable $N"
rm -f /srv/salt/$N.sls /srv/salt/$N.top
echo SCRIPT_DONE multi-$ARM
