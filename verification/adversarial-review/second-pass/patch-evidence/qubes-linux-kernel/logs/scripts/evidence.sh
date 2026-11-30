#!/bin/bash
# For every commit of the series: run the tests it adds on the commit itself ("after")
# and on its parent with the commit's tests/ checked out ("before").
set -u
S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch
I=$(dirname $S)
L=$I/logs
R=/srv/qubes-lab/repos/qubes-linux-kernel
TARBALL=$S/wt-main/linux-7.3.5.tar
BR=fix/security-hardening-v2
keys=(A B C D pci net blk evt gnt)
names=(pciback-pm-suspend kernel-updater-timeout kernel-updater-branch-match kernel-updater-no-match xen-pciback xen-netback xen-blkback xen-evtchn xen-gntalloc)
files=(tests/test_pciback_pm_suspend.py tests/test_kernel_updater.py tests/test_kernel_updater.py tests/test_kernel_updater.py tests/test_xen_backends_hardening.py tests/test_xen_backends_hardening.py tests/test_xen_backends_hardening.py tests/test_xen_backends_hardening.py tests/test_xen_backends_hardening.py)
sels=("test_suspend_noirq_handles_missing_drvdata" "test_request_uses_timeout" "test_branch_matches_version_boundary or test_branch_matches_exact_release" "test_branch_without_releases_returns_none or test_empty_release_list_returns_none" "test_pciback_config_space_accesses_stay_inside_the_device" "test_netback_ctrl_ring_handles_an_impossible_producer_index" "test_blkback_disconnect_after_a_failed_ring_setup" "test_evtchn_restricted_descriptor_cannot_bind_static_ports" "test_gntalloc_failed_allocation_keeps_the_grant_count")
commits=($(git -C $R rev-list --reverse origin/main..$BR))
[ ${#commits[@]} -eq 9 ] || { echo "expected 9 commits"; exit 1; }
for i in "${!keys[@]}"; do
  c=${commits[$i]}; n=$(printf '%02d' $((i+1)))-${names[$i]}
  for side in before after; do
    W=$S/ev-$side
    git -C $R worktree remove --force $W 2>/dev/null; rm -rf $W
    if [ $side = after ]; then git -C $R worktree add -q --detach $W $c
    else git -C $R worktree add -q --detach $W $c^ && git -C $W checkout -q $c -- tests; fi
    ln -sf $TARBALL $W/linux-7.3.5.tar
    log=$L/$n-$side.log
    {
      echo "# $side: $( [ $side = after ] && echo "commit $(git -C $R log -1 --format='%h %s' $c)" || echo "parent $(git -C $R log -1 --format='%h %s' $c^) with the tests of $(git -C $R log -1 --format=%h $c)")"
      echo "# command: python3 -m pytest -v -p no:cacheprovider ${files[$i]} -k '${sels[$i]}'"
      cd $W && python3 -m pytest -v -p no:cacheprovider --basetemp=$S/pytest-tmp/ev-$n-$side ${files[$i]} -k "${sels[$i]}" 2>&1
      echo "# exit status: $?"
    } > $log
    printf '%-34s %-6s %s\n' $n $side "$(grep -E '^(=+ )?[0-9]+ (passed|failed)|^=+ .*(passed|failed)' $log | tail -1)"
    git -C $R worktree remove --force $W
  done
done
