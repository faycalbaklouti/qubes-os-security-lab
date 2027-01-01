#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding clones of the four repositories> bash verify.sh > verification.log 2>&1
# No network access is needed. The tests replace the storage commands, the
# libvirt domain, the vchan library and the kernel's inotify queue with
# stand-ins, so nothing is mounted, removed, rebooted or sent anywhere.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "REPOS_DIR must name a directory holding the clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 gcc make black; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done
python3 -c 'import pytest, lxml, docutils, jinja2, yaml, pyinotify' 2> /dev/null \
    || die "python3 needs pytest, lxml, docutils, jinja2, pyyaml and pyinotify"

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
export HOME="$SCR/home"
mkdir -p "$HOME"

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(qubes-core-admin qubes-core-admin-client qubes-core-qrexec qubes-core-qubesdb)

tjson() { # repo field
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"] == "QubesOS/" + repo:
        print(entry[field])
        break
else:
    sys.exit(1)
PY
}

echo "git: $(git --version)"
echo "python: $(python3 --version)"
echo "pytest: $(python3 -m pytest --version 2>&1 | head -n 1)"
echo "gcc: $(gcc --version | head -n 1)"
echo "black: $(black --version | head -n 1)"

# 1. Rebuild each tree from its patch series and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date \
            "$OUT/patches/$r"/*.patch > "$SCR/am.out" 2>&1; then
        cat "$SCR/am.out"
        fail "$r: patch series does not apply to $base"
        continue
    fi
    head=$(git -C "$SCR/$r" rev-parse HEAD)
    tree=$(git -C "$SCR/$r" rev-parse 'HEAD^{tree}')
    if [ "$head" = "$(tjson "$r" head)" ] && [ "$tree" = "$(tjson "$r" tree)" ]; then
        ok "$r: rebuilt commit $head, tree $tree"
    else
        fail "$r: rebuilt $head / $tree differs from trees.json"
    fi
    want=$(tjson "$r" patches_sha256)
    have=$(cd "$OUT/patches/$r" && sha256sum -- *.patch | sha256sum | cut -d' ' -f1)
    if [ "$want" = "$have" ]; then
        ok "$r: patch files match their recorded checksum"
    else
        fail "$r: patch files differ from the checksum in trees.json"
    fi
    rm -rf "$SCR/fp"
    git -C "$SCR/$r" format-patch -q --no-signature --zero-commit -o "$SCR/fp" "$base..HEAD"
    if diff -r "$SCR/fp" "$OUT/patches/$r" > /dev/null; then
        ok "$r: patch files equal format-patch of the rebuilt commits"
    else
        fail "$r: patch files differ from format-patch of the rebuilt commits"
    fi
done

# 2. Commit hygiene: identity, equal dates, no trailers, clean whitespace.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    d=$SCR/$r
    bad=$(git -C "$d" log --format='%an|%ae|%cn|%ce|%ad|%cd' --date=raw "$base..HEAD" \
        | awk -F'|' -v n="$AUTHOR_NAME" -v e="$AUTHOR_EMAIL" \
            '!($1 == n && $2 == e && $3 == n && $4 == e && $5 == $6) { c++ } END { print c + 0 }')
    if [ "$bad" = 0 ]; then
        ok "$r: author and committer are $AUTHOR_NAME with equal dates on every commit"
    else
        fail "$r: $bad commits with a wrong identity or unequal dates"
    fi
    if git -C "$d" log --format=%B "$base..HEAD" | grep -qiE '^(Signed-off-by|Co-authored-by):'; then
        fail "$r: a commit message carries a Signed-off-by or Co-authored-by trailer"
    else
        ok "$r: no Signed-off-by or Co-authored-by trailers"
    fi
    git -C "$d" diff --check "$base" HEAD > /dev/null
    rc=$?
    if [ "$rc" -eq 0 ]; then ok "$r: git diff --check rc=0"; else fail "$r: git diff --check rc=$rc"; fi
done

# The core-admin tests import qrexec from the patched qubes-core-qrexec tree.
QREXEC=$SCR/qubes-core-qrexec
export QUBES_TEST=1

prepare() { # dir : the core-admin tests read entry points from an egg-info
    local dir=$1
    case "$dir" in
    */qubes-core-admin | */wt-*-qubes-core-admin)
        (cd "$dir" && python3 setup.py -q egg_info --egg-base test-packages) > /dev/null 2>&1 \
            || die "cannot create the egg-info in $dir" ;;
    esac
}

