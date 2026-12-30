#!/bin/bash
## Runs the checks of this bundle on the base commit and on the patched tree of
## linuxboot/heads. The exit status is 0 only when every "before" run fails and
## every "after" run passes.
##
## "before" is the base commit of trees.json. "after" is the base with every
## patch of patches/heads applied with git am. Heads has no test suite that runs
## on a host, so the checks are the programs in harnesses/. Each one runs the
## real Heads scripts in a private mount namespace that looks like the initramfs
## (see harnesses/sandbox.sh) and exits with the number of problems it found.
## After each patch of the series, the changed scripts must still parse.
##
## The checkout in REPOS_ROOT is only read: every run uses a shared clone in a
## scratch folder that is removed at the end.
##
## REPOS_ROOT  folder with the checkout of linuxboot/heads in a folder named
##             heads (default: ./repos)
## TMPDIR      folder for the scratch files (default: /tmp)
##
## Needs: root, git, bash, dash, busybox (with the applets awk, find, sed and
## sha256sum), gpg, unshare and mount from util-linux. No network, no TPM and no
## Heads image are needed.
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_ROOT="${REPOS_ROOT:-./repos}"
REPO="$(cd "$REPOS_ROOT/heads" 2>/dev/null && pwd)" || { echo "no checkout of heads in $REPOS_ROOT/heads"; exit 2; }
[ "$(id -u)" -eq 0 ] || { echo "this script needs root for unshare and mount"; exit 2; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/verifyXXXXXXXXXX")"
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
trap 'rm -rf "$WORK"' EXIT
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
AUTHOR_EMAIL="133955468+faycalbaklouti@users.noreply.github.com"
MISMATCHES=0

json() { python3 -c "import json; d=json.load(open('$DIR/trees.json')); $1"; }
BASE="$(json "print(d['base_commit'])")"
HEAD_TREE="$(json "print(d['head_tree'])")"
PATCHES=()
while IFS= read -r p; do PATCHES+=("$DIR/$p"); done < <(json "
for c in d['commits']:
    print(c['patch'])")

section() { printf '\n######## %s\n' "$*"; }
scrub() { sed -e "s|$WORK|<scratch>|g" -e "s|$REPO|<heads>|g" -e "s|$DIR/||g"; }
indent() { scrub | sed 's/^/    /'; }

## clone NAME all|none: a shared clone at the base, with the patches or without
clone() {
    local name="$1" p
    git clone -q --shared --no-checkout "$REPO" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$BASE" || exit 1
    if [ "$2" = all ]; then
        for p in "${PATCHES[@]}"; do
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
run_harness() { # run_harness CLONE HARNESS
    bash "$DIR/harnesses/sandbox.sh" "$WORK/$1" "$2" 2>&1 | grep -v '^gpg:\|^Primary key fingerprint\|^ *There is no indication' | indent
    return "${PIPESTATUS[0]}"
}

HARNESSES=(
    h01_manifest.sh h02_parse_eval.sh h03_kexec_boot_eval.sh h04_force_boot_pcr4.sh
    h05_restricted_iso.sh h06_restricted_edit.sh h07_root_hashes.sh h08_mount_boot.sh
)

section "tools"
bash --version | head -1
busybox 2>&1 | head -1
gpg --version | head -1
git --version

section "patches"
clone after all
echo "${#PATCHES[@]} patches applied with git am on $(git -C "$WORK/after" rev-parse --short "$BASE")"
got="$(git -C "$WORK/after" rev-parse 'HEAD^{tree}')"
if [ "$got" = "$HEAD_TREE" ]; then echo "tree $got matches trees.json"; else
    echo "tree $got, trees.json has $HEAD_TREE"
    MISMATCHES=$((MISMATCHES + 1))
fi
emails="$(git -C "$WORK/after" log --format=%ae "$BASE..HEAD" | sort -u)"
trailers="$(git -C "$WORK/after" log --format=%B "$BASE..HEAD" | grep -ciE '^(Co-authored-by|Signed-off-by):')"
if [ "$emails" = "$AUTHOR_EMAIL" ] && [ "$trailers" -eq 0 ]; then
    echo "every commit has the one author and no Co-authored-by or Signed-off-by trailer"
else
    echo "authors '$emails', trailers $trailers"
    MISMATCHES=$((MISMATCHES + 1))
fi

section "shell syntax after each patch"
## bash must parse every changed script. dash and BusyBox ash must still parse
## every script that they parsed on the base commit.
clone each none
n=0
bad=0
for p in "${PATCHES[@]}"; do
    git -C "$WORK/each" "${GIT_ID[@]}" am -q "$p" || { echo "cannot apply $p"; exit 1; }
    n=$((n + 1))
    status=ok
    for f in $(git -C "$WORK/each" diff --name-only HEAD~1 HEAD); do
        bash -n "$WORK/each/$f" || status="bash does not parse $f"
        for sh in "dash -n" "busybox ash -n"; do
            if git -C "$WORK/each" show "$BASE:$f" | $sh /dev/stdin 2>/dev/null && ! $sh "$WORK/each/$f" 2>/dev/null; then
                status="$sh no longer parses $f"
            fi
        done
    done
    printf '    commit %d of %d: %s\n' "$n" "${#PATCHES[@]}" "$status"
    [ "$status" = ok ] || bad=1
done
if [ "$bad" -eq 0 ]; then echo ">>> syntax: as expected"; else echo ">>> syntax: failed"; MISMATCHES=$((MISMATCHES + 1)); fi

clone before none
for h in "${HARNESSES[@]}"; do
    section "$h on the base commit (the problem must show)"
    expect fail "$h before" run_harness before "$h"
    section "$h on the patched tree (the problem must be gone)"
    expect pass "$h after" run_harness after "$h"
done

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then
    echo "all checks behaved as expected: every harness fails before and passes after"
else
    echo "$MISMATCHES check(s) did not behave as expected"
fi
[ "$MISMATCHES" -eq 0 ]
