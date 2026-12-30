#!/bin/bash
## Runs the checks of this bundle on the base commits and on the patched
## trees. The exit status is 0 only when every "before" run fails and every
## "after" run passes.
##
## "before" is the base commit of trees.json. "after" is the base with every
## patch of the repository. The repositories have no test suite, so the checks
## are the programs in harnesses/, which run the real scripts. The onion-grater
## harness runs the real onion-grater against a real tor. After each patch of a
## series, the scripts of the repository must still parse.
##
## The checkouts in REPOS_DIR are only read: each run uses a shared clone in a
## scratch folder that is removed at the end.
##
## REPOS_DIR   checkouts of the repositories of trees.json, in folders named like
##             the keys of trees.json (default: the folder repos two levels above
##             this script). helper-scripts is only read, for its libraries.
## VERIFY_TMP  folder for the scratch files, must allow running programs
##             (default: TMPDIR, else /tmp)
##
## Needs: root (or a user namespace that maps root), git, bash, python3 with
## PyYAML, psutil and stem, tor, iproute2 (ip), util-linux (unshare, setpriv,
## flock), overlayfs, openssl and base32. No network and no Qubes are needed.
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-${REPOS_ROOT:-$(cd "$DIR/../../repos" 2>/dev/null && pwd || echo /path/to/repos)}}"
VERIFY_TMP="${VERIFY_TMP:-${TMPDIR:-/tmp}}"
mkdir -p "$VERIFY_TMP"
WORK="$(mktemp -d "$VERIFY_TMP/verifyXXXXXXXXXX")"
export TMPDIR="$WORK/tmp"
export VERIFY_TMP="$TMPDIR"
export PYTHONDONTWRITEBYTECODE=1
mkdir "$TMPDIR" || exit 1
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
AUTHOR_EMAIL="133955468+faycalbaklouti@users.noreply.github.com"
MISMATCHES=0
trap 'rm -rf "$WORK"' EXIT

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tree_of() { json "print(d['$1']['final_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }
scrub() { sed -e "s|$WORK|<scratch>|g" -e "s|$REPOS_DIR|<repos>|g" -e "s|$DIR/||g"; }
indent() { scrub | sed 's/^/    /'; }

## checkout REPO NAME all|none: a shared clone at the base, with the patches or without
checkout() {
    local repo="$1" name="$2" p
    git clone -q --shared --no-checkout "$REPOS_DIR/$repo" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    if [ "$3" = all ]; then
        for p in $(patches_of "$repo"); do
            git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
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
## each_commit REPO: the scripts of the repository parse after every patch, one at a time
each_commit() {
    local repo="$1" name="$1-each" p n=0 bad=0
    git clone -q --shared --no-checkout "$REPOS_DIR/$repo" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    for p in $(patches_of "$repo"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
        n=$((n + 1))
        if bash "$DIR/harnesses/commit_check.sh" "$WORK/$name" > "$WORK/each.txt" 2>&1; then
            echo "    commit $n of $(patches_of "$repo" | wc -l): $(basename "$p"): ok"
        else
            echo "    commit $n: $(basename "$p"): FAILED"
            indent < "$WORK/each.txt" | tail -8
            bad=1
        fi
    done
    return "$bad"
}

export HELPER_SCRIPTS_PATH="$WORK/helper-scripts"
git clone -q --shared --no-checkout "$REPOS_DIR/helper-scripts" "$HELPER_SCRIPTS_PATH" || exit 1
git -C "$HELPER_SCRIPTS_PATH" checkout -q --detach "$(base_of helper-scripts)" || exit 1

run_onion_grater() { python3 -B "$DIR/harnesses/onion_grater_harness.py" "$WORK/$1" 2>&1 | indent; return "${PIPESTATUS[0]}"; }
run_anon_gw() { bash "$DIR/harnesses/anon_gw_harness.sh" "$WORK/$1" 2>&1 | indent; return "${PIPESTATUS[0]}"; }
run_anon_ws() { bash "$DIR/harnesses/anon_ws_harness.sh" "$WORK/$1" 2>&1 | indent; return "${PIPESTATUS[0]}"; }
run_uwt() { bash "$DIR/harnesses/uwt_harness.sh" "$WORK/$1" 2>&1 | indent; return "${PIPESTATUS[0]}"; }
run_qubes_whonix() { bash "$DIR/harnesses/qubes_whonix_harness.sh" "$WORK/$1" 2>&1 | indent; return "${PIPESTATUS[0]}"; }

## check REPO RUNNER
check() {
    local repo="$1" runner="$2"
    section "$repo"
    checkout "$repo" "$repo-before" none
    checkout "$repo" "$repo-after" all
    tree_check "$repo" "$repo-after"
    identity_check "$repo" "$repo-after"
    expect fail "$repo before" "$runner" "$repo-before"
    expect pass "$repo after" "$runner" "$repo-after"
    section "$repo: the scripts parse after every commit"
    expect pass "$repo commits" each_commit "$repo"
}

check onion-grater run_onion_grater
check anon-gw-anonymizer-config run_anon_gw
check anon-ws-disable-stacked-tor run_anon_ws
check uwt run_uwt
check qubes-whonix run_qubes_whonix

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
