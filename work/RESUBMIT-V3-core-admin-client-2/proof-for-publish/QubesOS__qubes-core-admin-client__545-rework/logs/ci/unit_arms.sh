#!/bin/bash
# usage: unit_arms.sh <bundle> <label> <fix-commit> <branch-head> <code files> -- <test ids>
# Three arms for the new tests of one PR in localhost/rv3cac2-ci:f45, as
# gitlab-runner: (1) the tests on main's code, (2) the branch, (3) the branch
# with the fix commit's code changes reverted.
set -u
D=$(cd "$(dirname "$0")" && pwd)
BUNDLE=$1 LABEL=$2 FIX=$3 HEAD=$4; shift 4
FILES=(); while [ "$1" != "--" ]; do FILES+=("$1"); shift; done; shift
TESTS="$*"
podman run --rm -v "$BUNDLE:/bundle/repo.bundle:ro,Z" localhost/rv3cac2-ci:f45 bash -c '
cd /tmp && git clone -q /bundle/repo.bundle src 2>/dev/null; cd src
MAIN=e0746d6fe3540e4f0e8d62556d931290aa7f1511 FIX='"$FIX"' HEAD='"$HEAD"'
FILES="'"${FILES[*]}"'" TESTS="'"$TESTS"'"
export PATH="$HOME/.local/bin:$PATH"
git checkout -q -f $HEAD
pip3 install --quiet --group=dev --group=build . > /tmp/pip.log 2>&1; echo "pip install exit $?"
arm() {
    echo; echo "=== $1"; echo "\$ $2"
    git checkout -q -f $HEAD; eval "$3"
    echo "code differs from the branch in: $(git diff --stat HEAD | tail -1)"
    PYTHONPATH=test-packages python3 -m unittest -v $TESTS 2>&1 | grep -E "^(test_|FAIL:|ERROR:|AssertionError|Ran |OK|FAILED)|Unexpected|!= |not called"
}
arm "new tests on main $MAIN (no fix)" "git checkout $MAIN -- $FILES" "git checkout -q $MAIN -- $FILES"
arm "new tests on the branch $HEAD" "(nothing changed)" ":"
arm "new tests, fix commit reverted" "git show $FIX -- $FILES | git apply -R" "git show $FIX -- $FILES | git apply -R"
' > "$D/logs/unit-arms-$LABEL.log" 2>&1
cat "$D/logs/unit-arms-$LABEL.log"
