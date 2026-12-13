#!/bin/bash
cd /srv/e2e/if1/build/w
for s in src-origin_main t1-main-plus-klass-test src-vm-klass-dom0 t2-main-plus-ls-s-test src-qvm-device-ls-s-filter src-v4.3.36 src-r43-vm-klass-dom0 src-r43-qvm-device-ls-s-filter; do
  echo "== $s"
  grep -A1 -E "^(test_021_klass_dom0|test_007_list_assignments_of_other_vms) " u2.$s.targeted.log | grep -oE "(test_0(21|07)_[a-z_0-9]+ \(|\.\.\. [A-Za-z]+$)" | tr '\n' ' '; echo
  echo "targeted: $(grep -E '^(Ran|OK|FAILED)' u2.$s.targeted.log | tr '\n' ' ')"
  echo "run-tests: $(grep -E '^(Ran|OK|FAILED)' u2.$s.full.log | tr '\n' ' ')"
done
echo "== failed-test lists vs baseline (run-tests)"
for p in "src-origin_main t1-main-plus-klass-test" "src-origin_main src-vm-klass-dom0" "src-origin_main t2-main-plus-ls-s-test" "src-origin_main src-qvm-device-ls-s-filter" "src-v4.3.36 src-r43-vm-klass-dom0" "src-v4.3.36 src-r43-qvm-device-ls-s-filter"; do
  set -- $p; echo "-- $2 vs $1:"; diff u2.$1.full.failed.txt u2.$2.full.failed.txt && echo "   same failures as baseline"
done
echo "== baseline failures on main (run-tests):"; cat u2.src-origin_main.full.failed.txt
echo "== first lines of one baseline failure reason:"; grep -m3 -E "^(qubesadmin\.exc|AssertionError|FileNotFoundError|ModuleNotFoundError|ImportError)" u2.src-origin_main.full.log | sort | uniq -c