run_test() { # repo dir test-file test-expression ; output goes to $SCR/run.out
    local repo=$1 dir=$2 file=$3 expr=$4
    prepare "$dir"
    case "$repo" in
    qubes-core-admin)
        (cd "$dir" && PYTHONPATH=test-packages:$QREXEC python3 -m pytest -q \
            -p no:cacheprovider "$file" -k "$expr") ;;
    qubes-core-qubesdb)
        (cd "$dir/tests" && make -s test-mainloop-sigterm > /dev/null \
            && ./test-mainloop-sigterm) ;;
    *)
        (cd "$dir" && python3 -m pytest -q -p no:cacheprovider "$file" -k "$expr") ;;
    esac > "$SCR/run.out" 2>&1
}

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# repo|fix subject|test files copied onto the base for arm A|test file|test expression
CASES=(
"qubes-core-admin|Stop the volume if start_encrypted fails|qubes/tests/storage.py|qubes/tests/storage.py|test_000_start_encrypted or test_001_start_encrypted"
"qubes-core-admin|End the import if volume Clear fails early|qubes/tests/api_admin.py|qubes/tests/api_admin.py|test_812_vm_volume_clear_touch_fails"
"qubes-core-admin|Finish domain-stopped if storage.stop() fails|qubes/tests/vm/qubesvm.py|qubes/tests/vm/qubesvm.py|test_736_domain_stopped_storage_stop_fails"
"qubes-core-admin-client|Do not edit the object cache while refreshing it|qubesadmin/tests/storage.py|qubesadmin/tests/storage.py|test_001_list_after_removal"
"qubes-core-admin-client|Drop a cached property value after set or reset|qubesadmin/tests/app.py|qubesadmin/tests/app.py|TC_31_PropertyCache"
"qubes-core-admin-client|Drop the cached power state after a failed shutdown|qubesadmin/tests/events.py|qubesadmin/tests/events.py|test_failed_shutdown_drops_cached_power_state"
"qubes-core-qrexec|policy: reload the policy when the inotify queue overflows|qrexec/tests/policy/utils.py|qrexec/tests/policy/utils.py|test_30_queue_overflow"
"qubes-core-qubesdb|daemon: restore the signal mask when ppoll is interrupted|tests|tests|-"
)

for c in "${CASES[@]}"; do
    IFS='|' read -r repo subject tfiles tfile texpr <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)

    if run_test "$repo" "$d" "$tfile" "$texpr"; then
        ok "$repo: '$subject': test passes with the fix"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: '$subject': test fails with the fix"
    fi

    wt=$SCR/wt-a-$repo
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    run_test "$repo" "$wt" "$tfile" "$texpr"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        fail "$repo: '$subject': test passes on the base"
    elif [ "$rc" -eq 1 ]; then
        ok "$repo: '$subject': test fails on the base"
    else
        tail -n 20 "$SCR/run.out"; die "$repo: '$subject': exit code $rc on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c-$repo
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: '$subject': cannot revert the fix"
    else
        run_test "$repo" "$wt" "$tfile" "$texpr"
        rc=$?
        if [ "$rc" -eq 0 ]; then
            fail "$repo: '$subject': test passes with the fix reverted"
        elif [ "$rc" -eq 1 ]; then
            ok "$repo: '$subject': test fails with the fix reverted"
        else
            tail -n 20 "$SCR/run.out"
            die "$repo: '$subject': exit code $rc with the fix reverted"
        fi
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 4. Normal use: these existing or unchanged-behaviour tests pass on the base
# and on the patched tree.
# repo|test files copied onto the base|test file|test expression
KEEP=(
"qubes-core-admin|qubes/tests/storage.py|qubes/tests/storage.py|test_002_start_encrypted_keeps_volume_started"
"qubes-core-admin|qubes/tests/api_admin.py|qubes/tests/api_admin.py|test_810_vm_volume_clear"
"qubes-core-admin-client|qubesadmin/tests/app.py|qubesadmin/tests/app.py|test_014_refresh_cache"
"qubes-core-admin-client|qubesadmin/tests/events.py|qubesadmin/tests/events.py|test_pre_change_events_preserve_cache"
"qubes-core-qrexec|qrexec/tests/policy/utils.py|qrexec/tests/policy/utils.py|test_00_policy_init"
)

for c in "${KEEP[@]}"; do
    IFS='|' read -r repo tfiles tfile texpr <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    head=$(git -C "$d" rev-parse HEAD)
    for arm in base patched; do
        if [ "$arm" = base ]; then
            wt=$SCR/wt-k-$repo
            git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
            git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
        else
            wt=$d
        fi
        if run_test "$repo" "$wt" "$tfile" "$texpr"; then
            ok "$repo: $texpr passes on the $arm tree"
        else
            tail -n 20 "$SCR/run.out"; fail "$repo: $texpr fails on the $arm tree"
        fi
        [ "$arm" = base ] && git -C "$d" worktree remove --force "$wt"
    done
done

