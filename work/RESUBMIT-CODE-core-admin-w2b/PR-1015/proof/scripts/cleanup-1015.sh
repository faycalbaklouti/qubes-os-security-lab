set -u
echo "== $(date -u +%FT%TZ) cleanup after the preloaded-disposable test; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-features test-dvm preload-dispvm-max 0
for i in $(seq 60); do [ -z "$(qvm-ls --raw-list | grep -E '^disp[0-9]+$')" ] && break; sleep 3; done
qvm-shutdown --wait --timeout 120 test-app 2>/dev/null
qvm-remove -f test-dvm test-app; echo "qvm-remove rc=$?"
echo "left over: qubes [$(qvm-ls --raw-list | grep -E '^(test-|disp[0-9])' | tr '\n' ' ')]"
