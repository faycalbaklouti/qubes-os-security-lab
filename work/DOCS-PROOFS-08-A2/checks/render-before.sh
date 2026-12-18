#!/bin/sh
L=/srv/lanes/DOCS-PROOFS-08-A2
cd $L/rt-base
for d in QubesOS__qubes-issues__11377-11378 QubesOS__qubes-issues__11378 QubesOS__qubes-issues__11379 QubesOS__qubes-issues__11380-11381 QubesOS__qubes-issues__11382 QubesOS__qubes-issues__11383 QubesOS__qubes-issues__11384 QubesOS__qubes-issues__11385 QubesOS__qubes-issues__11386-11388 QubesOS__qubes-issues__11387 QubesOS__qubes-issues__11389-11390 QubesOS__qubes-issues__11391 QubesOS__qubes-issues__11392 QubesOS__qubes-issues__3437-loop-identity QubesOS__qubes-issues__btrfs-lvm-devices-file QubesOS__qubes-linux-utils__156 QubesOS__qubes-manager__484 QubesOS__qubes-manager__fw-apply-ok QubesOS__qubes-manager__issue-10433 QubesOS__qubes-manager__issue-10996 QubesOS__qubes-manager__settings-pci-strict-reset-5554 QubesOS__qubes-manager__settings-search-prohibit-start QubesOS__qubes-mgmt-salt-dom0-qvm__issue-9279-test-mode QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101 QubesOS__qubes-mgmt-salt-dom0-virtual-machines__dvm-appmenus-group-info QubesOS__qubes-mgmt-salt-dom0-virtual-machines__sys-gui-gpu-ask-target; do
  mkdir -p $L/render-before/$d
  /srv/lanes/tools/render_md.py proofs/$d/README.md --repo-root $L/rt-base --out $L/render-before/$d --tiles none > $L/render-before/$d/render.log 2>&1
  echo "$d rc=$?"
done
echo RENDER-BEFORE-DONE
