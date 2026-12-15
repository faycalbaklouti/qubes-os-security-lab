#!/bin/bash
# Lane IF1 unit pass 2 (inside registry.fedoraproject.org/fedora:41): run-tests semantics (editable install, USER, xvfb)
set -uo pipefail
cd /w
dnf -y -q install --skip-unavailable git python3-pip python3-coverage python3-xlib python3-rpm python3-lxml python3-pyyaml python3-tqdm python3-pyxdg python3-docutils python3-xcffib zstd openssl xorg-x11-server-Xvfb xorg-x11-xauth libnotify sequoia-sqv scrypt > /w/dnf2.log 2>&1; echo "dnf rc=$?"
python3 -m pip install -q mock > /w/pip2.log 2>&1; echo "pip rc=$?"
export USER=gitlab-runner
for s in src-origin_main t1-main-plus-klass-test src-vm-klass-dom0 t2-main-plus-ls-s-test src-qvm-device-ls-s-filter src-v4.3.36 src-r43-vm-klass-dom0 src-r43-qvm-device-ls-s-filter; do
  cd /w/$s
  python3 -m pip install -q -e . --no-deps > /w/u2.$s.pip.log 2>&1; echo "$s pip-e rc=$?"
  xvfb-run -a python3 -m unittest -v qubesadmin.tests.vm.properties qubesadmin.tests.tools.qvm_device qubesadmin.tests.tools.qvm_remove qubesadmin.tests.app > /w/u2.$s.targeted.log 2>&1; echo "$s targeted rc=$?"; tail -1 /w/u2.$s.targeted.log
  grep -E "^(test_021_klass_dom0|test_007_list_assignments_of_other_vms|test_020_klass|test_001_list_assigned_required|test_005_list_assignments_pci_with_sbdf) " /w/u2.$s.targeted.log
  xvfb-run -a ./run-tests > /w/u2.$s.full.log 2>&1; echo "$s run-tests rc=$?"; grep -E "^Ran |^OK|^FAILED" /w/u2.$s.full.log
  grep -E "^(ERROR|FAIL): " /w/u2.$s.full.log | sed -E "s/ \(.*//" | sort > /w/u2.$s.full.failed.txt
done
