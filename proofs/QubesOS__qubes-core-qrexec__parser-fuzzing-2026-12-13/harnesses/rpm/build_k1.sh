#!/bin/bash
# Build dom0 qrexec RPMs (v4.3.15 + K1 fix) and fetch the signed stock RPMs, on build-host-1 cores 0-7.
set -euo pipefail
R=/srv/audit/qrexec-fuzz/work/rpm-out
WT=/srv/audit/qrexec-fuzz/work/wt/qrexec-fix-v4.3.15
mkdir -p "$R"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) source=$(git -C "$WT" rev-parse HEAD)"
stage=$R/stage-k1; rm -rf "$stage" "$R/k1-fix-f41"; mkdir -p "$R/k1-fix-f41"
git clone -q --no-local --no-checkout "$WT" "$stage" && git -C "$stage" checkout -q --detach "$(git -C "$WT" rev-parse HEAD)"
podman run --rm --cpuset-cpus 0-7 --memory 8g -v "$stage":/src:ro -v "$R/k1-fix-f41":/out \
  -v /srv/audit/qrexec-fuzz/work/src/qubes-builderv2/qubesbuilder/plugins/source_rpm/scripts:/qb:ro \
  -v /srv/audit/qrexec-fuzz/work/h/rpm/in-container.sh:/ic.sh:ro localhost/u21-f41 \
  bash /ic.sh .fc41u21k1 rpm_spec/qubes-qrexec.spec rpm_spec/qubes-qrexec-dom0.spec \
  > "$R/k1-fix-f41/build.out" 2>&1 && echo "K1 build OK" || { echo "K1 build FAIL"; tail -40 "$R/k1-fix-f41/build.out"; exit 1; }
rm -rf "$stage"
mkdir -p "$R/stock-f41"
podman run --rm --cpuset-cpus 0-7 -v "$R/stock-f41":/out localhost/u21-f41 bash -c \
  'cd /out && dnf -q download qubes-core-qrexec-4.3.15-1.fc41 qubes-core-qrexec-libs-4.3.15-1.fc41 qubes-core-qrexec-dom0-4.3.15-1.fc41 && rpm -K *.rpm && sha256sum *.rpm > stock.sha256'
ls -la "$R/k1-fix-f41/rpms" "$R/stock-f41"
echo "end=$(date -u +%FT%TZ)"
