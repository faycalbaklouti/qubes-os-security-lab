#!/bin/bash
# Lane UNBLOCK-VNC: record how the throwaway qubes were set up (before cleanup)
echo "### setup state on dom0 $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id) ($(date -u +%FT%TZ))"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM,IP,LABEL | grep e2e-vnc
for q in e2e-vnc-gui e2e-vnc-net e2e-vnc-cli e2e-vnc-tpl; do
  echo "--- $q prefs (non-default and relevant)"
  qvm-prefs "$q" | grep -E '^(netvm|guivm|audiovm|maxmem|memory|template|provides_network|label|virt_mode|kernel) '
  echo "--- $q services"; qvm-service "$q"
done
echo "--- e2e-vnc-tpl template features (excerpt)"
qvm-features e2e-vnc-tpl | grep -E '^(os|os-distribution|os-version|template-name|selinux)'
echo "--- dom0 /etc/qubes/policy.d/30-e2e-vnc.policy"
cat /etc/qubes/policy.d/30-e2e-vnc.policy
echo "--- upstream salt formula used as the reference (qvm.sys-gui-vnc)"
F=/srv/formulas/base/virtual-machines-formula/qvm
rpm -qf $F/sys-gui-vnc.sls
sed -n '/load_yaml/,/endload/p' $F/sys-gui-vnc.sls
echo "--- inside e2e-vnc-gui: how qubes.ConnectTCP reaches the port (qrexec socket service)"
qvm-run -q -p -u root e2e-vnc-gui 'ls -l /etc/qubes-rpc/qubes.ConnectTCP; cat /etc/qubes/rpc-config/qubes.ConnectTCP; rpm -qf /etc/qubes-rpc/qubes.ConnectTCP'
echo "--- inside e2e-vnc-gui: qvm.sys-gui-template packages (Fedora list) and the lightdm drop-in"
qvm-run -q -p -u root e2e-vnc-gui 'bash -s' < /root/e2e/unblock-vnc/tplcheck.sh
