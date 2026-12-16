#!/bin/bash
# usage: unit_arms.sh <bundle> [root]
# Three-arm runs of the new tests of QubesOS/qubes-core-admin-client#546 and
# #541 in localhost/cac-ci:f45, as gitlab-runner (the CI user) or as root:
# the new tests on main, on the branch, with the fix reverted, on the code of
# the PR heads as posted, and (#541) with the fill made unconditional.
set -u
D=$(cd "$(dirname "$0")" && pwd)
BUNDLE=$1 AS=${2:-gitlab-runner}
USEROPT=()
[ "$AS" = root ] && USEROPT=(--user root)
mkdir -p "$D/logs"
podman run --rm "${USEROPT[@]}" -v "$BUNDLE:/bundle/repo.bundle:ro,Z" localhost/cac-ci:f45 bash -c '
cd /tmp && git clone -q /bundle/repo.bundle src 2>/dev/null; cd src
for b in r546 r541 pr546 pr541; do git branch -q -f $b origin/$b 2>/dev/null || git fetch -q /bundle/repo.bundle $b:$b; done
MAIN=e0746d6fe3540e4f0e8d62556d931290aa7f1511
id; python3 --version
export PATH="$HOME/.local/bin:$PATH"
git checkout -q -f r546
pip3 install --quiet --group=dev --group=build . > /tmp/pip.log 2>&1; echo "pip install exit $?"
T546=qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_file_types
T541="qubesadmin.tests.app.TC_00_VMCollection.test_013_refresh_keeps_cached_power_state qubesadmin.tests.app.TC_00_VMCollection.test_014_refresh_fills_power_state_cache"
arm() {
    echo; echo "=== $1"; echo "\$ $2"
    git checkout -q -f "$3"; eval "$4"
    git diff --stat HEAD | tail -1
    PYTHONPATH=test-packages python3 -m unittest -v $5 2>&1 | grep -E "^(test_|FAIL:|ERROR:|AssertionError|Ran |OK|FAILED)|Unexpected call|!= " | head -12
    git revert --quit 2>/dev/null; git checkout -q -f "$3"
}
arm "#546 new test on main e0746d6 (no fix)" "qvm_template.py from main, tests from the branch" r546 "git checkout -q $MAIN -- qubesadmin/tools/qvm_template.py" "$T546"
arm "#546 new test on the branch" "branch r546" r546 ":" "$T546"
arm "#546 new test, fix reverted" "git revert --no-commit of the fix commit" r546 "git revert --no-commit r546~1" "$T546"
arm "#546 new test, regular files no longer accepted" "S_ISDIR(mode) or S_ISREG(mode) -> S_ISDIR(mode)" r546 "sed -i \"s/if not (stat.S_ISDIR(mode) or stat.S_ISREG(mode)):/if not stat.S_ISDIR(mode):/\" qubesadmin/tools/qvm_template.py" "$T546"
arm "#546 new test on the PR head code 1657a8a" "qvm_template.py from 1657a8a, tests from the branch" r546 "git checkout -q pr546 -- qubesadmin/tools/qvm_template.py" "$T546"
arm "#541 new tests on main e0746d6 (no fix)" "app.py from main, tests from the branch" r541 "git checkout -q $MAIN -- qubesadmin/app.py" "$T541"
arm "#541 new tests on the branch" "branch r541" r541 ":" "$T541"
arm "#541 new tests, fix reverted" "git revert --no-commit of the fix commit" r541 "git revert --no-commit r541~1" "$T541"
arm "#541 new tests, fill without the cache check" "elif vm._power_state_cache is None -> else" r541 "sed -i \"s/            elif vm._power_state_cache is None:/            else:/\" qubesadmin/app.py" "$T541"
arm "#541 new tests on the posted PR head code 873d64a" "app.py from 873d64a, tests from the branch" r541 "git checkout -q pr541 -- qubesadmin/app.py" "$T541"
' > "$D/logs/unit-arms-$AS.log" 2>&1
cat "$D/logs/unit-arms-$AS.log"
