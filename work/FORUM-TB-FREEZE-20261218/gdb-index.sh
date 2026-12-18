#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218/dbgsym
podman run --rm -v /srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218/dbgsym:/d:Z docker.io/library/debian:trixie bash -c '
export DEBIAN_FRONTEND=noninteractive
apt-get update -q >/dev/null && apt-get install -y -q --no-install-recommends gdb binutils >/dev/null
cd /d/tor-browser/Browser/.debug
for f in libxul.so firefox.real libnspr4.so libmozgtk.so libmozsandbox.so; do
  s=$(date +%s); gdb-add-index $f > /d/idx-$f.log 2>&1; echo "$f rc=$? $(( $(date +%s) - s ))s"
done
readelf -S libxul.so | grep -E "gdb_index"
ls -la libxul.so
'
echo IDXDONE
