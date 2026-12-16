#!/bin/bash
# Three-arm unit test runs for #709 and #714 in the CI container.
set -u
repo=/srv/lanes/RESUBMIT-V3-core-agent-linux-3/tmp/repo
out=/srv/lanes/RESUBMIT-V3-core-agent-linux-3/ci-logs
arm() { # name, base rev, test module, then "path:rev" overlays
    name=$1 base=$2 mod=$3; shift 3
    wt=/srv/lanes/RESUBMIT-V3-core-agent-linux-3/tmp/arm-$name
    git -C "$repo" worktree remove --force "$wt" 2>/dev/null
    git -C "$repo" worktree add -q --detach "$wt" "$base"
    for o in "$@"; do git -C "$wt" checkout -q "${o#*:}" -- "${o%%:*}"; done
    echo "### arm $name: base $base, overlays: $*"
    git -C "$wt" status --short
    podman run --rm -e PYTHONPATH=test-packages -v "$wt":/src:Z -w /src localhost/rccal-ci-f44b \
        python3 -m unittest -v "$mod" 2>&1 | grep -E "\.\.\. (ok|FAIL|ERROR)$|^Ran |^OK|^FAILED"
    git -C "$repo" worktree remove --force "$wt"
}
{
arm 709-test-on-main origin/main qubesagent.test_mount_dirs qubesagent/test_mount_dirs.py:v3-709
arm 709-fix-and-test v3-709 qubesagent.test_mount_dirs
arm 709-fix-reverted v3-709 qubesagent.test_mount_dirs vm-systemd/mount-dirs.sh:origin/main
} > "$out/arms-709.txt" 2>&1
{
arm 714-new-test-on-main origin/main qubesagent.test_firewall qubesagent/test_firewall.py:v3-714
arm 714-fix-and-new-test v3-714 qubesagent.test_firewall
arm 714-fix-with-old-test v3-714 qubesagent.test_firewall qubesagent/test_firewall.py:origin/main
} > "$out/arms-714.txt" 2>&1
cat "$out/arms-709.txt"; grep -E "^###|FAIL|^Ran|^OK" "$out/arms-714.txt"
