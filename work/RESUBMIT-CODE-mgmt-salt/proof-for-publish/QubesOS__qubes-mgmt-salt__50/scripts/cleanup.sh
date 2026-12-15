#!/bin/bash
. "$(dirname "$0")/lib.sh"
echo "=== CLEANUP: remove every throwaway qube of this run and check dom0 is as it was ==="
hdr
mine() { qvm-ls --raw-list | grep -E "^(disp-mgmt-)?$PFX"; }
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS | grep -E '^(disp-mgmt-)?$PFX'"
for q in $(mine); do qvm-kill $q > /dev/null 2>&1; done
sleep 5
for pass in 1 2 3; do
  for q in $(mine | grep '^disp-mgmt-') $(mine | grep -v -e '^disp-mgmt-' -e "^$MGMT\$" -e "^$TPL_FEDORA\$" -e "^$TPL_DEBIAN\$") $(mine | grep -e "^$MGMT\$" -e "^$TPL_FEDORA\$" -e "^$TPL_DEBIAN\$"); do
    qvm-remove --force $q 2>&1
  done
done
run_cmd "qvm-ls --raw-list | grep -c -E '^(disp-mgmt-)?$PFX'"
run_cmd "qvm-ls --raw-list | grep -c -x disp-backup-restore"
run_cmd "ls -la /run/qubes/policy.d/; $policy"
rm -f /srv/salt/$SALTNAME* /srv/pillar/base/$SALTNAME*
run_cmd "ls /srv/salt/$SALTNAME* /srv/pillar/base/$SALTNAME*; qubesctl top.enabled | grep -c $SALTNAME"
rm -f /var/log/qubes/*$PFX* /var/log/xen/console/*$PFX* /var/log/libvirt/libxl/*$PFX*
run_cmd "ls /var/log/qubes /var/log/xen/console /var/log/libvirt/libxl | grep -c -- $PFX"
run_cmd "rpm -q qubes-mgmt-salt-admin-tools; rpm -V qubes-mgmt-salt-admin-tools; echo rpm-V-exit \$?"
run_cmd "rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} sha256header=%{SHA256HEADER}\n' qubes-mgmt-salt-admin-tools; sha256sum /usr/lib/python3.13/site-packages/qubessalt/__init__.py"
echo "$(date -u +%FT%TZ) $LANE END: throwaway qubes ${PFX}* removed ($(mine | wc -l) left), $(rpm -q qubes-mgmt-salt-admin-tools) rpm-V=[$(rpm -V qubes-mgmt-salt-admin-tools 2>&1 | tr '\n' ' ')]" >> /root/pr50-test-swap.log
tail -n 1 /root/pr50-test-swap.log
echo SCRIPT_DONE cleanup
