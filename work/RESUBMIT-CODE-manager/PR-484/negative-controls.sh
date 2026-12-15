#!/bin/bash
set -euo pipefail
cd /srv/lanes/RESUBMIT-CODE-manager/scratch
base=55a87fe7ae5d
draft=0ae109fe3164
root=$(mktemp -d "$PWD/ci/controls.XXXXXX")
for arm in base reverted; do
    dir=$root/$arm
    mkdir "$dir"
    if [[ $arm == base ]]; then
        git -C qubes-manager archive "$base" | tar -xf - -C "$dir"
        git -C qubes-manager archive "$draft" qubesmanager/tests/test_clipboard.py | tar -xf - -C "$dir"
    else
        git -C qubes-manager archive "$draft" | tar -xf - -C "$dir"
        # Keep the module attributes that the unchanged test fixture patches.
        git -C qubes-manager diff -U2 "$base" "$draft" -- qubesmanager/clipboard.py |
            awk '/^@@/{keep=($2 ~ /^-(38|59),/)} !/^@@/ && !hunk {print;next} /^@@/{hunk=1} keep' |
            git -C "$dir" apply --reverse
    fi
    log=ci/negative-$arm.log
    {
        date -u
        head -1 /proc/sys/kernel/random/boot_id
        sha256sum "$dir"/qubesmanager/{clipboard.py,tests/test_clipboard.py}
        diff -u <(git -C qubes-manager show "$base":qubesmanager/clipboard.py) "$dir"/qubesmanager/clipboard.py || test "$?" = 1
    } > "$log"
    rc=0
    podman run --rm --cpus=2 -v "$dir:/src:ro" localhost/rcm484-qmgr-ci:f44 bash -ec '
        cp -a /src ~/manager && cd ~/manager
        make ui res
        PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -q --tb=short qubesmanager/tests/test_clipboard.py
    ' >> "$log" 2>&1 || rc=$?
    echo "$arm: pytest exit $rc"
    tail -8 "$log" | cut -c1-150
    test "$rc" = 1
done
