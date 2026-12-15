#!/bin/bash
set -eu
D=$HOME/jq-if10-6829-rework
cd $D
echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) start $(date -u +%FT%TZ)"
[ -d qubes-core-admin ] || git clone -q https://github.com/QubesOS/qubes-core-admin.git
git -C qubes-core-admin remote rename origin upstream 2>/dev/null || true
git -C qubes-core-admin fetch -q upstream main
git -C qubes-core-admin fetch -q $D/qubes-core-admin-6829-v2.bundle fix/hvm-stubdom-netvm-change:refs/heads/fix/hvm-stubdom-netvm-change
[ -d qubes-core-qrexec ] || git clone -q --depth 1 https://github.com/QubesOS/qubes-core-qrexec.git
echo "qrexec at $(git -C qubes-core-qrexec rev-parse --short HEAD)"
podman build -q -t localhost/jq-if10rw-f41 -f Containerfile.f41 . >/dev/null
podman run --rm -v $D:/w:Z localhost/jq-if10rw-f41 bash /w/judge-unit.sh > $D/judge-unit.log 2>&1 || true
{ echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; cat $D/judge-unit.log; } > $D/judge-unit.full.log
echo JUDGE-UNIT-DONE
