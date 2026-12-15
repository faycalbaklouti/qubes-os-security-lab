#!/bin/sh
# Fetch today's stage3, its signature files, the Portage snapshot and Gentoo's current keys.
set -eu
cd /srv/lanes/REPLY-GENTOO-15/g
B=https://distfiles.gentoo.org/releases/amd64/autobuilds/20261213T170451Z
F=stage3-amd64-systemd-20261213T170451Z.tar.xz
for s in "" .asc .DIGESTS .sha256; do curl -sS -f -m 900 -O "$B/$F$s"; done
curl -sS -f -m 120 -o service-keys.gpg https://qa-reports.gentoo.org/output/service-keys.gpg
P=$(curl -sS -L https://distfiles.gentoo.org/snapshots/ | grep -o 'portage-[^"]*\.tar\.bz2">' | sed 's/">//g; $d' | tail -1)
echo "$P" > portage.name
for s in "" .gpgsig .md5sum; do curl -sS -f -m 900 -O "https://distfiles.gentoo.org/snapshots/$P$s"; done
ls -la
sha256sum * > SHA256SUMS.fetched
echo FETCH_DONE
