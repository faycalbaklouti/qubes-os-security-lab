#!/bin/bash
# REV-1047-BEN-R3: device and adminvm unit tests at every commit of the squashed series, in the CI container
# (localhost/qubes-ci-ca), so each commit is shown to pass on its own.
set -u
S=/srv/lanes/REV-1047-BEN-R3-20261219/tmp/work
REPO=$S/ca
LOG=/srv/lanes/REV-1047-BEN-R3-20261219/checks/unit
mkdir -p "$LOG"
MAIN=$(git -C "$REPO" rev-parse main)
HEAD=$(git -C "$REPO" rev-parse device-listing-caches)
echo "main=$MAIN head=$HEAD tree=$(git -C "$REPO" rev-parse $HEAD^{tree}) date=$(date -u +%FT%TZ)" > "$LOG/info.txt"
d=$S/uq
[ -d "$d" ] || git -C "$REPO" worktree add -q --detach "$d" "$MAIN"
MODS="qubes/tests/devices_block.py qubes/tests/devices_pci.py qubes/tests/vm/adminvm.py"
for c in $MAIN $(git -C "$REPO" rev-list --reverse $MAIN..$HEAD); do
    git -C "$d" checkout -q -f --detach $c
    out=$(podman run --rm --network=none -v "$d":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1; export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec:$PYTHONPATH; nice -n 10 python3 -m pytest -q -p no:cacheprovider -rfE '"$MODS"' 2>&1' | sed 's/\x1b\[[0-9;]*m//g')
    echo "== $(git -C "$d" log -1 --format='%h %an: %s') : $(echo "$out" | tail -n 1)"
    echo "$out" | grep -E '^(FAILED|ERROR|SUBFAILED)' | sed 's/ - .*//' | head -12 | sed 's/^/     /'
done > "$LOG/modules-per-commit.log"
git -C "$REPO" worktree remove --force "$d"
echo UNIT_DONE
