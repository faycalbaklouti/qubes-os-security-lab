#!/bin/bash
set -euo pipefail

WORKDIR=/srv/qubes-lab/runs/completion-20261212/EXP-U1b/work
RPM_OXIDE_SRC=/srv/qubes-lab/runs/completion-20261212/EXP-U1/src/qubes-rpm-oxide
EXPU1_WORK=/srv/qubes-lab/runs/completion-20261212/EXP-U1/work

podman run --rm \
    --tmpfs /tmp:rw,exec \
    -v "$RPM_OXIDE_SRC:/rpm-oxide:ro" \
    -v "$EXPU1_WORK:/expu1-work:ro" \
    -v "$WORKDIR:/work:rw" \
    localhost/expu1b-asan-fc41 \
    bash -ceu '
        gcc -Wall -Wextra -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer \
            -I/work/rpm-asan-build/include \
            /work/test_rpm_presig_asan.c \
            -L/work/rpm-asan-build/lib -L/work/rpm-asan-build/rpmio \
            -Wl,-rpath,/work/rpm-asan-build/lib:/work/rpm-asan-build/rpmio \
            -lrpm -lrpmio \
            -o /work/test_rpm_presig_asan

        export ASAN_OPTIONS="detect_leaks=0:halt_on_error=1:print_stacktrace=1"
        export UBSAN_OPTIONS="halt_on_error=0:print_stacktrace=1"

        rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-*

        echo "=== 1. Running in-process ASAN+UBSAN harness on librpm 4.20.1 + rpm-sequoia 1.7.0 ==="
        {
            /work/test_rpm_presig_asan /expu1-work/e4-DIFF-4-2344.rpm 20000
            /work/test_rpm_presig_asan /expu1-work/e4-DIFF-2-1374.rpm 10000
            /work/test_rpm_presig_asan /rpm-oxide/data/lua-5.4.2-1.fc33.x86_64.rpm 10000
        } 2>&1 | tee /work/asan-presig-harness.log

        echo "=== 2. Running ASAN+UBSAN rpmkeys -K on signed packages ==="
        LD_LIBRARY_PATH="/work/rpm-asan-build/lib:/work/rpm-asan-build/rpmio" \
            /work/rpm-asan-build/tools/rpmkeys -K \
            --define="_pkgverify_level all" \
            --define="_pkgverify_flags 0x0" \
            /expu1-work/e4-DIFF-4-2344.rpm /expu1-work/e4-DIFF-2-1374.rpm 2>&1 | tee -a /work/asan-presig-harness.log

        echo "=== 3. Running qubes-rpm-oxide 0.2.9 cargo test + rpmcanon with ASAN/UBSAN librpm ==="
        rm -rf /tmp/rpm-oxide-test
        cp -a /rpm-oxide /tmp/rpm-oxide-test
        cd /tmp/rpm-oxide-test
        cargo build --workspace --all-features
        LD_PRELOAD="/usr/lib64/libasan.so.8:/usr/lib64/libubsan.so.1" \
        LD_LIBRARY_PATH="/work/rpm-asan-build/lib:/work/rpm-asan-build/rpmio" \
            cargo test --workspace --all-features 2>&1 | tee /work/rpm-oxide-with-asan-librpm.log

        LD_PRELOAD="/usr/lib64/libasan.so.8:/usr/lib64/libubsan.so.1" \
        LD_LIBRARY_PATH="/work/rpm-asan-build/lib:/work/rpm-asan-build/rpmio" \
            ./target/debug/rpmcanon --allow-old-pkgs -- /expu1-work/e4-DIFF-4-2344.rpm /tmp/canon-out.rpm 2>&1 | tee -a /work/rpm-oxide-with-asan-librpm.log
        ls -lh /tmp/canon-out.rpm
    '
