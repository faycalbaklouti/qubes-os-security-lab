#!/bin/bash
# Runs every check of this bundle before and after the fixes. The exit status is
# 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. For qubes-gui-rust it also has the
# test patches (NNb-*), which the fix patches (NNa-*) make pass. The other
# repositories have no test suite, so their checks are the programs in harnesses/,
# run against the tree. "after" is the base with every patch. Every commit of
# every repository is also built and checked on its own.
#
# The checkouts in REPOS_ROOT are only read: each run uses a shared clone in a
# scratch directory that is removed at the end, and TMPDIR points into it.
#
# REPOS_ROOT  checkouts of the repositories of trees.json, in directories named
#             like the keys of trees.json (default: the directory repos two
#             levels above this script)
# VERIFY_TMP  directory for the scratch files, must allow running programs
#             (default: TMPDIR, else /tmp)
#
# Needs: git, cargo and rustc (edition 2018, no network: the workspace has no
# dependencies), gcc with pthreads, node, python3 with jinja2, requests, babel
# and PyYAML, bash and shellcheck. The libvchan-xen library is replaced by the
# stand-in of harnesses/vchan-stub, so no Xen is needed.
DIR="$(cd "$(dirname "$0")" && pwd)"
# run from the bundle, and harness output shows paths relative to it
cd "$DIR" || exit 1
REPOS_ROOT="${REPOS_ROOT:-$(cd "$DIR/../../repos" 2>/dev/null && pwd || echo /path/to/repos)}"
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")"
export TMPDIR="$WORK/tmp"
export VERIFY_TMP="$TMPDIR"
export CARGO_TERM_COLOR=never
export PYTHONDONTWRITEBYTECODE=1
mkdir "$TMPDIR" || exit 1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
AUTHOR_EMAIL="133955468+faycalbaklouti@users.noreply.github.com"
MISMATCHES=0
trap 'rm -rf "$WORK"' EXIT

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tree_of() { json "print(d['$1']['final_tree'])"; }
# patches_of REPO KIND: patch files in order, KIND is all, test or fix
patches_of() { json "
for c in d['$1']['commits']:
    if '$2' in ('all', c['kind']): print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }
# scrub: no path of this machine in the log
scrub() { sed -e "s|$WORK|<scratch>|g" -e "s|$REPOS_ROOT|<repos>|g" -e "s|$DIR/||g"; }
indent() { scrub | sed 's/^/    /'; }

