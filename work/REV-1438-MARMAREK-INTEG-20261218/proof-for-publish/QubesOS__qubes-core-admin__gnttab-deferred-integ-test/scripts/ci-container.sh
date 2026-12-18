#!/bin/bash
# CI's checks:tests job (.gitlab-ci.yml) on base and head, one after the
# other, in a Fedora 41 container: the job's packages, libqubes-pure from
# qubes-linux-utils, then ./run-tests. run-tests' LVM setup needs sudo,
# which the container doesn't have, so the LVM pool tests skip as in any
# run without it.
set -u
dnf -q -y install python3-pip python3-lxml python3-docutils python3-pyyaml python3-jinja2 python3-coverage python3-inotify python3-pytest python3-setuptools python3-pyasyncore sequoia-sqv vim-common lvm2 git gcc make btrfs-progs cryptsetup > /dev/null 2>&1
rpm -q python3 python3-pytest python3-lxml | tr '\n' ' ' > /work/env.txt
make -C /work/qubes-linux-utils/qrexec-lib NO_REBUILD_TABLE=1 > /work/libqubes-pure.log 2>&1 && install /work/qubes-linux-utils/qrexec-lib/libqubes-pure.so.0 /usr/lib64 && echo libqubes-pure ok >> /work/env.txt
for s in base head; do
    cd /work/$s || exit 1
    QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:../qubes-core-qrexec ./run-tests -q -p no:cacheprovider > /work/pytest-$s.txt 2>&1
    echo "rc=$?" >> /work/pytest-$s.txt
done
echo CI_TESTS_DONE
