#!/bin/bash
cd /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/PR-26
python3 /srv/lanes/council.py --item RESUBMIT-CODE-dist-upgrade-PR26 --round 3 --kind patch --repo QubesOS/qubes-dist-upgrade --author anthropic/claude-fable-5-2 \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/PROOF-README.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/main-qubes-dist-upgrade-r4.3.sh \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/branch-qubes-dist-upgrade-r4.3.sh \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/r4.2-lvm2-set-default-global_filter.patch \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/PLAN.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/round-1-RESPONSES.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/round-2-RESPONSES.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/round-3-first-run-critique-gemini-4-neon.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/round-3-first-run-RESPONSES.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/council-ctx/round-3-rerun/TRACKER-NOTE-stage3-window.md \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/official-stages-4-6.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/official-after-reboot.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/official-collision.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/official-normal-use.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/official-then-this-change.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-stages-4-6.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-after-reboot.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-collision.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-normal-use.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-stage-5-cases.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/patched-follow-up.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/upgrade-stages-1-3.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/lvmconfig-test.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/filter-rules.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/package-build.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/shellcheck.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-prepare-r4.2.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-official-stages-4-6.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-official-after-reboot.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-patched-stages-4-6.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-patched-after-reboot.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-official-normal-use.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-patched-normal-use.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-patched-stage-5-cases.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-official-rpm-signatures.txt \
  --context /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/proof/QubesOS__qubes-dist-upgrade__26/logs/btrfs-first-try.txt \
  /srv/lanes/RESUBMIT-CODE-dist-upgrade/scratch/PR-26/0001-Import-LVM-devices-with-the-R4.2-default-filter.patch
echo "COUNCIL_EXIT=$?"
