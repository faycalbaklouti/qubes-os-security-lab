#!/bin/bash
# usage: unit_arms.sh <bundle> [root]
# Arms of the two new tests of QubesOS/qubes-core-admin-client#541 in
# localhost/rv4cac-ci:f45, as gitlab-runner (the CI user) or as root: on main
# 5045a7b (app.py from main, tests from the branch), on the branch, with the
# fix reverted, and with the fill made unconditional.
set -u
D=$(cd "$(dirname "$0")" && pwd)
BUNDLE=$1 AS=${2:-gitlab-runner}
USEROPT=()
[ "$AS" = root ] && USEROPT=(--user root)
mkdir -p "$D/logs"
podman run --rm "${USEROPT[@]}" -v "$BUNDLE:/bundle/repo.bundle:ro,Z" localhost/rv4cac-ci:f45 bash -c '
cd /tmp && git clone -q /bundle/repo.bundle src 2>/dev/null; cd src
git fetch -q /bundle/repo.bundle r541-v4:r541-v4
MAIN=5045a7bb0ea811a5b9f75b17c20086b26b2992ae
id; python3 --version
export PATH="$HOME/.local/bin:$PATH"
git checkout -q -f r541-v4
echo "branch $(git rev-parse HEAD), tree $(git rev-parse HEAD^{tree})"
pip3 install --quiet --group=dev --group=build . > /tmp/pip.log 2>&1; echo "pip install exit $?"
T541="qubesadmin.tests.app.TC_00_VMCollection.test_019_refresh_keeps_cached_power_state qubesadmin.tests.app.TC_00_VMCollection.test_020_refresh_fills_power_state_cache"
arm() {
    echo; echo "=== $1"; echo "\$ $2"
    git checkout -q -f r541-v4; eval "$3"
    git diff --stat HEAD | tail -1
    PYTHONPATH=test-packages python3 -m unittest -v $T541 2>&1 | grep -E "^(test_|FAIL:|ERROR:|AssertionError|Ran |OK|FAILED)|Unexpected call|!= " | head -12
    git revert --quit 2>/dev/null; git checkout -q -f r541-v4
}
arm "new tests on main 5045a7b (no fix)" "app.py from main, tests from the branch" "git checkout -q $MAIN -- qubesadmin/app.py"
arm "new tests on the branch" "branch r541-v4" ":"
arm "new tests, fix reverted" "git revert --no-commit of the fix commit" "git revert --no-commit r541-v4~1"
arm "new tests, fill without the cache check" "elif existing_vm._power_state_cache is None -> else" "sed -i \"s/            elif existing_vm._power_state_cache is None:/            else:/\" qubesadmin/app.py"
' > "$D/logs/unit-arms-$AS.log" 2>&1
cat "$D/logs/unit-arms-$AS.log"
