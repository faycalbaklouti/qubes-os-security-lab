#!/bin/bash
# Web roots that stand in for http://distfiles.gentoo.org in the arm runs.
# Every root starts from Gentoo's real files in <e2e dir>/real and changes only
# what its arm needs. The Portage listing is the web server's own directory
# index, in the format the script parses.
# usage: make-roots.sh <e2e dir>
set -eu
E=$1
R=$E/real
d=releases/amd64/autobuilds
s=$(sed -n 6p "$R/latest-stage3-amd64-systemd.txt" | cut -d' ' -f1)
sdir=$(dirname "$s")
sname=$(basename "$s")
p=portage-20261215.tar.bz2

stage3_real() {
    mkdir -p "$1/$d/$sdir"
    cp "$R/latest-stage3-amd64-systemd.txt" "$1/$d/"
    ln -f "$R/$sname" "$1/$d/$sdir/$sname"
    cp "$R/$sname.asc" "$R/$sname.DIGESTS" "$1/$d/$sdir/"
}
portage_real() {
    mkdir -p "$1/snapshots"
    ln -f "$R/$p" "$1/snapshots/$p"
    cp "$R/$p.gpgsig" "$R/$p.md5sum" "$1/snapshots/"
    : > "$1/snapshots/portage-latest.tar.bz2"
}
flip_byte() {
    python3 - "$1" "$2" <<'PY'
import sys
path, offset = sys.argv[1], int(sys.argv[2])
with open(path, "r+b") as f:
    f.seek(offset)
    old = f.read(1)[0]
    f.seek(offset)
    f.write(bytes([old ^ 0xFF]))
print("flipped byte %d of %s: %02x -> %02x" % (offset, path.rsplit("/", 1)[-1], old, old ^ 0xFF))
PY
}
forged_digests() {
    {
        cat "$R/latest-stage3-amd64-systemd.txt"
        echo '# SHA512 HASH'
        (cd "$(dirname "$2")" && sha512sum -- "$(basename "$2")")
    } > "$1"
}

cd "$E"
rm -rf www-* dummy dummy.tar.xz
mkdir -p dummy/etc
touch dummy/MODIFIED
tar cJf dummy.tar.xz -C dummy .

stage3_real www-real
portage_real www-real

for v in forged forged-noasc forged-digests-as-asc; do
    mkdir -p "www-$v/$d/$sdir"
    cp "$R/latest-stage3-amd64-systemd.txt" "www-$v/$d/"
    cp dummy.tar.xz "www-$v/$d/$sdir/$sname"
    forged_digests "www-$v/$d/$sdir/$sname.DIGESTS" "www-$v/$d/$sdir/$sname"
done
cp "$R/$sname.asc" "www-forged/$d/$sdir/$sname.asc"
cp "www-forged-digests-as-asc/$d/$sdir/$sname.DIGESTS" "www-forged-digests-as-asc/$d/$sdir/$sname.asc"

mkdir -p "www-dash-help/$d/$sdir"
sed "6s#.*#$sdir/--help 294115028#" "$R/latest-stage3-amd64-systemd.txt" > "www-dash-help/$d/latest-stage3-amd64-systemd.txt"
cp dummy.tar.xz "www-dash-help/$d/$sdir/--help"
cp "$R/$sname.asc" "www-dash-help/$d/$sdir/--help.asc"
forged_digests "www-dash-help/$d/$sdir/--help.DIGESTS" "www-dash-help/$d/$sdir/--help"

stage3_real www-tampered-stage3
rm "www-tampered-stage3/$d/$sdir/$sname"
cp "$R/$sname" "www-tampered-stage3/$d/$sdir/$sname"
flip_byte "www-tampered-stage3/$d/$sdir/$sname" 150000000

stage3_real www-tampered-portage
portage_real www-tampered-portage
rm "www-tampered-portage/snapshots/$p"
cp "$R/$p" "www-tampered-portage/snapshots/$p"
flip_byte "www-tampered-portage/snapshots/$p" 30000000

stage3_real www-wrong-gpgsig
portage_real www-wrong-gpgsig
cp "$R/$sname.asc" "www-wrong-gpgsig/snapshots/$p.gpgsig"

for root in www-*; do
    echo "== $root"
    (cd "$root" && find . -type f | sort | while read -r f; do printf '%s %s\n' "$(sha256sum "$f" | cut -c1-16)" "$f"; done)
done
