set -u
echo "== $(date -u +%FT%TZ) integration tests, $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
(cd /usr/lib/python3.13/site-packages/qubes && sha256sum vm/dispvm.py tests/integ/dispvm.py)
echo "disposables before: [$(qvm-ls --raw-list | grep -E '^disp[0-9]+$' | tr '\n' ' ')]"
systemctl stop qubesd; echo "qubesd: $(systemctl is-active qubesd)"
cd /root/prtest
for t in $TESTS; do
  echo "\$ QUBES_TEST_TEMPLATES=fedora-44-xfce python3 -m qubes.tests.run -v qubes.tests.integ.dispvm/TC_21_DispVM_Preload/$t"
  QUBES_TEST_TEMPLATES=fedora-44-xfce timeout 1500 python3 -m qubes.tests.run -v "qubes.tests.integ.dispvm/TC_21_DispVM_Preload/$t" > /root/prtest/run/integ-$t.out 2>&1
  echo "exit=$?"
  grep -E "$t|^Ran |^OK|^FAILED|AssertionError|Error:|Traceback" /root/prtest/run/integ-$t.out | cut -c1-230 | tail -n 14
done
systemctl start qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
echo "qubesd: $(systemctl is-active qubesd) (answers after ${i}s); leftover test qubes: [$(qvm-ls --raw-list | grep -E '^(test-inst-|test-cls-|disp[0-9])' | tr '\n' ' ')]"
