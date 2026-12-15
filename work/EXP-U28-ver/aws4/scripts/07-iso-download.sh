#!/bin/bash
# EXP-U28-ver finding 06: fetch the real 4.3.2 ISO and its detached signature (independent download)
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver/sig; mkdir -p $W; cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
df -h /srv | tail -1
for u in https://mirrors.edge.kernel.org/qubes/iso https://ftp.qubes-os.org/iso; do
  curl -fsSL -C - -o Qubes-R4.3.2-x86_64.iso.asc $u/Qubes-R4.3.2-x86_64.iso.asc && curl -fsSL -C - -o Qubes-R4.3.2-x86_64.iso $u/Qubes-R4.3.2-x86_64.iso && { echo "downloaded from $u"; break; }
  echo "download from $u failed rc=$?"
done
ls -la; gpg --version | head -2
echo "sha256 of ISO: $(sha256sum Qubes-R4.3.2-x86_64.iso | cut -d' ' -f1)"
echo "sha256 of asc: $(sha256sum Qubes-R4.3.2-x86_64.iso.asc | cut -d' ' -f1)"
echo "[[ISO-END $(date -u +%FT%TZ)]]"
