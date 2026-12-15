#!/bin/bash
cd "$(dirname "$0")" || exit 1
{
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
for img in 41 44; do
    echo "===== check-dbpath.sh (fedora:$img)"
    timeout 300 podman run --rm -v "$PWD":/w:Z registry.fedoraproject.org/fedora:$img bash /w/check-dbpath.sh 2>&1
    echo
done
} > judge-checks-dbpath.log 2>&1
cat judge-checks-dbpath.log
