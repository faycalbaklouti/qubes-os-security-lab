#!/bin/bash
# REV-1047-BEN, R4.4 lab: listing sessions interleaved, revision and PR head package, twice each (run as root in dom0).
set -u
D=/root/r47
R=$D/rpms
cd $D
exec 9>$D/run.lock
flock -n 9 || { echo "another run holds $D/run.lock"; exit 1; }
echo "== runrev start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
bash session44.sh rev-a $R/qubes-core-dom0-4.4.1-1.r1047rev.fc41.noarch.rpm
bash session44.sh prhead-a $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
bash session44.sh rev-b $R/qubes-core-dom0-4.4.1-1.r1047rev.fc41.noarch.rpm
bash session44.sh prhead-b $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
echo "RUNREV_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
