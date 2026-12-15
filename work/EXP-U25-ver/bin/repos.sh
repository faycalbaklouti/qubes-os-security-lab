#!/bin/bash
cd /srv/qubes-lab/repos || exit 1
ls -d *dist-upgrade* *core-admin-linux* *linux-utils* qubes-core-admin *lvm2* *anaconda* *secpack* *installer* 2>/dev/null
for r in qubes-dist-upgrade qubes-core-admin-linux qubes-linux-utils qubes-core-admin qubes-lvm2 qubes-anaconda; do
  if [ -d $r/.git ]; then
    echo "== $r local HEAD: $(git -C $r rev-parse HEAD) $(git -C $r log -1 --format=%cI) branch=$(git -C $r rev-parse --abbrev-ref HEAD)"
  else
    echo "== $r: no local checkout"
  fi
  echo "   upstream HEAD: $(git ls-remote https://github.com/QubesOS/$r HEAD 2>/dev/null | cut -f1)"
done
