#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26/src
Q=$W/qubes-vmm-xen-r43
cd $W
if [ ! -d xen-qubes-4.19.6-7 ]; then
  cp -a xen-4.19.6 xen-qubes-4.19.6-7
  cd xen-qubes-4.19.6-7
  git -c user.email=lane@local -c user.name=lane checkout -q -b qubes-4.19.6-7
  n=0; fail=0
  for p in $(grep -E '^Patch[0-9]+:' $Q/xen.spec.in | awk '{print $2}'); do
    if git -c user.email=lane@local -c user.name=lane am -q --keep-cr "$Q/$p" >/dev/null 2>&1; then n=$((n+1));
    else git am --abort >/dev/null 2>&1; if patch -p1 -s --no-backup-if-mismatch < "$Q/$p" >/dev/null 2>&1; then git add -A >/dev/null; git -c user.email=lane@local -c user.name=lane commit -q -m "$p" >/dev/null; n=$((n+1)); else echo "FAILED $p"; fail=$((fail+1)); fi; fi
  done
  echo "applied=$n failed=$fail"
  cd ..
fi
git -C xen-qubes-4.19.6-7 log --oneline | wc -l
git -C xen-qubes-4.19.6-7 log -1 --format='%H %s'
echo "== %prep"; grep -n -A12 '^%prep' $Q/xen.spec.in | head -20
echo "== config"; grep -n -E 'XENOPROF|PV32|SHADOW|PV_LINEAR|XSM|PV_SHIM|COMPAT|^CONFIG_PV|^# CONFIG_PV|CONFIG_HVM|DEBUG|MCE|NR_CPUS|BIGMEM|GDBSX|HYPFS|VM_EVENT|TRACEBUFFER|PV_FRED|IOREQ|CET|SUPPORTS|UNSUPPORTED|EXPERT' $Q/config | head -60
echo "== main config diff"; diff <(grep -E '^(CONFIG|# CONFIG)' $Q/config | sort) <(grep -E '^(CONFIG|# CONFIG)' $W/qubes-vmm-xen-main/config | sort) | head -40
