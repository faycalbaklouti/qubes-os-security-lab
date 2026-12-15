#!/bin/bash
cd "$(dirname "$0")" || exit 1
{
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "qubes-dom0-update under test: sha256 $(sha256sum qubes-dom0-update | cut -d' ' -f1) (git show bd41250:dom0-updates/qubes-dom0-update)"
echo "===== check-releasever.sh (fedora:41, no network)"
timeout 300 podman run --rm --network=none -v "$PWD":/w:Z registry.fedoraproject.org/fedora:41 bash /w/check-releasever.sh 2>&1
} > judge-checks-releasever.log 2>&1
rm -f judge-checks.log
cat judge-checks-releasever.log
