#!/bin/bash
# Rebuild the one commit that adds QEMU patch 0022 to qubes-vmm-xen-stubdom-linux on
# release4.3 and main: the patch file and its line in qemu/patches/series.
. <workdir>/env.sh
set -e
P=0022-hw-xen-only-consider-0000-00-02.0-an-IGD.patch
for pair in "stubdom-r43:45b6b8687b080947b2643910c5897ad3d95ddc50" "qubes-vmm-xen-stubdom-linux:33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8"; do
  d=${pair%%:*}; base=${pair##*:}
  cd $W/work/$d
  git reset -q --hard $base
  cp $W/work/out-qemu/$P qemu/patches/$P
  sed -i "/^0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch$/a $P" qemu/patches/series
  git add qemu/patches/$P qemu/patches/series
  git commit -q -F $W/work/repo-msg-0022.txt
  echo "######## $d ($(git branch --show-current))"
  git log -2 --format='%H %an <%ae> / %cn | %s'
  git rev-parse 'HEAD^{tree}'
  git show --stat --format= HEAD
  git diff HEAD~1 -- qemu/patches/series
  git status --short | head -3
done
