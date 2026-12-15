#!/bin/bash
# stubtest.sh <ref> <tag>: the old PR head's stub test of shmoverride.c, run out of tree against <ref> (inside the container)
set -uo pipefail
ref=$1 tag=$2
d=$(mktemp -d)
git -C /w/qubes-gui-daemon archive "$ref" | tar -x -C "$d"
git -C /w/qubes-gui-daemon show origin/pr199:shmoverride/test-shmoverride.c > "$d/shmoverride/test-shmoverride.c"
git -C /w/qubes-gui-daemon show origin/pr199:shmoverride/Makefile > "$d/shmoverride/Makefile"
mkdir -p /var/run/qubes
rpm -q libubsan > /dev/null || dnf -y -q install libubsan > /dev/null 2>&1
echo "== $tag $(git -C /w/qubes-gui-daemon rev-parse "$ref"), shmoverride.c sha256 $(sha256sum "$d/shmoverride/shmoverride.c" | cut -c1-16)"
make -C "$d/shmoverride" check BACKEND_VMM=xen 2>&1 | grep -E 'PASS|FAIL|error|Error' | sed 's/^/   /'
rm -rf "$d"
