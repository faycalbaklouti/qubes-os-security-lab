#!/bin/bash
set -euo pipefail

WORKDIR=/srv/qubes-lab/runs/completion-20261212/EXP-U1b/work
RPM_SRC=/srv/qubes-lab/runs/completion-20261212/EXP-U1/src/rpm

podman build -t localhost/expu1b-asan-fc41 -f "$WORKDIR/Containerfile.asan" "$WORKDIR"

podman run --rm \
    -v "$RPM_SRC:/rpm-src:ro" \
    -v "$WORKDIR:/work:rw" \
    localhost/expu1b-asan-fc41 \
    bash -ceu '
        rm -rf /work/rpm-asan-build
        cmake -S /rpm-src -B /work/rpm-asan-build -G Ninja \
            -DCMAKE_INSTALL_PREFIX=/usr \
            -DENABLE_ASAN=ON \
            -DENABLE_UBSAN=ON \
            -DWITH_SEQUOIA=ON \
            -DENABLE_PYTHON=OFF \
            -DENABLE_PLUGINS=OFF \
            -DWITH_DBUS=OFF \
            -DWITH_AUDIT=OFF \
            -DWITH_FAPOLICYD=OFF \
            -DWITH_SELINUX=OFF
        ninja -C /work/rpm-asan-build -j16 librpm librpmio rpmkeys rpm2archive
        ls -lh /work/rpm-asan-build/tools/rpmkeys /work/rpm-asan-build/lib/librpm.so* /work/rpm-asan-build/rpmio/librpmio.so*
    '
