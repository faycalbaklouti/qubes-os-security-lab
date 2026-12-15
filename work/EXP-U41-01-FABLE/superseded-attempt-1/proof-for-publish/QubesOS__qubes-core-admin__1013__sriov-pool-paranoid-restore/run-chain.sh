#!/bin/bash
set -u
C=${C:-/var/tmp/sriov-restore-chain}
H=$C/harness
IMG=localhost/qubes-core-admin-test:f41
git -C "$C/pr-check" diff > "$H/dom0-only-check.diff"
git -C "$C/pr-fix9963" diff > "$H/fix-9963.diff"

run() {
  name=$1 tree=$2 revert=$3
  log=$H/chain-$name.log
  {
    echo "# arm=$name commit=$(git -C "$C/$tree" rev-parse HEAD) local-diff-lines=$(git -C "$C/$tree" diff | wc -l) revert-check=$revert"
    echo "# qrexec=$(git -C "$C/qrexec" rev-parse HEAD) image=$(podman image inspect --format '{{.Id}}' $IMG | cut -c1-12) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
    podman run --rm --network=none --cpus=4 --memory=3g \
      -e PYTHONDONTWRITEBYTECODE=1 -e PYTHONPATH=test-packages:/qrexec -e QUBES_TEST=1 \
      -v "$C/$tree":/src:ro -v "$C/qrexec":/qrexec:ro -v "$H":/h:ro -w /src $IMG \
      sh -c 'cp -a /src /tmp/work && rm -f /tmp/work/.git && cd /tmp/work &&
        if [ "$0" = yes ]; then git apply -R /h/dom0-only-check.diff && echo "check reverted: $(grep -c on_feature_set_or_remove qubes/ext/sriov.py) handler lines left in sriov.py"; fi &&
        cp /h/sriov_restore_chain.py qubes/tests/ &&
        python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1;
        python3 -m unittest -v qubes.tests.sriov_restore_chain 2>&1' "$revert"
    echo "# rc=$?"
  } > "$log" 2>&1
  echo "===== $name"
  grep -E "^RESULT|^(OK|FAILED)|^(FAIL|ERROR):|rc=|check reverted" "$log"
}

run pr-base pr-base no
run pr-head pr-head no
run pr-fix9963 pr-fix9963 no
run pr-fix9963-check pr-fix9963-check no
run check-reverted pr-fix9963-check yes
