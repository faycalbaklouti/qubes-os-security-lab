#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: the whole measurement, run in dom0 as root after the 50 USB devices are plugged.
# 1. benchmark sessions, interleaved: stock (Qubes build of main), this PR, our build of main, stock, this PR
# 2. integration tests with each arm's source tree on PYTHONPATH (the PR's test files in every tree):
#    PCI class on main and on the PR, the new PCI test on Ben's commits alone, block attach test on main and PR
set -u
D=/root/p855
R=$D/rpms
cd $D
mkdir -p results logs
echo "== run44 start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
bash session44.sh stock-a
bash session44.sh pr-a $R/qubes-core-dom0-4.4.1-1.p855pr2.fc41.noarch.rpm
bash session44.sh mainbuilt $R/qubes-core-dom0-4.4.1-1.p855main.fc41.noarch.rpm
bash session44.sh stock-b
bash session44.sh pr-b $R/qubes-core-dom0-4.4.1-1.p855pr2.fc41.noarch.rpm
echo "RUN44_BENCH_DONE $(date -u +%FT%TZ)"
export QUBES_TEST_PCIDEV=00_08.0
PCI=qubes.tests.integ.devices_pci/TC_00_Devices_PCI
NEW=$PCI/test_012_attachments_after_restarts
BLK=qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach
bash integ44.sh main $PCI $BLK
bash integ44.sh ben $NEW
bash integ44.sh pr $PCI $BLK
echo "RUN44_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
