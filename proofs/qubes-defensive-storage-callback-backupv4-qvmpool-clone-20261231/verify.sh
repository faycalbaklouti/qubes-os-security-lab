#!/bin/bash
# Rebuilds the patched trees from the base commits, runs the unit tests of
# the touched modules on the base tree, on the base tree with only the test
# patches and on the patched tree, and runs the linters on the changed files.
# Needs QUBES_REPOS_DIR to point at a directory with clones of
# qubes-core-admin, qubes-core-admin-client and qubes-core-qrexec.
# Prints PASS or FAIL lines and exits non-zero if any check failed.

# The test runners are called through a variable.
# shellcheck disable=SC2317
OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-storage-clone.XXXXXX)"
trap 'rm -rf -- "$RUN"' EXIT

export GIT_AUTHOR_NAME=faycalbaklouti
export GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME
export GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
export PYTHONDONTWRITEBYTECODE=1

ADMIN=qubes-core-admin
CLIENT=qubes-core-admin-client
QREXEC="$REPOS_DIR/qubes-core-qrexec"
failures=0

result() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

tree_field() {   # REPO FIELD
    python3 -c 'import json, sys
for tree in json.load(open(sys.argv[1])):
    if tree["repo"] == sys.argv[2]:
        print(tree[sys.argv[3]])' "$OUT/trees.json" "$1" "$2"
}

prepare() {   # REPO DIRECTORY WHICH-PATCHES (all|tests)
    local repo=$1 dir=$2 which=$3 base patches
    base=$(tree_field "$repo" base_commit)
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$dir" &&
        git -C "$dir" checkout -q "$base" || return 1
    case $which in
        all) patches=("$OUT/patches/$repo"/*.patch) ;;
        tests) patches=("$OUT/patches/$repo"/*-tests-*.patch) ;;
        *) patches=() ;;
    esac
    [ "${#patches[@]}" = 0 ] || git -C "$dir" am -q -3 "${patches[@]}"
}

# Run the tests of one repository in a tree and print "<status> <test id>".
run_admin() {   # TREE
    local tree=$1 ep=$1/../egg
    mkdir -p "$ep"
    (cd "$tree" && python3 setup.py -q egg_info --egg-base "$ep" > /dev/null 2>&1)
    (
        cd "$tree" || exit 1
        export PYTHONPATH="$ep:$tree/test-packages:$QREXEC"
        python3 -m pytest -p no:cacheprovider -q -rA --tb=no \
            qubes/tests/storage.py qubes/tests/storage_file.py \
            qubes/tests/storage_callback.py qubes/tests/storage_lvm.py \
            qubes/tests/storage_zfs.py
        # the other classes of this module need loop devices and mounts
        python3 -m pytest -p no:cacheprovider -q -rA --tb=no \
            qubes/tests/storage_reflink.py -k TC_11
    ) 2> /dev/null | sed -n -e 's/^\(PASSED\|FAILED\|ERROR\) \([^ ]*\).*/\1 \2/p' | sort
}

CLIENT_MODULES="qubesadmin.tests.app qubesadmin.tests.storage
    qubesadmin.tests.backup.restore qubesadmin.tests.backup.backupcompatibility
    qubesadmin.tests.backup.dispvm qubesadmin.tests.tools.qvm_pool
    qubesadmin.tests.tools.qvm_pool_legacy qubesadmin.tests.tools.qvm_clone
    qubesadmin.tests.tools.qvm_backup qubesadmin.tests.tools.qvm_backup_restore"

run_client() {   # TREE
    local tree=$1
    # shellcheck disable=SC2086
    (cd "$tree" && PYTHONPATH="$tree:$tree/test-packages" \
        python3 "$OUT/harnesses/run_unittest.py" $CLIENT_MODULES) 2> /dev/null |
        sed -n 's/^RESULT \([A-Za-z]*\) \(.*\)/\1 \2/p' | sort
}

failed_ids() {   # RESULT-FILE
    sed -n -e 's/^\(FAILED\|ERROR\|FAIL\) //p' "$1" | sort -u
}

new_ids() {   # BASE-RESULT-FILE PATCHED-RESULT-FILE
    sed 's/^[A-Za-z]* //' "$1" | sort -u > "$RUN/ids-base"
    sed 's/^[A-Za-z]* //' "$2" | sort -u > "$RUN/ids-patched"
    comm -13 "$RUN/ids-base" "$RUN/ids-patched"
}

