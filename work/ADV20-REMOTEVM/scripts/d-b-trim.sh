qvm-prefs sys-usb autostart False; qvm-shutdown --wait --timeout 90 sys-usb; qvm-prefs sys-firewall maxmem 800
sleep 5; xl info | grep free_memory; xl list | awk '{print $1, $3}' | column -t