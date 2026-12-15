#!/bin/bash
set -u
D=/var/tmp/if7fix; cd $D/qubes-core-admin
exec 9>$D/tc10.lock; flock 9
export PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1
../venv/bin/black -l80 --check qubes/tests/storage_zfs.py 2>&1 | tail -1
t() { if sudo zpool list testpool >/dev/null 2>&1; then echo ABORT; exit 3; fi; timeout 900 python3 -m pytest -q -p no:cacheprovider qubes/tests/storage_zfs.py -k TC_10_ZFSPool 2>&1 | grep -E "^FAILED|^E +AssertionError|passed|failed"; }
echo "### full fix + test_032"; t
echo "### M3 (no clone cache ack)"; python3 ../mutate.py M3-no-clone-cache-ack; t; git checkout -q -- qubes/storage/zfs.py
echo "### main zfs.py"; git checkout -q origin/main -- qubes/storage/zfs.py; t; git checkout -q HEAD -- qubes/storage/zfs.py
git status --short