# 5. Whole test modules: nothing that passes on the base may fail on the
# patched tree. Some tests fail on both trees when the host lacks the Qubes
# libraries; the lists are compared, not required to be empty. The base list
# includes the new tests, which fail there by design.
failed_list() { # repo dir test-files... ; prints the failed test ids
    local repo=$1 dir=$2; shift 2
    prepare "$dir"
    case "$repo" in
    qubes-core-admin)
        (cd "$dir" && PYTHONPATH=test-packages:$QREXEC python3 -m pytest -q \
            -p no:cacheprovider "$@" 2>&1) ;;
    *)
        (cd "$dir" && python3 -m pytest -q -p no:cacheprovider "$@" 2>&1) ;;
    esac | sed -n 's/^FAILED \([^ ]*\).*/\1/p' | sort
}
MODULES=(
"qubes-core-admin|qubes/tests/storage.py qubes/tests/api_admin.py qubes/tests/vm/qubesvm.py"
"qubes-core-admin-client|qubesadmin/tests/storage.py qubesadmin/tests/app.py qubesadmin/tests/events.py"
"qubes-core-qrexec|qrexec/tests/policy/utils.py"
)
for c in "${MODULES[@]}"; do
    IFS='|' read -r repo files <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    head=$(git -C "$d" rev-parse HEAD)
    wt=$SCR/wt-m-$repo
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    git -C "$wt" checkout -q "$head" -- $files || die "cannot copy tests for $repo"
    # shellcheck disable=SC2086
    failed_list "$repo" "$wt" $files > "$SCR/failed-base.txt"
    # shellcheck disable=SC2086
    failed_list "$repo" "$d" $files > "$SCR/failed-patched.txt"
    git -C "$d" worktree remove --force "$wt"
    new=$(comm -13 "$SCR/failed-base.txt" "$SCR/failed-patched.txt" | wc -l)
    if [ "$new" -eq 0 ]; then
        ok "$repo: no test fails only on the patched tree ($(wc -l < "$SCR/failed-base.txt") failed on the base, $(wc -l < "$SCR/failed-patched.txt") on the patched tree)"
    else
        comm -13 "$SCR/failed-base.txt" "$SCR/failed-patched.txt"
        fail "$repo: $new tests fail only on the patched tree"
    fi
done

# 6. Every new test passes on the patched tree.
ALL=(
"qubes-core-admin|qubes/tests/storage.py|TC_11_EphemeralVolume"
"qubes-core-admin-client|qubesadmin/tests/app.py|TC_31_PropertyCache"
"qubes-core-qrexec|qrexec/tests/policy/utils.py|test_30_queue_overflow"
)
for c in "${ALL[@]}"; do
    IFS='|' read -r repo tfile texpr <<< "$c"
    if run_test "$repo" "$SCR/$repo" "$tfile" "$texpr"; then
        ok "$repo: $texpr passes on the patched tree ($(grep -Eo '[0-9]+ passed' "$SCR/run.out"))"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: new tests fail on the patched tree"
    fi
done
if run_test qubes-core-qubesdb "$SCR/qubes-core-qubesdb" - -; then
    ok "qubes-core-qubesdb: the new test passes on the patched tree ($(tail -n 1 "$SCR/run.out"))"
else
    tail -n 20 "$SCR/run.out"; fail "qubes-core-qubesdb: the new test fails on the patched tree"
fi

# 7. Formatting and warnings of the changed files.
black -q -l80 --check \
    "$SCR/qubes-core-admin/qubes/storage/__init__.py" \
    "$SCR/qubes-core-admin/qubes/api/admin.py" \
    "$SCR/qubes-core-admin/qubes/vm/qubesvm.py" \
    "$SCR/qubes-core-admin/qubes/tests/storage.py" \
    "$SCR/qubes-core-admin/qubes/tests/api_admin.py" \
    "$SCR/qubes-core-admin/qubes/tests/vm/qubesvm.py" \
    "$SCR/qubes-core-qrexec/qrexec/policy/utils.py" \
    "$SCR/qubes-core-qrexec/qrexec/tests/policy/utils.py" \
    && ok "black -l80 accepts the changed core-admin and qrexec files" \
    || fail "black -l80 rejects a changed core-admin or qrexec file"
python3 -m py_compile \
    "$SCR/qubes-core-admin-client/qubesadmin/base.py" \
    "$SCR/qubes-core-admin-client/qubesadmin/app.py" \
    "$SCR/qubes-core-admin-client/qubesadmin/tests/storage.py" \
    "$SCR/qubes-core-admin-client/qubesadmin/tests/app.py" \
    "$SCR/qubes-core-admin-client/qubesadmin/tests/events.py" \
    && ok "changed admin-client Python files compile" \
    || fail "changed admin-client Python files do not compile"
if (cd "$SCR/qubes-core-qubesdb/tests" && make -s clean \
        && make -s CFLAGS='-g -Wall -Wextra -Wno-unused-parameter -Wno-sign-compare -I../fuzz -I../daemon -I../include -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION=1' \
            test-mainloop-sigterm > "$SCR/cc.out" 2>&1); then
    ok "qubes-core-qubesdb: the test builds with -Wall -Wextra"
else
    cat "$SCR/cc.out"; fail "qubes-core-qubesdb: the test does not build with -Wall -Wextra"
fi

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
