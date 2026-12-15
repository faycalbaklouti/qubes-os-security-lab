#!/bin/bash
# Queued-item apply checks against the new qubes-core-admin tip. Scratch clone under the lane dir; the audited clone is only read.
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
R=/srv/qubes-lab/runs/completion-20261212
WK=$LANE/work
mkdir -p $WK
echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ ! -d $WK/qubes-core-admin/.git ]; then git clone -q --no-hardlinks /srv/qubes-lab/repos/qubes-core-admin $WK/qubes-core-admin; fi
cd $WK/qubes-core-admin
git fetch -q https://github.com/QubesOS/qubes-core-admin.git '+refs/heads/main:refs/remotes/up/main' '+pull/999/head:refs/remotes/pr/999'
echo "scratch clone up/main: $(git rev-parse up/main)"
git checkout -q --detach e4f81ba169bc
git reset -q --hard e4f81ba169bc; git clean -qfd
P1=$R/EXP-U27/finding-01/patch/0001-api-internal-expire-temporary-firewall-rules-after-r.patch
P2=$R/EXP-U27/finding-01/patch/variant-on-pr999/0001-api-internal-expire-temporary-firewall-rules-after-r.patch
P3=$R/IF7-fix/artifacts/qubes-core-admin-9855.patch
for p in $P1 $P3; do
  echo "=== $p"; grep -E "^Subject:" $p | head -2; sed -n '/^---$/,/^diff --git/p' $p | grep -E '\|' 
  if git apply --check $p 2>/tmp/udr-apply.err; then echo "APPLY-CHECK on tip e4f81ba1: clean"; else echo "APPLY-CHECK on tip e4f81ba1: FAILS"; head -5 /tmp/udr-apply.err; fi
done
echo "=== EXP-U27 variant on #999: tip + pr/999, then the variant patch"
if git -c user.name=udr -c user.email=udr@localhost merge -q --no-edit refs/remotes/pr/999 >/dev/null 2>&1; then
  echo "merge pr/999 into tip: clean"
  if git apply --check $P2 2>/tmp/udr-apply.err; then echo "APPLY-CHECK variant on tip+#999: clean"; else echo "APPLY-CHECK variant on tip+#999: FAILS"; head -5 /tmp/udr-apply.err; fi
else echo "merge pr/999 into tip: CONFLICT"; fi
git reset -q --hard e4f81ba169bc; git clean -qfd
echo "=== files the two patches touch vs files the upstream delta touched"
git diff --name-only d6f47cb426bf e4f81ba169bc | sort > /tmp/udr-up.txt
for p in $P1 $P3; do grep -E '^diff --git' $p | sed 's|diff --git a/\(.*\) b/.*|\1|' | sort > /tmp/udr-p.txt; echo "$(basename $p): overlap=[$(comm -12 /tmp/udr-up.txt /tmp/udr-p.txt | tr '\n' ' ')]"; done
rm -f /tmp/udr-apply.err /tmp/udr-up.txt /tmp/udr-p.txt
