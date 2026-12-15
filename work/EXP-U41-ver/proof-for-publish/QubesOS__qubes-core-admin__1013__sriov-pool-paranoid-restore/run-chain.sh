#!/bin/bash
set -u
T=/var/tmp/exp-u41-ver
H=/srv/lanes/EXP-U41-ver/work/harness
cd $T/qca
for w in wt-pr wt-base wt-fix; do git worktree remove --force ../$w 2>/dev/null; done
git worktree prune
git worktree add -q --detach ../wt-pr pr-1013
git worktree add -q --detach ../wt-base 16d5a7333423497c0dcfd4ced50a69e958b0743b
git worktree add -q --detach ../wt-fix pr-1013
( cd ../wt-fix && git apply $H/dom0-only-guard.diff && git diff --stat )
for w in wt-pr wt-base wt-fix; do
  L=$H/chain-$w.log
  {
    echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) tier=harness (real qubesd code, podman Fedora 41 image localhost/exp-u41-test:f41)"
    echo "# tree=$w commit=$(git -C $T/$w rev-parse HEAD) local-diff-lines=$(git -C $T/$w diff | wc -l) qrexec=$(git -C $T/qrexec rev-parse HEAD)"
    podman run --rm --network=none --cpus=4 --memory=3g -e PYTHONDONTWRITEBYTECODE=1 -e PYTHONPATH=test-packages:/qrexec \
      -v $T/$w:/src:ro -v $T/qrexec:/qrexec:ro -v $H:/h:ro -w /src localhost/exp-u41-test:f41 \
      sh -c 'cp -a /src /tmp/work && cd /tmp/work && cp /h/u41ver_sriov_chain.py qubes/tests/ && export QUBES_TEST=1 && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; python3 -m unittest -v qubes.tests.u41ver_sriov_chain 2>&1'
    echo "# rc=$?"
  } > $L 2>&1
  echo "===== $w"; grep -E "U41VER|^(OK|FAILED|ERROR|FAIL)|Error|rc=" $L | head -20
done
