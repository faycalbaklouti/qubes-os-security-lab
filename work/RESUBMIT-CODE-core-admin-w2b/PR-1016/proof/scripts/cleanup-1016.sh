set -u
echo "== $(date -u +%FT%TZ) cleanup after the clockvm test; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
qubes-prefs clockvm sys-net
pkill -f "qrexec-client.*-d test-clock" 2>/dev/null
qvm-shutdown --wait --timeout 150 test-clock test-call1 test-call2 test-call3; echo "qvm-shutdown rc=$?"
qvm-remove -f test-clock test-call1 test-call2 test-call3; echo "qvm-remove rc=$?"
echo "clockvm=[$(qubes-prefs clockvm)]; left over: qubes [$(qvm-ls --raw-list | grep -E '^(test-|disp[0-9])' | tr '\n' ' ')] qrexec-client for the test clockvm: $(pgrep -fc 'qrexec-client.*-d test-clock')"
