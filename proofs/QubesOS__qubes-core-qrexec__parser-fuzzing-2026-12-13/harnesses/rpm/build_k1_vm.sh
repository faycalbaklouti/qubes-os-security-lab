#!/bin/bash
# Build qube-side qrexec RPMs (fc44, v4.3.15 + finding-01 fix) on build-host-1 cores 0-7.
set -euo pipefail
R=/srv/audit/qrexec-fuzz/work/rpm-out
WT=/srv/audit/qrexec-fuzz/work/wt/qrexec-fix-v4.3.15
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) source=$(git -C "$WT" rev-parse HEAD)"
podman build -q -t localhost/u21-f44 -f /srv/audit/qrexec-fuzz/work/h/rpm/Containerfile.f44 /srv/audit/qrexec-fuzz/work/h/rpm
stage=$R/stage-k1vm; rm -rf "$stage" "$R/k1-fix-f44"; mkdir -p "$R/k1-fix-f44"
git clone -q --no-local --no-checkout "$WT" "$stage" && git -C "$stage" checkout -q --detach "$(git -C "$WT" rev-parse HEAD)"
podman run --rm --cpuset-cpus 0-7 --memory 8g -v "$stage":/src:ro -v "$R/k1-fix-f44":/out \
  -v /srv/audit/qrexec-fuzz/work/src/qubes-builderv2/qubesbuilder/plugins/source_rpm/scripts:/qb:ro \
  -v /srv/audit/qrexec-fuzz/work/h/rpm/in-container.sh:/ic.sh:ro localhost/u21-f44 \
  bash /ic.sh .fc44u21k1 rpm_spec/qubes-qrexec.spec rpm_spec/qubes-qrexec-vm.spec \
  > "$R/k1-fix-f44/build.out" 2>&1 && echo "K1 VM build OK" || { echo "K1 VM build FAIL"; tail -40 "$R/k1-fix-f44/build.out"; exit 1; }
rm -rf "$stage"
ls -la "$R/k1-fix-f44/rpms"
echo "end=$(date -u +%FT%TZ)"
