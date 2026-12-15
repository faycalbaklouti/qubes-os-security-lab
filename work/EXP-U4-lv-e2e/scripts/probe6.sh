VM=e2e-u4lv-pci
qvm-shutdown --wait --timeout 120 $VM
qvm-device pci assign --required $VM dom0:00_05.0 -o no-strict-reset=True
qvm-prefs $VM virt_mode pv; qvm-prefs $VM virt_mode
qvm-start $VM; echo "start rc=$?"
xl list | grep u4lv
xl pci-list $VM
qvm-run -p -u root $VM 'lspci -nn' </dev/null
journalctl -u qubesd --since "-3min" --no-pager -o cat | grep -v pam_unix | tail -5
