#!/bin/bash
# EXP-U25: download official ISOs + signatures (aws4)
set -u
cd /srv/qubes-lab/runs/EXP-U25/iso
echo "start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for v in 4.3.2 4.2.4; do
  for s in .DIGESTS .asc; do curl -sS --retry 3 -o Qubes-R$v-x86_64.iso$s https://ftp.qubes-os.org/iso/Qubes-R$v-x86_64.iso$s; done
done
curl -sS --retry 3 -o Qubes-R4.3.2-x86_64.iso https://mirrors.edge.kernel.org/qubes/iso/Qubes-R4.3.2-x86_64.iso &
curl -sS --retry 3 -o Qubes-R4.2.4-x86_64.iso https://mirrors.edge.kernel.org/qubes/iso/Qubes-R4.2.4-x86_64.iso &
wait
ls -la
echo "done $(date -u +%FT%TZ)"
