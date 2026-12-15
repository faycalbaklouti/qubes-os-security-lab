set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

{
echo "== $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-admin-client qubes-core-qrexec-dom0 qubes-core-qrexec qubes-manager qubes-desktop-linux-manager qubes-gui-daemon qubes-input-proxy qubes-usb-proxy-dom0 qubes-db-dom0 xen-hypervisor kernel qubes-gpg-split-dom0 qubes-u2f-dom0 qubes-ctap-dom0 qubes-yubikey-dom0 qubes-mgmt-salt-dom0-virtual-machines authselect sssd-client pam 2>&1
uname -r
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'
echo "== qvm-ls"; timeout 60 qvm-ls -O NAME,STATE,CLASS,TEMPLATE,NETVM,IP,VIRT_MODE,MEMORY
echo "== pci"; timeout 60 qvm-pci 2>&1 | head -30
echo "== usb in lspci"; lspci -nn | grep -i -E 'usb|xhci'
echo "== sys-usb/sys-net"; timeout 30 qvm-prefs sys-usb virt_mode; timeout 30 qvm-prefs sys-net virt_mode
echo "== cmdline"; cat /proc/cmdline; grep CMDLINE /etc/default/grub
echo "== policy dir"; ls -la /etc/qubes/policy.d/ /etc/qubes-rpc/policy/ 2>&1 | head -40
echo "== prefs"; timeout 30 qubes-prefs
} 2>&1 | tee inventory.txt