check_repo() {   # REPO RUNNER EXPECTED-FILE
    local repo=$1 runner=$2 expected=$3 n
    echo "== $repo =="
    prepare "$repo" "$RUN/$repo-patched/src" all
    result "$?" "the patches apply to the base commit"
    [ "$(git -C "$RUN/$repo-patched/src" rev-parse 'HEAD^{tree}')" = \
        "$(tree_field "$repo" patched_tree)" ]
    result "$?" "the patched tree matches the recorded tree"

    local clone=$RUN/$repo-patched/src n_patches base
    base=$(tree_field "$repo" base_commit)
    n_patches=$(find "$OUT/patches/$repo" -name '*.patch' | wc -l)
    git -C "$clone" revert --no-commit "HEAD~$n_patches..HEAD" > /dev/null 2>&1
    git -C "$clone" diff --quiet "$base" --
    result "$?" "reverting the patches restores the base tree"
    git -C "$clone" revert --abort > /dev/null 2>&1
    git -C "$clone" reset -q --hard HEAD

    [ "$(git -C "$clone" log --format=%B "$base..HEAD" | grep -ci 'co-authored-by')" = 0 ]
    result "$?" "no Co-authored-by trailer"
    [ "$(git -C "$clone" log --format='%an <%ae>' "$base..HEAD" | sort -u)" = \
        "$GIT_AUTHOR_NAME <$GIT_AUTHOR_EMAIL>" ]
    result "$?" "every patch is authored by $GIT_AUTHOR_NAME"

    # fix commits come first, then the commits that only add tests
    local seen_test=0 order_ok=0 subject c
    for c in $(git -C "$clone" rev-list --reverse "$base..HEAD"); do
        subject=$(git -C "$clone" log -1 --format=%s "$c")
        case $subject in
            tests:*) seen_test=1 ;;
            *) [ "$seen_test" = 0 ] || order_ok=1 ;;
        esac
    done
    [ "$order_ok" = 0 ] && [ "$seen_test" = 1 ]
    result "$?" "every fix commit comes before the commits that only add tests"

    prepare "$repo" "$RUN/$repo-base/src" none
    prepare "$repo" "$RUN/$repo-tests/src" tests
    result "$?" "the test patches apply to the base commit alone"
    "$runner" "$RUN/$repo-base/src" > "$RUN/$repo-base.res"
    "$runner" "$RUN/$repo-tests/src" > "$RUN/$repo-tests.res"
    "$runner" "$clone" > "$RUN/$repo-patched.res"

    # tests that fail on the base tree for reasons of this machine
    # (no loop devices, no LVM or ZFS) are no result either way
    failed_ids "$RUN/$repo-base.res" > "$RUN/$repo-base.fail"
    echo "tests that fail on the base tree too: $(wc -l < "$RUN/$repo-base.fail")"

    failed_ids "$RUN/$repo-tests.res" | comm -13 "$RUN/$repo-base.fail" - \
        > "$RUN/$repo-tests.fail"
    sed 's/^/    fails without the fix: /' "$RUN/$repo-tests.fail"
    sort "$expected" > "$RUN/$repo-want"
    cmp -s "$RUN/$repo-tests.fail" "$RUN/$repo-want"
    result "$?" "base with the test patches: exactly the $(wc -l < "$RUN/$repo-want") expected tests fail"

    failed_ids "$RUN/$repo-patched.res" | comm -13 "$RUN/$repo-base.fail" - \
        > "$RUN/$repo-patched.fail"
    [ ! -s "$RUN/$repo-patched.fail" ]
    result "$?" "patched: no test fails that passes on the base tree"

    new_ids "$RUN/$repo-base.res" "$RUN/$repo-patched.res" > "$RUN/$repo-new"
    n=$(wc -l < "$RUN/$repo-new")
    [ "$n" -gt 0 ] && ! grep -qFx -f "$RUN/$repo-new" "$RUN/$repo-patched.fail"
    result "$?" "patched: all $n new tests pass"
    [ -z "$(git -C "$clone" status --porcelain)" ]
    result "$?" "the tests leave the tree clean"
    echo
}

echo "python: $(python3 --version 2>&1)"
echo "pytest: $(python3 -m pytest --version 2>&1)"
echo "pylint: $(python3 -m pylint --version 2>&1 | head -1)"
echo "black: $(black --version 2>&1 | head -1)"
echo "git: $(git --version)"
echo

check_repo "$ADMIN" run_admin "$OUT/harnesses/expected-base-failures-$ADMIN.txt"
check_repo "$CLIENT" run_client "$OUT/harnesses/expected-base-failures-$CLIENT.txt"

# ---- linters on the changed files of the patched trees ----

echo "== linters =="
admin=$RUN/$ADMIN-patched/src
client=$RUN/$CLIENT-patched/src
admin_files=$(git -C "$admin" diff --name-only "$(tree_field "$ADMIN" base_commit)" -- '*.py')
client_files=$(git -C "$client" diff --name-only "$(tree_field "$CLIENT" base_commit)" -- '*.py')
# shellcheck disable=SC2086
(cd "$admin" && black -l80 --check $admin_files > /dev/null 2>&1)
result "$?" "$ADMIN: black -l80 on the changed files"
admin_src=$(echo "$admin_files" | grep -v tests/)
# shellcheck disable=SC2086
(cd "$admin" && PYTHONPATH="$RUN/$ADMIN-patched/egg:$admin/test-packages:$QREXEC" \
    python3 -m pylint $admin_src > "$RUN/pylint-admin.log" 2>&1)
result "$?" "$ADMIN: pylint on the changed source files"
client_src=$(echo "$client_files" | grep -v tests/)
# shellcheck disable=SC2086
(cd "$client" && PYTHONPATH="$client:$client/test-packages" \
    python3 -m pylint --extension-pkg-whitelist=rpm,lxml $client_src \
    > "$RUN/pylint-client.log" 2>&1)
result "$?" "$CLIENT: pylint on the changed source files"
shellcheck -x "$OUT/verify.sh"
result "$?" "verify.sh is clean under shellcheck"
echo

if [ "$failures" = 0 ]; then
    echo "all checks passed"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
