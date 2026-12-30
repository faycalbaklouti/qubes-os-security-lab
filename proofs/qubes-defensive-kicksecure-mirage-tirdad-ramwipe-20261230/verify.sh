#!/bin/bash
## Runs the checks of this bundle on the base commits and on the patched trees.
## The exit status is 0 only when every "before" run fails and every "after" run
## passes.
##
## "before" is the base commit of trees.json. "after" is the base with every
## patch of the repository, applied with git am. The repositories have no test
## suite for these problems, so the checks are the programs in harnesses/, which
## run the real scripts and code with stand-ins for the system around them.
##
## REPOS_ROOT  checkouts of the repositories of trees.json, in folders named like
##             the keys of trees.json (default: ./repos). They are only read:
##             each run uses a shared clone in a scratch folder that is removed at
##             the end.
## VERIFY_TMP  folder for the scratch files, must allow running programs
##             (default: TMPDIR, else /tmp)
##
## Needs: root (the security-misc check mounts in a mount namespace of its own),
## git, bash, gcc, dune with lwt, cstruct, logs and fmt for OCaml, and
## start-stop-daemon, timeout, unshare and make. No network and no Qubes are
## needed.
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
REPOS_ROOT="$(cd "${REPOS_ROOT:-./repos}" 2>/dev/null && pwd)" || { echo "REPOS_ROOT does not exist"; exit 2; }
VERIFY_TMP="${VERIFY_TMP:-${TMPDIR:-/tmp}}"
mkdir -p "$VERIFY_TMP"
WORK="$(mktemp -d "$VERIFY_TMP/verifyXXXXXXXXXX")"
chmod 755 "$WORK"
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
AUTHOR_EMAIL="133955468+faycalbaklouti@users.noreply.github.com"
MISMATCHES=0
trap 'rm -rf "$WORK"' EXIT

json() { python3 -c "import json; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tree_of() { json "print(d['$1']['head_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }
scrub() { sed -e "s|$WORK|<scratch>|g" -e "s|$REPOS_ROOT|<repos>|g" -e "s|$DIR/||g"; }
indent() { scrub | sed 's/^/    /'; }

## checkout REPO NAME all|none: a shared clone at the base, with the patches or without
checkout() {
    local repo="$1" name="$2" p
    git clone -q --shared --no-checkout "$REPOS_ROOT/$repo" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    if [ "$3" = all ]; then
        for p in $(patches_of "$repo"); do
            git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
            echo "applied $(basename "$p")"
        done
    fi
}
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

run_harness() { bash "$DIR/harnesses/$1/run.sh" "$WORK/$2" 2>&1 | indent; return "${PIPESTATUS[0]}"; }

## check REPO
check() {
    local repo="$1"
    section "$repo"
    checkout "$repo" "$repo-before" none
    checkout "$repo" "$repo-after" all | indent
    tree_check "$repo" "$repo-after"
    identity_check "$repo" "$repo-after"
    expect fail "$repo before" run_harness "$repo" "$repo-before"
    expect pass "$repo after" run_harness "$repo" "$repo-after"
}

for repo in helper-scripts mirage-qubes mirage-xen ram-wipe security-misc tirdad; do
    check "$repo"
done

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
