#!/bin/bash
set -euo pipefail

OUT=/srv/qubes-lab/runs/completion-20261212/EXP-U1b
WORK=$OUT/work
SRC=/srv/qubes-lab/runs/completion-20261212/EXP-U1/src

python3 "$WORK/test_findings_on_aws2.py"

mkdir -p "$OUT/finding-01/poc" "$OUT/finding-02/poc" "$OUT/finding-03/poc"
cp "$WORK/verify_finding_01.py" "$OUT/finding-01/poc/"
cp "$WORK/verify_finding_02.py" "$OUT/finding-02/poc/"
cp "$WORK/verify_finding_03.py" "$OUT/finding-03/poc/"

podman run --rm \
    --tmpfs /tmp:rw,exec \
    -v "$SRC:/src:ro" \
    -v "$OUT:/out:rw" \
    localhost/expu1b-asan-fc41 \
    bash -ceu '
        mkdir -p /tmp/pkgmeta/qubesadmin-4.3.36.dist-info
        printf "Metadata-Version: 2.1\nName: qubesadmin\nVersion: 4.3.36\n" \
            > /tmp/pkgmeta/qubesadmin-4.3.36.dist-info/METADATA

        echo "=== Finding 01: PRE-FIX vs POST-FIX ==="
        set +e
        PYTHONPATH=/src/qubes-core-admin-client:/tmp/pkgmeta python3 /out/finding-01/poc/verify_finding_01.py PRE-FIX \
            > /out/finding-01/poc/before.log 2>&1
        rc_pre_1=$?
        set -e
        echo "Finding 01 pre-fix rc=$rc_pre_1"
        cat /out/finding-01/poc/before.log
        test "$rc_pre_1" -eq 2

        PYTHONPATH=/out/work/qubes-core-admin-client-work:/tmp/pkgmeta python3 /out/finding-01/poc/verify_finding_01.py POST-FIX \
            > /out/finding-01/poc/after.log 2>&1
        cat /out/finding-01/poc/after.log

        echo "=== Finding 02: PRE-FIX vs POST-FIX ==="
        set +e
        PYTHONPATH=/src/qubes-core-admin-linux:/src/qubes-core-admin-client:/tmp/pkgmeta python3 /out/finding-02/poc/verify_finding_02.py PRE-FIX \
            > /out/finding-02/poc/before.log 2>&1
        rc_pre_2=$?
        set -e
        echo "Finding 02 pre-fix rc=$rc_pre_2"
        cat /out/finding-02/poc/before.log
        test "$rc_pre_2" -eq 2

        PYTHONPATH=/out/work/qubes-core-admin-linux-work:/src/qubes-core-admin-client:/tmp/pkgmeta python3 /out/finding-02/poc/verify_finding_02.py POST-FIX \
            > /out/finding-02/poc/after.log 2>&1
        cat /out/finding-02/poc/after.log

        echo "=== Finding 03: PRE-FIX vs POST-FIX ==="
        set +e
        PYTHONPATH=/src/qubes-core-admin-client:/tmp/pkgmeta python3 /out/finding-03/poc/verify_finding_03.py PRE-FIX \
            > /out/finding-03/poc/before.log 2>&1
        rc_pre_3=$?
        set -e
        echo "Finding 03 pre-fix rc=$rc_pre_3"
        cat /out/finding-03/poc/before.log
        test "$rc_pre_3" -eq 2

        PYTHONPATH=/out/work/qubes-core-admin-client-work:/tmp/pkgmeta python3 /out/finding-03/poc/verify_finding_03.py POST-FIX \
            > /out/finding-03/poc/after.log 2>&1
        cat /out/finding-03/poc/after.log

        echo "=== Upstream Regression Suites (POST-FIX) ==="
        chmod -R a+rX /out/work/qubes-core-admin-client-work /tmp/pkgmeta
        su -s /bin/bash nobody -c "
            cd /out/work/qubes-core-admin-client-work
            PYTHONPATH=/out/work/qubes-core-admin-client-work:/tmp/pkgmeta pytest -o cache_dir=/tmp/pytest-cache -v \
                qubesadmin/tests/tools/qvm_template.py \
                qubesadmin/tests/tools/qvm_template_postprocess.py
        " 2>&1 | tee /out/work/pytest-admin-client-post.log

        cd /out/work/qubes-core-admin-linux-work
        PYTHONPATH=/out/work/qubes-core-admin-linux-work:/out/work/qubes-core-admin-client-work:/tmp/pkgmeta pytest -v \
            vmupdate/tests/ \
            2>&1 | tee /out/work/pytest-vmupdate-post.log
    '
