VM=e2e-u4lv-pci
qvm-prefs $VM virt_mode
journalctl -u qubesd --since "-5min" --no-pager -o cat | grep -i -E "detach|pci|pv" | tail -5
grep -n "virt_mode\|pv" /usr/share/qubes/templates/libvirt/xen.xml | head -20
