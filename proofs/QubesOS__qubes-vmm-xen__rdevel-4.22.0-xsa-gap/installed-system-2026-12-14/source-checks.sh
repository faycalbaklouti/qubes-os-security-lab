#!/bin/bash
# Is there a newer Xen build for the development version than the one tested,
# and does the packaging source carry patches for the four advisories?
# Usage: source-checks.sh <directory holding the upstream clones>
# Read-only for the clone (no fetch, no checkout); one HTTP GET.
set -u
X=$1/qubes-vmm-xen
echo "date=$(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "### 1. qubes-vmm-xen origin/main=$(git -C "$X" rev-parse origin/main), last fetch $(date -u -r "$X/.git/FETCH_HEAD" +%FT%TZ 2>/dev/null)"
git -C "$X" log -4 --format='%h %ad %s' --date=short origin/main
echo "files on origin/main with xsa in their name:"
git -C "$X" ls-tree -r --name-only origin/main | grep -i xsa
echo "patch lines in xen.spec.in that name XSA-524, 525, 535 or 543: $(git -C "$X" show origin/main:xen.spec.in | grep -c -i -E 'xsa-?(524|525|535|543)')"
echo "### 2. xen-hypervisor builds in rdevel/current-testing (newest last)"
curl -s -m 60 https://yum.qubes-os.org/rdevel/current-testing/host/fc41/rpm/ | grep -o -E 'xen-hypervisor-[0-9][^"<>]*\.x86_64\.rpm' | sort -u -V | tail -4
