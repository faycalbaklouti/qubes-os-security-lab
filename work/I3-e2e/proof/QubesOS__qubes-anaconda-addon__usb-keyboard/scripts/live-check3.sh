echo "## boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
echo "## /proc/cmdline"; cat /proc/cmdline
echo "## policy"; grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
echo "## qvm-ls"; qvm-ls --fields NAME,STATE,CLASS 2>&1 | grep -E 'NAME|sys-'
echo "## lsusb in sys-usb"; timeout 120 qvm-run -p --no-gui sys-usb 'lsusb' 2>&1
echo "## input sender units in sys-usb"; timeout 60 qvm-run -p --no-gui sys-usb 'systemctl --no-pager --all list-units "qubes-input-sender*"' 2>&1 | grep -E 'qubes-input|UNIT'
echo "## dom0 journal: qrexec decisions for qubes.Input*"
journalctl -b --no-pager -o short-iso | grep -E 'qubes\.Input(Keyboard|Mouse|Tablet)' | tail -10
echo "## dom0 input-proxy receiver processes"; pgrep -af 'qubes-input-proxy-receiver' | cut -c1-160
