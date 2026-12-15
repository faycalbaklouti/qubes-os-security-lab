#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc
S=/srv/qubes-lab/runs/master-completion-20261211/sub-v11-adversarial-x1-c-xenstored/patches
T=/srv/qubes-lab/tracker/patches/verified/ecosystem-xenstored-20261211
find /srv/qubes-lab/runs -maxdepth 4 -type d -name "kit-06*" 2>/dev/null | head -3
for n in 2 3 4 5 6; do
  a=$(ls $S/000$n-*.patch); b=$(ls $T/0$((n+2))-*.patch)
  if diff <(sed -n '/^diff --git/,$p' $a | grep '^[-+]') <(sed -n '/^diff --git/,$p' $b | grep '^[-+]') >/dev/null; then r=same-diff; else r=DIFFERENT; fi
  echo "sent $(basename $a) vs tracker $(basename $b): $r; subj: $(grep -m1 '^Subject' $a)"
done
cd $D/xen
git checkout -q -B h/a-mailed xenbits/staging
for n in 2 3 4 5 6; do
  a=$(ls $S/000$n-*.patch)
  git apply --check $a 2>/dev/null && echo "000$n alone on staging: CLEAN" || echo "000$n alone: FAIL"
done
for n in 2 3 4 5 6; do
  a=$(ls $S/000$n-*.patch)
  git am -q $a >/dev/null 2>&1 && echo "stack 000$n: ok" || { echo "stack 000$n: FAIL"; git am --abort; }
done
git log --oneline -6