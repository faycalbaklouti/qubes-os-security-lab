#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: sessions and integration tests for the final tree (perf855-qpr3), after run44.sh.
# Sessions interleaved: stock, final PR, stock, final PR; then the PCI class and the block attach test on the final
# tree (PYTHONPATH), with the final PR package installed as shipped for nothing else.
# One instance at a time: the first attempt ran twice at once and was voided (void-run44b-doubled/).
set -u
D=/root/p855
R=$D/rpms
cd $D
exec 9>$D/run.lock
flock -n 9 || { echo "another benchmark run holds $D/run.lock"; exit 1; }
echo "== run44b start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
bash session44.sh stock-c
bash session44.sh final-a $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
bash session44.sh stock-d
bash session44.sh final-b $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
echo "RUN44B_BENCH_DONE $(date -u +%FT%TZ)"
bash pcilive44.sh stock
bash pcilive44.sh final $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
export QUBES_TEST_PCIDEV=00_08.0
PCI=qubes.tests.integ.devices_pci/TC_00_Devices_PCI
BLK=qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach
bash integ44.sh final $PCI $BLK
echo "RUN44B_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
