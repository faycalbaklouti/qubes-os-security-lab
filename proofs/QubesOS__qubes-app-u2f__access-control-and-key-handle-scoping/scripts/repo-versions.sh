#!/bin/sh
base=https://yum.qubes-os.org/r4.3
list=$(mktemp)
trap 'rm -f "$list"' EXIT

newest() {
    found=$(grep -o "$1-[0-9][^\"<]*\.\(noarch\|x86_64\)\.rpm" "$list" | sort -uV | tail -n 1)
    printf '  %-28s %s\n' "$1" "${found:-none}"
}

date -u +%Y-%m-%dT%H:%M:%SZ
for repo in current current-testing security-testing; do
    echo "$base/$repo/vm/fc44/rpm/"
    curl -sf -m 120 -o "$list" "$base/$repo/vm/fc44/rpm/" || { echo "  fetch failed"; continue; }
    newest qubes-ctap
    echo "$base/$repo/host/fc41/rpm/"
    curl -sf -m 120 -o "$list" "$base/$repo/host/fc41/rpm/" || { echo "  fetch failed"; continue; }
    for package in qubes-ctap-dom0 qubes-desktop-linux-manager qubes-core-qrexec-dom0 qubes-core-dom0; do
        newest "$package"
    done
done
