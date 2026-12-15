#!/bin/bash
# Round 4, shape review of the final tree d307e4e6 (commit 6974a16), by families other than the code's author.
cd /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/PR-26
C=/srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-4
python3 /srv/lanes/council.py --item RESUBMIT-CODE-dist-upgrade-PR26 --round 4 --kind shape --repo QubesOS/qubes-dist-upgrade --author anthropic/claude-fable-5-2 \
  --context $C/main-qubes-dist-upgrade-r4.3.sh \
  --context $C/branch-qubes-dist-upgrade-r4.3.sh \
  --context $C/r4.2-lvm2-set-default-global_filter.patch \
  --context $C/DECISION.md \
  --context $C/PLAN.md \
  --context $C/round-3-RESPONSES.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-stage-5-cases.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/lvmconfig-test.txt \
  $C/0001-Import-LVM-devices-with-the-R4.2-default-filter.patch
echo "COUNCIL_EXIT=$?"
