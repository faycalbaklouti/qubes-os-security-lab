#!/bin/bash
# Web roots for the dash-name runs: the stage3 list (not verified by the build)
# names the stage3 "-h" or "--help". The served tarball is the dummy, its .asc is
# Gentoo's real signature of the real stage3, and its .DIGESTS is the signed list
# with the dummy's hash appended.
# usage: make-dash-roots.sh <e2e dir> <real latest-stage3 list> <real stage3 .asc>
set -eu
E=$1
list=$2
asc=$3
d=releases/amd64/autobuilds
for name in -h --help; do
    root="$E/www-dash$name"
    rm -rf "$root"
    mkdir -p "$root/$d/20261213T170451Z"
    sed "6s#.*#20261213T170451Z/$name 294115028#" "$list" > "$root/$d/latest-stage3-amd64-systemd.txt"
    cp "$E/dummy.tar.xz" "$root/$d/20261213T170451Z/$name"
    cp "$asc" "$root/$d/20261213T170451Z/$name.asc"
    {
        cat "$list"
        echo '# SHA512 HASH'
        (cd "$root/$d/20261213T170451Z" && sha512sum -- "$name")
    } > "$root/$d/20261213T170451Z/$name.DIGESTS"
    echo "== $root"
    sed -n 6p "$root/$d/latest-stage3-amd64-systemd.txt"
    (cd "$root" && find . -type f | sort)
done
