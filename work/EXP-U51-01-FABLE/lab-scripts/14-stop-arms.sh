#!/bin/bash
date -u +%FT%TZ
pkill -f 30-arms.sh; pkill -f run-arms.sh; pkill -f gui-permissions-test.sh
for i in $(seq 1 30); do pgrep -f 'salt-call|qubesctl' > /dev/null || break; sleep 2; done
pgrep -af 'salt-call|qubesctl|gui-permissions|run-arms|30-arms' | grep -v 14-stop || echo "no test process left"
qvm-ls --no-spinner --fields NAME,STATE | grep -E 'sys-gui|created-from-gui|work'
ls -la /var/cache/salt/minion/ /var/cache/salt/minion/files/base/qvm/ 2>/dev/null | head -40
cat /var/cache/salt/minion/roots/hash/base/qvm/template-gui.jinja.hash.md5; echo
stat -c '%Y %y %n' /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
rpm -q --scripts qubes-mgmt-salt-base qubes-mgmt-salt-base-topd qubes-mgmt-salt-dom0 qubes-mgmt-salt 2>/dev/null | grep -n -E "clear_cache|sync_all|^(pre|post)|package" | head -30
date -u +%FT%TZ
