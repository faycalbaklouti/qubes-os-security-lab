#!/bin/bash
# Runs inside the project's CI build image with the run dir mounted at /w.
# usage: run-ci.sh <tree> <job>; jobs follow .gitlab-ci.yml on the tested tree:
#   amdgpu       debian/x86_64_build_amdgpu
#   check-meson  mesa check meson (extends debian/x86_64_build)
#   amdgpu-werror-tests  not a CI job: the amdgpu renderer built with -Werror, then meson test
#   amdgpu-novrend-werror  not a CI job: the amdgpu renderer alone (-D vrend=false) with -Werror
#   fmt          clang-format-diff on the changed lines (/w/src/<tree>.diff), src/drm/.clang-format
set -u
t=$1
job=$2
S=/w/ci/$job-$t
rm -rf "$S"
mkdir -p "$S"
tar -C "$S" -xf "/w/src/$t.tar"
cd "$S"
echo "date=$(date -u +%FT%TZ) $(cat /w/HOSTINFO) image=$(cat /w/IMAGE)"
echo "tree $t = $(cat /w/src/$t.commit) job=$job"
export FDO_CI_CONCURRENT=8
use_clang() {
  if [ -n ${AUTO_LLVM_VERSION+x} ]; then export LLVM_VERSION=$(ls /usr/bin/llvm-config-[0-9]* | sed -e 's./usr/bin/llvm-config-..'); export CC=clang-${LLVM_VERSION}; fi
}
case $job in
  amdgpu)
    export EXTRA_OPTION="-D drm-renderers=amdgpu-experimental"
    ;;
  check-meson)
    export EXTRA_OPTION="-D werror=true" TEST_SUITE=make-check-meson
    use_clang
    ;;
  amdgpu-werror-tests)
    export EXTRA_OPTION="-D werror=true -D drm-renderers=amdgpu-experimental" TEST_SUITE=make-check-amdgpu
    use_clang
    ;;
  amdgpu-novrend-werror)
    export EXTRA_OPTION="-D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false"
    use_clang
    ;;
  fmt)
    clang-format-19 --version
    out=$(clang-format-diff-19 -p1 < "/w/src/$t.diff")
    rc=$?
    [ -n "$out" ] && { echo "$out"; rc=1; }
    echo "clang-format-diff output lines: $(printf '%s' "$out" | grep -c '')"
    echo "JOB $job tree $t rc=$rc end=$(date -u +%FT%TZ)"
    exit $rc
    ;;
  *)
    echo "unknown job $job"
    exit 2
    ;;
esac
.gitlab-ci/meson/build.sh
rc=$?
if [ -f "results/${TEST_SUITE:-build}/testlog.txt" ]; then
  grep -E '^ *[0-9]+/[0-9]+ |^Ok:|^Fail:|^Expected Fail:|^Unexpected Pass:|^Skipped:|^Timeout:' "results/${TEST_SUITE}/testlog.txt" | tail -40
fi
grep -c 'warning:' _build/meson-logs/meson-log.txt 2>/dev/null | sed 's/^/meson-log warning lines: /'
echo "JOB $job tree $t rc=$rc end=$(date -u +%FT%TZ)"
exit $rc