# checkout REPO NAME KIND: shared clone at the base with the patches of KIND applied
checkout() {
    local repo="$1" name="$2" p
    git clone -q --shared --no-checkout "$REPOS_ROOT/$repo" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    for p in $(patches_of "$repo" "$3"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
    done
}
# expect fail|pass LABEL COMMAND...
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -ne 0 ]; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# identity_check NAME: the author of every patch, and no trailer
identity_check() {
    local repo="$1" base emails trailers
    base="$(base_of "$repo")"
    emails="$(git -C "$WORK/$2" log --format=%ae "$base..HEAD" | sort -u)"
    trailers="$(git -C "$WORK/$2" log --format=%B "$base..HEAD" | grep -ciE '^(Co-authored-by|Signed-off-by):')"
    if [ "$emails" = "$AUTHOR_EMAIL" ] && [ "$trailers" -eq 0 ]; then
        echo "$repo: every commit has the one author and no Co-authored-by or Signed-off-by trailer"
    else
        echo "$repo: authors '$emails', trailers $trailers"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# each_commit REPO COMMAND...: the command passes after every patch, one at a time
each_commit() {
    local repo="$1" name="$1-each" p n=0 bad=0
    shift
    git clone -q --shared --no-checkout "$REPOS_ROOT/$repo" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    for p in $(patches_of "$repo" all); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
        n=$((n + 1))
        if ( cd "$WORK/$name" && CARGO_TARGET_DIR="$WORK/target-each-$n" "$@" ) > "$WORK/each.txt" 2>&1; then
            echo "    commit $n of $(patches_of "$repo" all | wc -l): $(basename "$p"): ok"
        else
            echo "    commit $n: $(basename "$p"): FAILED"
            indent < "$WORK/each.txt" | tail -8
            bad=1
        fi
    done
    return "$bad"
}

######## stand-in for libvchan-xen
mkdir "$WORK/stub"
gcc -Wall -Wextra -Werror -O2 -shared -fPIC -pthread -o "$WORK/stub/libvchan-xen.so" \
    "$DIR/harnesses/vchan-stub/libvchan_stub.c" || exit 1
export RUSTFLAGS="-L native=$WORK/stub"
export LD_LIBRARY_PATH="$WORK/stub"

######## runners: each runs one repository's checks in a checkout and returns the status
# cargo_summary FILE: the test results of one cargo run, and the failed tests
cargo_summary() {
    local passed failed
    passed="$(grep '^test result' "$1" | awk '{s += $4} END {print s + 0}')"
    failed="$(grep '^test result' "$1" | awk '{s += $6} END {print s + 0}')"
    echo "    cargo test --workspace: $passed passed, $failed failed"
    grep -E '^test .* FAILED$|^error(\[E[0-9]+\])?: ' "$1" | sort -u | head -12 | indent
}
run_rust() {
    local d="$WORK/$1" rc=0 out="$WORK/$1.cargo"
    # a target directory of its own, so that no build of another tree is reused
    export CARGO_TARGET_DIR="$WORK/target-$1"
    ( cd "$d" && cargo test --offline --workspace ) > "$out" 2>&1 || rc=1
    cargo_summary "$out"
    ( cd "$d" && cargo check --offline -p vchan --no-default-features ) > "$out.check" 2>&1
    if [ $? -eq 0 ]; then echo "    cargo check -p vchan --no-default-features: ok"; else
        echo "    cargo check -p vchan --no-default-features: failed"
        grep -E '^error' "$out.check" | sort -u | head -3 | indent
        rc=1
    fi
    # the vchan crate against the stand-in of libvchan
    mkdir -p "$d/vchan/tests"
    cp "$DIR"/harnesses/vchan-stub/tests/*.rs "$d/vchan/tests/"
    local t
    for t in vchan_stream vchan_nonblocking; do
        ( cd "$d" && cargo test --offline -p vchan --features castable --test "$t" ) > "$out.$t" 2>&1
        if [ $? -eq 0 ]; then echo "    vchan harness $t: $(grep -c '^test .* ok$' "$out.$t") passed"; else
            echo "    vchan harness $t: failed"
            grep -E '^test .* FAILED$|^error(\[E[0-9]+\])?: ' "$out.$t" | sort -u | head -6 | indent
            rc=1
        fi
    done
    rm -rf "$d/vchan/tests"
    # every warning, without the line numbers and the path of the checkout
    cat "$out" "$out.check" "$out.vchan_stream" | grep '^warning' | grep -v 'generated [0-9]* warning' \
        | sed "s|$d|<tree>|g" | sort -u > "$out.warnings"
    return "$rc"
}
run_panic_report() {
    REPO_DIR="$WORK/$1" node "$DIR/harnesses/panic_report_harness.js" 2>&1 | indent
    return "${PIPESTATUS[0]}"
}
run_g2g() {
    REPO_DIR="$WORK/$1" python3 "$DIR/harnesses/g2g_report_harness.py" 2>&1 \
        | grep -E '^(test_.*(ok|FAIL|ERROR)$|Ran |OK|FAILED)' | indent
    return "${PIPESTATUS[0]}"
}
run_gbulb() {
    REPO_DIR="$WORK/$1" bash "$DIR/harnesses/gbulb_harness.sh" 2>&1 | indent
    return "${PIPESTATUS[0]}"
}

# check REPO RUNNER BEFORE-KIND: before and after runs
check() {
    local repo="$1" runner="$2" before="$3"
    section "$repo"
    checkout "$repo" "$repo-before" "$before"
    checkout "$repo" "$repo-after" all
    tree_check "$repo" "$repo-after"
    identity_check "$repo" "$repo-after"
    expect fail "$repo before" "$runner" "$repo-before"
    expect pass "$repo after" "$runner" "$repo-after"
}

check qubes-gui-rust run_rust test
section "qubes-gui-rust: warnings"
if [ -z "$(comm -13 "$WORK/qubes-gui-rust-before.cargo.warnings" "$WORK/qubes-gui-rust-after.cargo.warnings")" ]; then
    echo ">>> no warning that the base does not have ($(wc -l < "$WORK/qubes-gui-rust-after.cargo.warnings") warnings in both, all in qubes-castable or about .cargo/config)"
else
    echo ">>> new warnings:"; comm -13 "$WORK/qubes-gui-rust-before.cargo.warnings" "$WORK/qubes-gui-rust-after.cargo.warnings" | indent
    MISMATCHES=$((MISMATCHES + 1))
fi
if [ -n "$(grep -v 'qubes-castable\|dead_code\|never used\|std::mem::drop\|config' "$WORK/qubes-gui-rust-after.cargo.warnings")" ]; then
    echo ">>> a warning of the changed crates:"; grep -v 'qubes-castable\|dead_code\|never used\|std::mem::drop\|config' "$WORK/qubes-gui-rust-after.cargo.warnings" | indent
    MISMATCHES=$((MISMATCHES + 1))
fi
section "qubes-gui-rust: every commit builds and passes"
expect pass "qubes-gui-rust commits" each_commit qubes-gui-rust cargo test --offline --workspace

check panic_report run_panic_report none
section "panic_report: every commit has valid syntax"
expect pass "panic_report commits" each_commit panic_report node --check src/panic_report.js

check qubes-g2g-report run_g2g none
section "qubes-g2g-report: every commit compiles"
expect pass "qubes-g2g-report commits" each_commit qubes-g2g-report \
    python3 -m py_compile g2g-report.py qubes_g2g_report/component.py qubes_g2g_report/job.py qubes_g2g_report/report_builder.py

check qubes-linux-gbulb run_gbulb none
section "qubes-linux-gbulb: every commit has valid syntax"
expect pass "qubes-linux-gbulb commits" each_commit qubes-linux-gbulb bash -n debian-quilt

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
