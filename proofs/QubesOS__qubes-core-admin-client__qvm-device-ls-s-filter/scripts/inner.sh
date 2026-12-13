#!/bin/bash
# runs inside registry.fedoraproject.org/fedora:41 (lane IF1)
set -uo pipefail
cd /w
dnf -y -q install rpm-build dnf-plugins-core git python3-pip python3-coverage python3-xlib zstd openssl > /w/dnf.log 2>&1; echo "dnf base rc=$?"
for d in rpm-*; do dnf -y -q builddep $d/SPECS/qubes-core-admin-client.spec >> /w/dnf.log 2>&1; echo "builddep $d rc=$?"; done
for d in rpm-*; do
  rpmbuild --define "_topdir /w/$d" -ba /w/$d/SPECS/qubes-core-admin-client.spec > /w/$d/build.log 2>&1; echo "rpmbuild $d rc=$?"
  ls /w/$d/RPMS/noarch/ 2>/dev/null
done
python3 -m pip install -q 'pylint>=4.0.4' 'black>=26.1.0' 'mypy>=1.19.1' 'types-lxml' 'mock' > /w/pip.log 2>&1; echo "pip rc=$?"
python3 -m pylint --version | head -2; python3 -m black --version | head -1; python3 -m mypy --version
for s in src-*; do
  cd /w/$s
  PYTHONPATH=test-packages python3 -m unittest -v qubesadmin.tests.vm.properties qubesadmin.tests.tools.qvm_device qubesadmin.tests.tools.qvm_remove qubesadmin.tests.app > /w/$s.unit-targeted.log 2>&1; echo "$s targeted rc=$?"; tail -3 /w/$s.unit-targeted.log
  PYTHONPATH=test-packages python3 -m unittest discover -s qubesadmin/tests -p '*.py' -v > /w/$s.unit-full.log 2>&1; echo "$s full rc=$?"; tail -3 /w/$s.unit-full.log
  PYTHONPATH=test-packages python3 -m pylint --extension-pkg-whitelist=rpm,lxml qubesadmin > /w/$s.pylint.log 2>&1; echo "$s pylint rc=$?"; tail -2 /w/$s.pylint.log
  python3 -m black --check --diff qubesadmin/vm/__init__.py qubesadmin/tools/qvm_device.py > /w/$s.black.log 2>&1; echo "$s black rc=$?"
  python3 -m mypy qubesadmin/vm/__init__.py qubesadmin/tools/qvm_device.py > /w/$s.mypy.log 2>&1; echo "$s mypy rc=$?"; tail -1 /w/$s.mypy.log
done
