#!/bin/bash
# A: fetch mailed xenstored RFCs from lore, check they apply/stack/build on plain staging
D=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc
M=$D/A-xenstored/mailed
mkdir -p $M
i=4
for id in 179702199546.2145845.9867698282935870140 179702201014.2145917.10148309666026579964 179702202398.2145993.3535202037793104587 179702203767.2146074.10639093054612052308 179702205200.2146249.12105238401246341791; do
  curl -sfL -A "Mozilla/5.0" -o $M/0$i.mbox "https://lore.kernel.org/all/$id@proton.me/raw"
  echo "0$i: $(grep -m1 '^Subject:' $M/0$i.mbox)"
  i=$((i+1))
done
cd $D/xen
git add -A; git commit -qm wip-a1 || true
git checkout -q -B h/a-mailed xenbits/staging
for f in $M/0*.mbox; do
  git apply --check $f 2>/dev/null && echo "$(basename $f) alone on staging: CLEAN" || echo "$(basename $f) alone: FAIL"
done
for f in $M/0*.mbox; do
  git am -q $f >/dev/null 2>&1 && echo "stack $(basename $f): ok" || { echo "stack $(basename $f): FAIL"; git am --abort; }
done
git log --oneline -6
cd $D/xs-harness
bash build.sh $D/xen $D/xs-harness/xs_mailed 2>&1 | grep -v '^ ' | tail -3
./xs_mailed 1 2>&1 | grep -c heap-use-after-free
