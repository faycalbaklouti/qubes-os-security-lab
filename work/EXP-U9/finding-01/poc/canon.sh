#!/bin/bash
# Read-only: why does the receiver refuse the two control packages?  Run its two checks by hand.
cd /root/completion-20261212/EXP-U9 || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q qubes-rpm-oxide
T=$(mktemp -d /tmp/exp-u9-canon.XXXXXX)
for run in unsigned otherkey signed; do
  f=$run/qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
  echo "### $run"
  echo "\$ rpmcanon --allow-old-pkgs -- $f out.rpm"
  rpmcanon --allow-old-pkgs -- "$f" "$T/$run.rpm"; echo "exit=$?"
  echo "\$ rpmkeys -K (flags of qubes-receive-updates) $f"
  LC_ALL=C rpmkeys -K '--define=_pkgverify_level all' '--define=_pkgverify_flags 0x0' -- "$f"; echo "exit=$?"
done
rm -rf "$T"
rpmcanon --help 2>&1 | head -20
