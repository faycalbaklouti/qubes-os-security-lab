#!/bin/bash
# Host-side driver on the build host: one harness run, then the CI jobs, each in the
# project's CI image. Usage: run-all.sh <run dir>
set -u
RUN=$1
IMG=$(cat "$RUN/IMAGE")
cd "$RUN" || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) kernel=$(uname -r)" > HOSTINFO
rm -rf build ci logs
mkdir -p logs
podman run --rm --name virgl-blob-size-harness --cap-add SYS_PTRACE -v "$RUN:/w" "$IMG" \
  bash /w/run-harness.sh > logs/harness-run.log 2>&1
echo "harness exit=$?"
for t in main patched; do
  for j in amdgpu check-meson amdgpu-werror-tests amdgpu-novrend-werror; do
    podman run --rm --name "virgl-blob-size-ci-$t-$j" -v "$RUN:/w" "$IMG" \
      bash /w/run-ci.sh "$t" "$j" > "logs/ci-$t-$j.log" 2>&1
    echo "ci $t $j exit=$?"
  done
done
podman run --rm --name virgl-blob-size-ci-patched-fmt -v "$RUN:/w" "$IMG" \
  bash /w/run-ci.sh patched fmt > logs/ci-patched-fmt.log 2>&1
echo "ci patched fmt exit=$?"
echo "ALL-DONE $(date -u +%FT%TZ)"
