#!/bin/bash
# Put one set of qubes-core-dom0 Python files in place and restart qubesd.
. /root/sriov-test/lib.sh
V=${1:?usage: 04-install.sh stock|pr|pr-fix9963|pr-check}
exec > >(tee "$LOGS/install-$V.log") 2>&1
ids
EP=$(ls -d "$SITE"/qubes-*.egg-info)/entry_points.txt
FILES="qubes/vm/dispvm.py qubes/ext/admin.py qubes/ext/gui.py"

if [ ! -d "$D/orig" ]; then
  echo "=== keep the packaged files, and compare them with the PR's base commit"
  for f in $FILES; do
    mkdir -p "$D/orig/$(dirname "$f")"
    cp -p "$SITE/$f" "$D/orig/$f"
    have=$(sha256sum < "$SITE/$f" | cut -d' ' -f1)
    want=$(grep " $f\$" "$D/payload/base.sha256" | cut -d' ' -f1)
    echo "$f: packaged $have, PR base $want, $([ "$have" = "$want" ] && echo same || echo DIFFERENT)"
  done
  cp -p "$EP" "$D/orig/entry_points.txt"
  echo
fi

echo "=== back to the packaged files"
for f in $FILES; do cp -p "$D/orig/$f" "$SITE/$f"; done
cp -p "$D/orig/entry_points.txt" "$EP"
rm -f "$SITE/qubes/ext/sriov.py"

if [ "$V" != stock ]; then
  echo "=== install: $V"
  (cd "$D/payload/$V" && find . -type f | sort) | while read -r f; do
    f=${f#./}
    cp "$D/payload/$V/$f" "$SITE/$f"
    echo "installed $f"
  done
  sed -i '/^qubes.ext.services = /a qubes.ext.sriov = qubes.ext.sriov:SRIOVPoolExtension' "$EP"
fi
echo "$V" > "$D/variant"

run systemctl restart qubesd
for _ in $(seq 1 60); do qvm-ls --raw-list > /dev/null 2>&1 && break; sleep 2; done
run systemctl is-active qubesd
echo "=== files now in use"
(cd "$SITE" && sha256sum $FILES qubes/ext/sriov.py 2>&1)
grep -n 'sriov' "$EP" || echo "(no sriov entry point)"
run rpm -V qubes-core-dom0
echo "=== install $V done $(date -u +%FT%TZ)"
