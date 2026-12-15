#!/bin/bash
# R1-254-REWORK: put the proof folder together from the lane dir (lab logs already copied to lab/logs)
set -eu
LD=/srv/qubes-lab/runs/completion-20261212/R1-254-REWORK
P=$LD/proof/QubesOS__qubes-core-admin-linux__254-keyring
rm -rf "$P"
mkdir -p "$P/logs" "$P/scripts"
cp "$LD"/254/0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch "$P/"
cp "$LD"/lab/logs/*.log "$LD"/lab/logs/PROGRESS "$P/logs/"
cp "$LD"/checks/logs/unit-checks.log "$LD"/checks/logs/updatevm-equivalence.log "$LD"/checks/logs/dnf-dump-probe.log \
   "$LD"/checks/logs/test-packages-download.log "$LD"/checks/test-packages-output.txt "$P/logs/"
cp "$LD"/logs/build-rpms.log "$LD"/logs/build-hashes.log "$LD"/rpms/BUILT.txt "$LD"/build/cherry-pick-r43.txt "$P/logs/"
cp "$LD"/work/lab/*.sh "$LD"/work/lab/sender.py "$P/scripts/"
cp "$LD"/work/test-packages.sh "$LD"/work/test-packages-download.sh "$LD"/work/unit-checks.sh \
   "$LD"/work/checks-on-aws.sh "$LD"/work/dnf-dump-probe.sh "$LD"/work/build-rpms.sh "$LD"/work/build-hashes.sh \
   "$LD"/work/make-bundle.sh "$LD"/work/d0.sh "$LD"/work/equiv/updatevm-equivalence.sh \
   "$LD"/work/equiv/run-equivalence.sh "$LD"/build/rpmb.sh "$P/scripts/"
cp "$LD"/lab/RPM-GPG-KEY-qubes-4.4-primary "$P/scripts/"
cp "$LD"/work/proof/README.md "$LD"/work/proof/tested-paragraph.md "$LD"/work/proof/traces.md "$P/"
find "$P" -type f | sort | xargs ls -la | awk '{print $5, $9}'
du -sh "$P"
