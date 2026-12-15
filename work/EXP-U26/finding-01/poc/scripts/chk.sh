#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
cd $W/src/xen-qubes-4.19.6-7
for h in $(cut -f1 $W/logs/07-staging-scope-fixes.tsv); do
  subj=$(git -C $W/src/xen-staging show -s --format=%s $h)
  git -C $W/src/xen-staging show $h --format= -- xen/ > /tmp/expu26-$h.patch
  if [ ! -s /tmp/expu26-$h.patch ]; then st="no-xen-hunks"; 
  elif patch -p1 --dry-run -s -f < /tmp/expu26-$h.patch >/dev/null 2>&1; then st="MISSING(applies-forward)";
  elif patch -p1 -R --dry-run -s -f < /tmp/expu26-$h.patch >/dev/null 2>&1; then st="present(reverse-applies)";
  else st="diverged"; fi
  printf '%s\t%s\t%s\n' "${h:0:12}" "$st" "$subj"
  rm -f /tmp/expu26-$h.patch
done
