#!/bin/bash
# Stage 1 of the end-to-end setup for arkenoi/qubes-dispvm-fetch#2, run in dom0 as root.
# Creates three throwaway qubes (role names; see README.md):
#   server            server qube: net qube of the two disposable templates, serves HTTP
#   dvm-clean         clean disposable template
#   dvm-compromised   compromised disposable template
# No dom0 package, policy or global setting is changed.
set -eu
rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-dom0-linux qubes-core-qrexec-dom0
xl info | grep -E '^(xen_version|release) '
for vm in server dvm-clean dvm-compromised; do
    if qvm-check -q "$vm" 2>/dev/null; then echo "already exists: $vm"; exit 1; fi
done
qvm-create --class AppVM --template fedora-44-xfce --label red server
qvm-prefs server netvm ''
qvm-prefs server provides_network True
for vm in dvm-clean dvm-compromised; do
    qvm-create --class AppVM --template fedora-44-xfce --label orange "$vm"
    qvm-prefs "$vm" template_for_dispvms True
    qvm-prefs "$vm" netvm server
done
qvm-start server
qvm-run -p -u root server 'rpm -q git-core curl python3; ls -l /usr/libexec/git-core/git-http-backend; ip -4 -o addr show dev eth0 2>/dev/null; echo PATH=$PATH'
echo "srv ip (qubesd): $(qvm-prefs server ip)  visible_ip: $(qvm-prefs server visible_ip)"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | grep -E "^(server|dvm-clean|dvm-compromised|fedora-44-git)\|"
