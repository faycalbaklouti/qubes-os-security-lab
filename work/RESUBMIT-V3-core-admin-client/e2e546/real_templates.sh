#!/bin/bash
# Lists the file types in the newest package of every template in the
# Qubes OS R4.3 templates-itl and templates-community repositories. Only the
# first 8 MiB of each package is downloaded: rpm reads the file list from the
# package header, which comes first.
set -u
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
echo "### $(date -u +%FT%TZ); $(rpm --version)"
for repo in templates-itl templates-community; do
    base=https://yum.qubes-os.org/r4.3/$repo/rpm/
    curl -s -m 60 "$base" | grep -o -E 'qubes-template-[A-Za-z0-9._+-]+\.noarch\.rpm' | sort -u > "$W/list"
    sed -E 's/-[0-9][^-]*-[^-]+\.noarch\.rpm$//' "$W/list" | sort -u | while read -r name; do
        pkg=$(grep -E "^$name-[0-9][^-]*-[^-]+\.noarch\.rpm$" "$W/list" | sort -V | tail -1)
        curl -s -m 120 -r 0-8388607 -o "$W/pkg.rpm" "$base$pkg"
        types=$(rpm -qlvp "$W/pkg.rpm" 2>/dev/null | cut -c1 | sort | uniq -c | tr -s ' ' | tr '\n' ' ')
        other=$(rpm -qlvp "$W/pkg.rpm" 2>/dev/null | grep -v -E '^[-d]' | head -3 | tr '\n' ';')
        dirmodes=$(rpm -qlvp "$W/pkg.rpm" 2>/dev/null | grep '^d' | cut -c1-10 | sort -u | tr '\n' ' ')
        echo "$repo $pkg: entry types:${types:- none read}${other:+ OTHER: $other}; directory modes: $dirmodes"
    done
done
