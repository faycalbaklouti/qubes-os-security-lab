xenstore-ls -f | grep -E "device/pci|backend/pci" | head -30
qvm-run -p -u root e2e-u4lv-pci 'lspci -nn | grep -i eth' </dev/null
journalctl -u qubesd --since "-10min" --no-pager -o cat | grep -i -E "detach|pci" | tail
