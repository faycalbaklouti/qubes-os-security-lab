#!/bin/bash
# usage: ci_job.sh <bundle> <commit> <label> [root]
# Runs the two CI jobs of qubes-core-admin-client (.gitlab-ci.yml) on one
# commit in a fresh container of localhost/rv4cac-ci:f45, as gitlab-runner
# (the CI user), or as root with a fourth argument "root". The log goes to
# logs/ci-<label>.log next to this script.
set -u
D=$(cd "$(dirname "$0")" && pwd)
BUNDLE=$1 COMMIT=$2 LABEL=$3 AS=${4:-gitlab-runner}
mkdir -p "$D/logs"
LOG=$D/logs/ci-$LABEL.log
USEROPT=()
[ "$AS" = root ] && USEROPT=(--user root)
{
echo "### ci_job.sh $LABEL: commit $COMMIT as $AS, image localhost/rv4cac-ci:f45 $(podman image inspect localhost/rv4cac-ci:f45 --format '{{.Id}}' | cut -c1-12), $(date -u +%FT%TZ)"
podman run --rm "${USEROPT[@]}" -v "$BUNDLE:/bundle/repo.bundle:ro,Z" \
    -e ENABLE_SLOW_TESTS=1 -e USER=gitlab-runner localhost/rv4cac-ci:f45 bash -c '
set -u
cd /tmp && git clone -q /bundle/repo.bundle src 2>/dev/null; cd src
git checkout -q "'"$COMMIT"'" || { echo "no commit '"$COMMIT"'"; exit 3; }
git config --global --add safe.directory "$PWD"
echo "HEAD $(git log -1 --format="%H %s")"
python3 --version; id
export PATH="$HOME/.local/bin:$PATH"
pip3 install --quiet --group=dev --group=build . > /tmp/pip.log 2>&1; echo "pip install exit $?"
echo "## checks:pylint"
PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin; echo "pylint exit $?"
echo "## checks:tests"
python3 -m build --no-isolation > /tmp/build.log 2>&1; echo "build exit $?"; tail -2 /tmp/build.log
xvfb-run ./run-tests > /tmp/tests.log 2>&1; echo "run-tests exit $?"
grep -E "^(FAIL|ERROR):" /tmp/tests.log | sort
tail -4 /tmp/tests.log
echo "## failure details"
awk "/^={70}/{p=1} p" /tmp/tests.log | head -120
'
echo "### done $(date -u +%FT%TZ)"
} > "$LOG" 2>&1
grep -E '^(HEAD|pip install exit|pylint exit|build exit|run-tests exit|FAIL:|ERROR:|Ran |OK|FAILED)|rated at' "$LOG"
