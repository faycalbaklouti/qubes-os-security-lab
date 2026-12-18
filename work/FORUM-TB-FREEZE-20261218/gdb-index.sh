#!/bin/bash
set -eu
cd /srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218
mkdir -p dbgsym && cd dbgsym
[ -f tor-browser/Browser/.debug/libxul.so ] || xz -dc ../dl/tor-browser-debug-symbols-linux-x86_64-16.0.4.tar.xz | tar -xf - tor-browser/Browser/.debug
podman run --rm -v /srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218/dbgsym:/d:Z docker.io/library/debian:trixie bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -q >/dev/null && apt-get install -y -q --no-install-recommends gdb binutils >/dev/null
gdb --version | head -1
cd /d/tor-browser/Browser/.debug
for f in libxul.so firefox.real libnspr4.so libmozgtk.so; do /usr/bin/time -v gdb-add-index $f 2>&1 | grep -E "Elapsed|Maximum resident" ; done
readelf -S libxul.so | grep -E "gdb_index"
'
echo IDXDONE
