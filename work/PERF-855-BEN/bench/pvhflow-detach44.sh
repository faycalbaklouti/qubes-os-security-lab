#!/bin/bash
set -u
D=/root/p855
R=$D/rpms
cd $D
echo "== pvhflow detach timing start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
bash pvhflow44.sh stock-t
bash pvhflow44.sh ben-t $R/qubes-core-dom0-4.4.1-1.p855ben.fc41.noarch.rpm
bash pvhflow44.sh final-t $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
echo "PVHFLOW_T_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
