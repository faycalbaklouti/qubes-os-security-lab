#!/bin/bash
# Test packages for the qubes-linux-utils#156 revision, built the way they ship (RPM spec, debian/, Arch build).
set -uo pipefail
L=/srv/lanes/RESUBMIT-CODE-linux-utils-w2
B=$L/build
W=$L/work
cd "$B/method" || exit 1
podman build -q -t localhost/luw2-f41 -f Containerfile.f41 . > "$B/img-f41.log" 2>&1 || { echo "IMG f41 FAIL"; tail -5 "$B/img-f41.log"; }

stage() {
    local name=$1 wt=$2 st=$B/stage/$1
    rm -rf "$st"; mkdir -p "$B/stage"
    git clone -q --no-local --no-checkout "$wt" "$st" && git -C "$st" checkout -q --detach "$(git -C "$wt" rev-parse HEAD)"
    echo "$st"
}

rpm_build() {
    local name=$1 wt=$2 img=$3 dist=$4 out=$B/out/$1 st
    rm -rf "$out"; mkdir -p "$out"
    st=$(stage "$name" "$wt")
    if podman run --rm --cpus 4 --memory 6g -v "$st:/src:ro" -v "$out:/out" -v "$B/method/qb:/qb:ro" \
        -v "$B/method/in-container.sh:/ic.sh:ro" "$img" bash /ic.sh "$dist" rpm_spec/qubes-utils.spec > "$out/build.out" 2>&1; then
        echo "BUILD $name OK $(cat "$out/source-head.txt")"
    else
        echo "BUILD $name FAIL"; tail -20 "$out/build.out"
    fi
    rm -rf "$st"
}

deb_build() {
    local name=$1 wt=$2 out=$B/out/$1 st
    rm -rf "$out"; mkdir -p "$out"
    st=$(stage "$name" "$wt")
    if podman run --rm --cpus 4 --memory 6g -e DEBEMAIL=test@example.invalid -e DEBFULLNAME=test -v "$st:/src:ro" -v "$out:/out" \
        docker.io/library/debian:trixie bash -c 'set -e
        apt-get update -q >/dev/null; apt-get install -y -q --no-install-recommends devscripts equivs build-essential git ca-certificates >/dev/null
        cp -a /src /b/; cd /b; mk-build-deps -i -r -t "apt-get -y -q --no-install-recommends" debian/control >/dev/null 2>&1
        dch --local +luw2 "test build of $(git log -1 --format=%h)" >/dev/null 2>&1
        dpkg-buildpackage -us -uc -b > /out/dpkg-buildpackage.log 2>&1
        cp ../*.deb /out/; cd /out; sha256sum *.deb > debs.sha256
        for d in libqubes-rpc-filecopy2_*.deb libqubes-pure0_*.deb; do echo "== $d"; dpkg-deb -f "$d" Package Version Depends; done
        git -C /src log -1 --format="source HEAD %H %s"' > "$out/build.out" 2>&1; then
        echo "BUILD $name OK $(tail -1 "$out/build.out")"
    else
        echo "BUILD $name FAIL"; tail -20 "$out/build.out"
    fi
    rm -rf "$st"
}

arch_check() {
    local name=$1 wt=$2 out=$B/out/$1 st
    rm -rf "$out"; mkdir -p "$out"
    st=$(stage "$name" "$wt")
    if podman run --rm --cpus 4 --memory 4g -v "$st:/src:ro" docker.io/library/archlinux:latest bash -c 'set -e
        pacman -Sy --noconfirm --needed base-devel icu pkgconf git >/dev/null 2>&1
        cp -a /src /b; cd /b; make -C qrexec-lib all check NO_REBUILD_TABLE=1 2>&1 | tail -4
        readelf -d qrexec-lib/libqubes-rpc-filecopy.so.2 | grep NEEDED; pacman -Q zlib gcc
        grep -n -A8 "package_qubes-vm-utils" archlinux/PKGBUILD.in | grep -E "icu|zlib"
        git -C /src log -1 --format="source HEAD %H %s"' > "$out/build.out" 2>&1; then
        echo "BUILD $name OK $(tail -1 "$out/build.out")"
    else
        echo "BUILD $name FAIL"; tail -20 "$out/build.out"
    fi
    rm -rf "$st"
}

probe_build() {
    local out=$B/out/probe; mkdir -p "$out"
    podman run --rm -v "$L/scratch/probe:/w:ro" -v "$out:/out" registry.fedoraproject.org/fedora:44 bash -c 'dnf -y -q install gcc zlib-ng-compat-devel >/dev/null 2>&1; cd /tmp && cp /w/*.c . && gcc -O2 -c -DCrc32_ComputeBuf=crc_main crc_main.c -o crc_main.o && gcc -O2 -c -DCrc32_ComputeBuf=crc_pr crc_pr.c -o crc_pr.o && gcc -O2 crcprobe.c crc_main.o crc_pr.o -lz -o /out/crcprobe-fc44' > "$out/fc44.out" 2>&1 && echo "BUILD probe-fc44 OK" || { echo "BUILD probe-fc44 FAIL"; tail -5 "$out/fc44.out"; }
    podman run --rm -v "$L/scratch/probe:/w:ro" -v "$out:/out" docker.io/library/debian:trixie bash -c 'apt-get update -q >/dev/null; apt-get install -y -q --no-install-recommends gcc libc6-dev zlib1g-dev >/dev/null 2>&1; cd /tmp && cp /w/*.c . && gcc -O2 -c -DCrc32_ComputeBuf=crc_main crc_main.c -o crc_main.o && gcc -O2 -c -DCrc32_ComputeBuf=crc_pr crc_pr.c -o crc_pr.o && gcc -O2 crcprobe.c crc_main.o crc_pr.o -lz -o /out/crcprobe-deb13' > "$out/deb13.out" 2>&1 && echo "BUILD probe-deb13 OK" || { echo "BUILD probe-deb13 FAIL"; tail -5 "$out/deb13.out"; }
}

rpm_build fc44-crc  "$W/wt-lab-crc"  localhost/luw2-f44 .fc44.luw2crc &
rpm_build fc44-both "$W/wt-lab-both" localhost/luw2-f44 .fc44.luw2both &
rpm_build fc44-rev  "$W/wt-lab-rev"  localhost/luw2-f44 .fc44.luw2rev &
wait
rpm_build fc41-both "$W/wt-lab-both" localhost/luw2-f41 .fc41.luw2both &
deb_build deb13-both "$W/wt-lab-both" &
arch_check arch-both "$W/wt-lab-both" &
probe_build &
wait
echo "ALL BUILDS DONE $(date -u +%FT%TZ)"
