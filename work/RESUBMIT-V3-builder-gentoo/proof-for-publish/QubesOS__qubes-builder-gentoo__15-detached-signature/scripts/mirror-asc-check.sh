#!/bin/bash
# Does each mirror serve the current stage3, its .asc and its .DIGESTS?
# Prints the HTTP status of each file. usage: mirror-asc-check.sh
B=https://distfiles.gentoo.org/releases/amd64/autobuilds
s=$(curl -s "$B/latest-stage3-amd64-systemd.txt" | sed -n 6p | cut -d' ' -f1)
echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "### current stage3: $s"
for m in https://distfiles.gentoo.org https://gentoo.osuosl.org https://mirror.leaseweb.com/gentoo https://ftp.fau.de/gentoo; do
    for suffix in "" .asc .DIGESTS; do
        code=$(curl -s -o /dev/null -I -w '%{http_code}' "$m/releases/amd64/autobuilds/$s$suffix")
        echo "$code $m/releases/amd64/autobuilds/$s$suffix"
    done
done
