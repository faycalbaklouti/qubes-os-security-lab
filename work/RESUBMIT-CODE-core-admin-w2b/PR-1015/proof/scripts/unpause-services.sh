set -u
echo "== $(date -u +%FT%TZ) unpause the service qubes for the preloaded-disposable test (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)); installed $(rpm -q qubes-core-dom0)"
for q in sys-net sys-firewall sys-usb; do
  [ "$(qvm-ls --raw-data --fields state $q)" = Paused ] && { qvm-unpause $q; echo "qvm-unpause $q rc=$?"; }
done
echo "service qubes: $(qvm-ls --raw-data --fields name,state | grep -E '^sys-(usb|firewall|net)\|' | tr '\n' ' ')"
echo "test-dvm: preload-dispvm-max=[$(qvm-features test-dvm preload-dispvm-max 2>/dev/null)] rules: $(qvm-firewall --raw test-dvm list 2>&1 | tr '\n' ' ')"
echo "disposables: [$(qvm-ls --raw-list | grep -E '^disp[0-9]+$' | tr '\n' ' ')]"
