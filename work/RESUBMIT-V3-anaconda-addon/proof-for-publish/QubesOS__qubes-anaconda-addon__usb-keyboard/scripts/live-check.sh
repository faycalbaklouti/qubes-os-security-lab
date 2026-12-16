echo "## boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
echo "## rpm -q"; rpm -q qubes-anaconda-addon qubes-mgmt-salt-dom0-virtual-machines qubes-core-dom0 qubes-input-proxy xen-hypervisor
echo "## uname -r: $(uname -r)"; xl info | grep -E '^xen_(version|extra)|virt_caps'
echo "## sha256 spoke"; sha256sum /usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
echo "## /proc/cmdline"; cat /proc/cmdline
echo "## /etc/qubes/policy.d/50-config-input.policy"; cat /etc/qubes/policy.d/50-config-input.policy
echo "## qvm-ls"; qvm-ls --fields NAME,STATE,CLASS,TEMPLATE 2>&1
echo "## qvm-prefs sys-usb (selected)"; qvm-prefs sys-usb 2>&1 | grep -E '^(klass|template|autostart|virt_mode|netvm|memory|maxmem) '
echo "## qvm-pci ls sys-usb"; qvm-pci ls sys-usb 2>&1
echo "## lspci USB controllers in dom0 view"; lspci -nn | grep -i usb
echo "## dom0 USB devices (sysfs)"; ls /sys/bus/usb/devices/ 2>&1 | tr '\n' ' '; echo
echo "## lsusb in sys-usb"; timeout 120 qvm-run -p --no-gui sys-usb 'lsusb' 2>&1
echo "## qubes-input-sender services in sys-usb"; timeout 60 qvm-run -p --no-gui sys-usb 'systemctl --no-pager list-units "qubes-input-sender*"' 2>&1 | head -10
echo "## qrexec policy decision for keyboard (dry run)"; qrexec-policy-admin-client 2>/dev/null | head -1; 
journalctl -b --no-pager -o short-iso | grep -E 'qubes.InputKeyboard' | tail -5
