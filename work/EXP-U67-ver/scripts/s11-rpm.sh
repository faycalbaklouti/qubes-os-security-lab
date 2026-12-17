#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
exec > >(tee $V/logs/11-shipped-rpm-and-bundle.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
cat /srv/qubes-lab/runs/completion-20261212/EXP-U67/dom0-bundle/kver.txt /srv/qubes-lab/runs/completion-20261212/EXP-U67/dom0-bundle/rpms.txt
file /srv/qubes-lab/runs/completion-20261212/EXP-U67/dom0-bundle/vmlinuz
for repo in current current-testing security-testing; do
  u=https://yum.qubes-os.org/r4.3/$repo/dom0/fc41/rpm/
  curl -fsS --max-time 60 $u -o /tmp/exp-u67-ver-idx.html && echo "[$repo] $(grep -o -E 'xen-hypervisor-4[^"<>]*\.rpm' /tmp/exp-u67-ver-idx.html | sort -u | tr '\n' ' ')" || echo "[$repo] listing failed"
  grep -o -E 'xen-(libs|runtime|licenses)-4\.19\.6-9[^"<>]*\.rpm' /tmp/exp-u67-ver-idx.html | sort -u | tr '\n' ' '; echo
done
rm -f /tmp/exp-u67-ver-idx.html
mkdir -p $V/shipped && cd $V/shipped
for repo in current current-testing security-testing; do
  f=xen-hypervisor-4.19.6-9.fc41.x86_64.rpm
  [ -s $f ] && break
  curl -fsS --max-time 300 -o $f https://yum.qubes-os.org/r4.3/$repo/dom0/fc41/rpm/$f && echo "downloaded $f from $repo" || rm -f $f
done
ls -la $V/shipped
