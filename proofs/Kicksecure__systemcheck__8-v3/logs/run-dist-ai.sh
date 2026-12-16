#!/bin/bash
## Runs the dist-ai suites for systemcheck the way consumer-dist-ai-tests.yml does,
## inside debian:trixie-slim. Usage: run-dist-ai.sh <label> <component-git-rev>
set -o errexit -o nounset -o pipefail
label="$1"; rev="$2"
T=/srv/lanes/RESUBMIT-V3-Kicksecure-systemcheck/tmp
work="${T}/ws-${label}"
rm -rf -- "${work}"
mkdir -p -- "${work}"
git -C "${T}/sc" worktree remove --force "${work}/component" 2>/dev/null || true
git -C "${T}/sc" archive --prefix=component/ "${rev}" | tar -x -C "${work}"
git -C "${T}/dist-ai" archive --prefix=dist-ai/ FETCH_HEAD_AI | tar -x -C "${work}"
git -C "${T}/hs" archive --prefix=helper-scripts/ HEAD | tar -x -C "${work}"
nice -n 19 podman run --rm --cap-add=SYS_ADMIN --security-opt=apparmor=unconfined \
  -v "${work}:/w" -e GITHUB_WORKSPACE=/w -e DIST_AI_ALLOW_HOST_TESTS=1 -w /w docker.io/library/debian:trixie-slim bash -c '
set -o errexit
apt-get update --quiet >/dev/null
apt-get install --yes --no-install-recommends ca-certificates file git rsync python3 python3-pytest python3-hypothesis safe-rm sudo >/dev/null
git config --global --add safe.directory "*"
dist-ai/ci/dist-ai-tests-ci-hs-runtime.sh /w/helper-scripts
dist-ai/ci/dist-ai-tests-ci-run.sh --core --component systemcheck --component-root /w/component \
  --timeout-core 600 --helper-scripts-root /w/helper-scripts --allow-skip systemcheck-tests-bwrap
'
