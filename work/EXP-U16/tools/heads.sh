#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U16/src
date -u; hostname; cat /proc/sys/kernel/random/boot_id; uptime
for r in qubes-vmm-xen qubes-vmm-xen-stubdom-linux qubes-linux-kernel qubes-gui-agent-xen-hvm-stubdom; do
  echo "== $r (remote heads)"
  git ls-remote --heads https://github.com/QubesOS/$r | grep -E "refs/heads/(main|master|release4\.3|stable-6\.[0-9]+)$"
done
echo "== local clones"
for d in qubes-*-main qubes-*-release4.3 qubes-linux-kernel-stable-6.18 gui-agent-stubdom; do
  [ -d $d/.git ] && echo "$d $(git -C $d rev-parse HEAD) $(git -C $d log -1 --format=%cI)"
done
cat qubes-vmm-xen-main/version qubes-vmm-xen-main/rel qubes-vmm-xen-release4.3/version qubes-vmm-xen-release4.3/rel 2>/dev/null | tr "\n" " "; echo
cat qubes-linux-kernel-main/version qubes-linux-kernel-stable-6.18/version qubes-vmm-xen-stubdom-linux-main/version qubes-vmm-xen-stubdom-linux-release4.3/version 2>/dev/null | tr "\n" " "; echo
