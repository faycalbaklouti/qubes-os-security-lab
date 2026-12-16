#!/bin/sh
# Runs in dom0 after the first boot and initial setup, from the disk labeled "labdata" mounted at /mnt.
mkdir -p /mnt/out
exec > /mnt/out/firstboot.log 2>&1
echo "== dom0 after the first boot, $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
uptime
echo "kernel command line: $(cat /proc/cmdline)"
rpm -q qubes-release qubes-core-dom0 qubes-core-admin-client qubes-anaconda-addon anaconda-core rpm
echo
echo "== keys in the RPM database of dom0"
rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n' | sort
echo
echo "== initial setup"
echo "initial-setup.service: enabled=$(systemctl is-enabled initial-setup.service 2>&1) active=$(systemctl is-active initial-setup.service 2>&1) result=$(systemctl show -p Result --value initial-setup.service 2>&1)"
echo "display manager: $(systemctl is-active display-manager.service 2>&1)"
echo "template packages left in /var/lib/qubes/template-packages: $(ls /var/lib/qubes/template-packages 2>&1 | tr '\n' ' ')"
echo
echo "== templates that qvm-template lists as installed"
qvm-template list --installed 2>&1
echo
echo "== qubes"
qvm-ls --all --fields name,class,state,label,template,netvm 2>&1
echo
echo "== defaults"
for p in default_template default_netvm updatevm clockvm default_dispvm; do echo "$p: $(qubes-prefs $p 2>&1)"; done
echo
echo "== journal of this boot: template installation and initial setup"
journalctl -b --no-pager -o short-iso 2>&1 | grep -E 'qvm-template|nogpgcheck|template-postprocess|initial-setup|qubes.PostInstall|Failed|failed' | grep -v -E 'audit|pam_unix' | tail -n 150
echo
echo "== end $(date -u +%Y-%m-%dT%H:%M:%SZ)"
sync
