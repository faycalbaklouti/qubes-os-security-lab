#!/bin/bash
# Runs in dom0 as root: remove everything the live run added, then show that nothing is left
set -u
UENV=(sudo -u user env XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus)
"${UENV[@]}" systemctl --user stop securedrop-usb-attach.service sdw-notify.timer 2>&1
rpm -e securedrop-workstation-dom0-config securedrop-dom0-manager 2>&1 | grep -v DeprecationWarning | grep -v HAS_ | grep -v hasattr
rm -rf /home/user/.config/securedrop-manage /tmp/run-ts
qvm-run -p -u user vault 'for d in $(cut -d" " -f2 /tmp/run/devs); do udisksctl unmount -b $d 2>/dev/null; udisksctl loop-delete -b $d; done; rm -rf /tmp/run; sudo rm -rf /run/media/user/CL; findmnt -rn -o TARGET | grep /run/media/user/ || echo "vault: nothing mounted under /run/media/user"; losetup -a | grep /tmp/run || echo "vault: no loop devices left"'
qvm-shutdown --wait --timeout 120 vault
echo "--- leftovers (expect none)"
rpm -q securedrop-workstation-dom0-config securedrop-dom0-manager
ls -d /usr/share/securedrop /etc/qubes/policy.d/3*-securedrop* /etc/systemd/logind.conf.d/10-securedrop* /srv/salt/securedrop_salt /usr/bin/securedrop-submission-key /home/user/.config/securedrop-manage 2>&1
ls /etc/systemd/user/default.target.wants/ | grep -i -E "sdw|securedrop" || echo "no securedrop user units enabled"
qubesctl top.enabled 2>/dev/null | grep -i securedrop || echo "securedrop top not enabled"
qvm-check --running vault 2>&1
