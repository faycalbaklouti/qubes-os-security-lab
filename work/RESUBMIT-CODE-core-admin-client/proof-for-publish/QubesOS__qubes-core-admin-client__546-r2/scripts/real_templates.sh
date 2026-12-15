#!/bin/bash
# For the newest package of each current template in the r4.3 template
# repositories, fetch only the start of the RPM (lead, signature and header) and
# list its files with rpm -qlvp: every entry must be a regular file or a
# directory whose owner can read and search it.
set -u
W=/srv/lanes/RESUBMIT-CODE-core-admin-client/work/e2e/real
mkdir -p "$W" && cd "$W" || exit 1
echo "### $(date -u +%FT%TZ); $(rpm --version)"
for repo in templates-itl templates-community; do
    base=https://yum.qubes-os.org/r4.3/$repo/rpm/
    curl -s -m 60 "$base" | grep -o -E 'qubes-template-[A-Za-z0-9._-]+\.noarch\.rpm' | sort -u > "$repo.list"
    for t in $(sed -E 's/-4\.[0-9]+\.[0-9]+-[0-9]+\.noarch\.rpm$//' "$repo.list" | sort -u); do
        f=$(grep -E "^$t-4\.[0-9]+\.[0-9]+-[0-9]+\.noarch\.rpm$" "$repo.list" | sort -V | tail -1)
        [ -n "$f" ] || continue
        curl -s -f -m 120 -r 0-2097151 -o "$f.head" "$base$f" || { echo "## $repo/$f: download failed"; continue; }
        out=$(rpm -qlvp "$f.head" 2>/dev/null)
        if [ -z "$out" ]; then echo "## $repo/$f: header not readable from the first 2 MiB"; continue; fi
        n=$(echo "$out" | wc -l)
        other=$(echo "$out" | grep -v -E '^[-d]' | wc -l)
        badd=$(echo "$out" | grep -E '^d' | grep -v -E '^dr.x' | wc -l)
        modes=$(echo "$out" | awk '{print $1}' | sort | uniq -c | tr -s ' ' | tr '\n' ',')
        echo "## $repo/$f: $n entries, not file or directory: $other, directory the owner can't list: $badd, modes:$modes"
        rm -f "$f.head"
    done
done
