#!/bin/bash
# Lane UNBLOCK-VNC: remove every throwaway qube and the temporary qrexec policy file, then count leftovers
echo "### cleanup on dom0 $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id) ($(date -u +%FT%TZ))"
qvm-ls --raw-data --fields NAME,STATE,CLASS | grep e2e-vnc
qvm-shutdown --wait e2e-vnc-gui e2e-vnc-cli 2>&1
qvm-shutdown --wait e2e-vnc-net e2e-vnc-tpl 2>&1
qvm-remove -f e2e-vnc-gui e2e-vnc-cli 2>&1
qvm-remove -f e2e-vnc-net 2>&1
qvm-remove -f e2e-vnc-tpl 2>&1
rm -fv /etc/qubes/policy.d/30-e2e-vnc.policy
echo "### leftovers (each count should be 0)"
echo "qvm-ls e2e-vnc*:             $(qvm-ls --raw-data --fields NAME | grep -c e2e-vnc)"
echo "policy.d files e2e-vnc*:     $(ls /etc/qubes/policy.d/ | grep -c e2e-vnc)"
echo "policy.d lines naming them:  $(grep -r e2e-vnc /etc/qubes/policy.d/ 2>/dev/null | wc -l)"
echo "qube dirs:                   $(ls /var/lib/qubes/appvms /var/lib/qubes/vm-templates 2>/dev/null | grep -c e2e-vnc)"
echo "LVM volumes:                 $(lvs --noheadings -o lv_name 2>/dev/null | grep -c e2e-vnc)"
echo "qubes.xml mentions:          $(grep -c e2e-vnc /var/lib/qubes/qubes.xml)"
echo "running Xen domains:         $(xl list | grep -c e2e-vnc)"
echo "default_guivm: $(qubes-prefs default_guivm)"
qvm-ls --raw-data --fields NAME,STATE | grep -v Halted
