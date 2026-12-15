#!/bin/bash
# usage: run.sh <tree-dir> <log-name> <unittest args...>
set -uo pipefail
U=/srv/lanes/EXP-U41/unit
IMG=localhost/exp-u41-test:f41
TREE=$1; NAME=$2; shift 2
mkdir -p $U/logs
{
  echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) tier=container (podman, Fedora 41, python $(podman run --rm $IMG python3 -V 2>&1))"
  echo "# tree=$TREE commit=$(git -C $TREE rev-parse HEAD) dirty=$(git -C $TREE status --porcelain | wc -l)"
  echo "# cmd: python3 -m unittest -v $*"
  podman run --rm --network=none --cpus=4 --memory=3g \
    -e PYTHONDONTWRITEBYTECODE=1 -e PYTHONPATH=test-packages:/qrexec \
    -v "$TREE:/src:ro" -v "$U/qubes-core-qrexec:/qrexec:ro" -v "$U:/unit:ro" -e EXTRA_TEST="${EXTRA_TEST:-}" -w /src \
    $IMG sh -c 'cp -a /src /tmp/work && cd /tmp/work && { [ -z "$EXTRA_TEST" ] || cp /unit/$EXTRA_TEST qubes/tests/; } && export QUBES_TEST=1 && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; python3 -m unittest -v "$@"' sh "$@"
  echo "# rc=$?"
} > $U/logs/$NAME.log 2>&1
tail -n 6 $U/logs/$NAME.log
grep -E '^(FAIL|ERROR):' $U/logs/$NAME.log | head -20
