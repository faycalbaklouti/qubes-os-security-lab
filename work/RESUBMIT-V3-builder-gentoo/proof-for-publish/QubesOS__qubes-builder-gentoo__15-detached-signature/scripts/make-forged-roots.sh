#!/bin/bash
# Web roots for runs A1-A2 and B1-B5. Each serves Gentoo's real, signed
# latest-stage3-amd64-systemd.txt, a dummy stage3 holding the file MODIFIED under
# the real stage3 name, and as .DIGESTS that signed list with "# SHA512 HASH" and
# the dummy's hash appended. The roots differ in what they serve as <stage3>.asc:
# nothing, the forged .DIGESTS, or Gentoo's real signature of the real stage3.
# usage: make-forged-roots.sh <e2e dir>
set -eu
E=$1
cd "$E"
B=https://distfiles.gentoo.org/releases/amd64/autobuilds
curl -s -o latest.txt "$B/latest-stage3-amd64-systemd.txt"
s=$(sed -n 6p latest.txt | cut -d' ' -f1)
curl -s -o real.asc "$B/$s.asc"
d=releases/amd64/autobuilds
sdir=$(dirname "$s")
sname=$(basename "$s")
mkdir -p dummy/etc
touch dummy/MODIFIED
tar cJf dummy.tar.xz -C dummy .
for v in forged-noasc forged-clearsigned-asc forged-real-asc; do
    mkdir -p "www-$v/$d/$sdir"
    cp latest.txt "www-$v/$d/latest-stage3-amd64-systemd.txt"
    cp dummy.tar.xz "www-$v/$d/$sdir/$sname"
    {
        cat latest.txt
        echo '# SHA512 HASH'
        (cd "www-$v/$d/$sdir" && sha512sum "$sname")
    } > "www-$v/$d/$sdir/$sname.DIGESTS"
done
cp "www-forged-clearsigned-asc/$d/$sdir/$sname.DIGESTS" "www-forged-clearsigned-asc/$d/$sdir/$sname.asc"
cp real.asc "www-forged-real-asc/$d/$sdir/$sname.asc"
