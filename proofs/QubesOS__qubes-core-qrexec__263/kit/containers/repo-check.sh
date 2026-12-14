#!/bin/bash
set -u
echo "date $(date -u +%FT%TZ)"
for repo in current security-testing current-testing; do
    base=https://yum.qubes-os.org/r4.3/$repo/host/fc41
    xml=$(curl -s -m 40 "$base/repodata/repomd.xml")
    primary=$(printf '%s' "$xml" | grep -o 'repodata/[^"]*primary.xml[^"]*' | head -1)
    if [ -z "$primary" ]; then echo "$repo: no repomd.xml ($base)"; continue; fi
    case "$primary" in
        *.zst) cat_cmd="zstd -dc" ;;
        *.gz) cat_cmd="gzip -dc" ;;
        *.xz) cat_cmd="xz -dc" ;;
        *) cat_cmd="cat" ;;
    esac
    found=$(curl -s -m 60 "$base/$primary" | $cat_cmd 2>/dev/null | grep -o 'rpm/qubes-core-qrexec-dom0-[0-9][^"]*\.rpm' | sort -V | tr '\n' ' ')
    echo "$repo ($base): ${found:-no qubes-core-qrexec-dom0 package}"
done
echo "REPO_CHECK_DONE"
