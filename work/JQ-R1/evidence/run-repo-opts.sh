#!/bin/bash
cd "$(dirname "$0")" || exit 1
{
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "===== check-repo-opts.sh (fedora:41, no network)"
timeout 300 podman run --rm --network=none -v "$PWD":/w:Z registry.fedoraproject.org/fedora:41 bash /w/check-repo-opts.sh 2>&1
} > judge-checks-repo-opts.log 2>&1
cat judge-checks-repo-opts.log
