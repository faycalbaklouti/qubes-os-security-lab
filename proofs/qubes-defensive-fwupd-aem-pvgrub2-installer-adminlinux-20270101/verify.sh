#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. The whole report goes to stdout and stderr:
#   REPOS_DIR=<dir with clones of the two repositories> bash verify.sh > verification.log 2>&1
# REPOS_DIR has no default and is never changed.
# Two unpatched dependencies of the tests are cloned from GitHub into DEPS_DIR
# (default: a directory below $TMPDIR) when they are not there yet.
# Exit status: 0 all checks passed, 1 a check failed, 2 the setup failed.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "set REPOS_DIR to a directory with repository clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 gcc shellcheck patch black; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done
python3 -m pytest --version > /dev/null 2>&1 || die "missing Python module: pytest"
python3 -m pylint --version > /dev/null 2>&1 || die "missing Python module: pylint"

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
DEPS_DIR="${DEPS_DIR:-${TMPDIR:-/tmp}/bundle-verify-deps}"
mkdir -p "$DEPS_DIR" || die "cannot create DEPS_DIR"

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(qubes-antievilmaid qubes-core-admin-linux)

tjson() { # repo field
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"] == "QubesOS/" + repo:
        value = entry[field]
        print("\n".join(p["file"] for p in value) if field == "patches" else value)
        break
else:
    sys.exit(1)
PY
}

# Pinned dependencies of the tests (not patched).
LINUX_UTILS_SHA=fc2391371f38e23cd996822fb6950a18a0a311db
ADMIN_CLIENT_SHA=e25f8150ed9631953c43d79fd1939bcd8ce3d510

checkout_dep() { # name sha
    local src="$DEPS_DIR/$1"
    if [ ! -d "$src/.git" ]; then
        git clone -q --no-checkout "https://github.com/QubesOS/$1.git" "$src" \
            || die "cannot clone $1"
    fi
    git -C "$src" cat-file -e "$2^{commit}" 2> /dev/null \
        || git -C "$src" fetch -q origin "$2" \
        || die "cannot fetch $1 at $2"
    git clone -q --no-checkout --shared "$src" "$SCR/$1" || die "clone $1"
    git -C "$SCR/$1" checkout -q --detach "$2" || die "checkout $1"
}
checkout_dep qubes-linux-utils "$LINUX_UTILS_SHA"
checkout_dep qubes-core-admin-client "$ADMIN_CLIENT_SHA"
LINUX_UTILS=$SCR/qubes-linux-utils
ADMIN_CLIENT=$SCR/qubes-core-admin-client

echo "git: $(git --version)"
echo "python: $(python3 --version)"
echo "pytest: $(python3 -m pytest --version 2>&1 | head -n 1)"
echo "gcc: $(gcc --version | head -n 1)"
echo "shellcheck: $(shellcheck --version | sed -n 2p)"
echo "black: $(black --version | head -n 1)"
echo "qubes-linux-utils: $LINUX_UTILS_SHA"
echo "qubes-core-admin-client: $ADMIN_CLIENT_SHA"

# 1. Rebuild each tree from its patch series and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    patches=()
    while read -r f; do patches+=( "$OUT/$f" ); done < <(tjson "$r" patches)
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date \
            "${patches[@]}" > "$SCR/am.out" 2>&1; then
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
    bad=0
    i=0
    while read -r f; do
        i=$((i + 1))
        want=$(python3 -c '
import json, sys
for e in json.load(open(sys.argv[1]))["repositories"]:
    if e["repo"] == "QubesOS/" + sys.argv[2]:
        print([p["sha256"] for p in e["patches"]][int(sys.argv[3]) - 1])
' "$OUT/trees.json" "$r" "$i")
        have=$(sha256sum "$OUT/$f" | cut -d' ' -f1)
        [ "$want" = "$have" ] || bad=$((bad + 1))
    done < <(tjson "$r" patches)
    if [ "$bad" -eq 0 ]; then
        ok "$r: every patch file matches its recorded checksum"
    else
        fail "$r: $bad patch files differ from the checksums in trees.json"
    fi
    fpdir=$SCR/fp-$r
    git -C "$SCR/$r" format-patch -q --no-signature --zero-commit -o "$fpdir" "$base..HEAD"
    if diff -r "$fpdir" "$OUT/patches/$r" > /dev/null; then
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

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# Exit status of run_test: 0 the check passes, 1 it fails, 2 or more it could
# not run (compile or setup error, pytest internal error): that ends the script.
run_test() { # repo dir test-id ; output goes to $SCR/run.out
    local repo=$1 dir=$2 id=$3
    case "$id" in
    *.sh)
        TREE="$dir" bash "$OUT/harnesses/$id" ;;
    *)
        (cd "$dir" && PYTHONPATH="$ADMIN_CLIENT" python3 -m pytest -q -p no:cacheprovider "$id") ;;
    esac > "$SCR/run.out" 2>&1
}

# repo|subject of the fix commit|test files copied onto the base for arm A|test id
CASES=(
"qubes-antievilmaid|Check every rd.lvm.lv volume in check-mount-devs||aem_check_mount_devs.sh"
"qubes-core-admin-linux|vmupdate: compare required package versions as numbers|vmupdate/tests/test_package_manager.py|vmupdate/tests/test_package_manager.py"
"qubes-core-admin-linux|dom0-updates: check initgroups() in qfile-dom0-unpacker||unpacker_creds.sh"
)

for c in "${CASES[@]}"; do
    IFS='|' read -r repo subject tfiles tid <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)

    rc=0; run_test "$repo" "$d" "$tid" || rc=$?
    if [ "$rc" -ge 2 ]; then tail -n 20 "$SCR/run.out"; die "$repo: '$subject' ($tid): check could not run with the fix (rc=$rc)"; fi
    if [ "$rc" -eq 0 ]; then
        ok "$repo: '$subject' ($tid): check passes with the fix"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: '$subject' ($tid): check fails with the fix"
    fi

    wt=$SCR/wt-a
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    if [ -n "$tfiles" ]; then
        # shellcheck disable=SC2086
        git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    fi
    rc=0; run_test "$repo" "$wt" "$tid" || rc=$?
    if [ "$rc" -ge 2 ]; then tail -n 20 "$SCR/run.out"; die "$repo: '$subject' ($tid): check could not run on the base (rc=$rc)"; fi
    if [ "$rc" -eq 1 ]; then
        ok "$repo: '$subject' ($tid): check fails on the base"
    else
        fail "$repo: '$subject' ($tid): check passes on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: '$subject' ($tid): cannot revert the fix"
    else
        rc=0; run_test "$repo" "$wt" "$tid" || rc=$?
        if [ "$rc" -ge 2 ]; then tail -n 20 "$SCR/run.out"; die "$repo: '$subject' ($tid): check could not run with the fix reverted (rc=$rc)"; fi
        if [ "$rc" -eq 1 ]; then
            ok "$repo: '$subject' ($tid): check fails with the fix reverted"
        else
            fail "$repo: '$subject' ($tid): check passes with the fix reverted"
        fi
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 4. The upstream test suite of qubes-core-admin-linux: no regression and only
# the 4 new tests for install_requirements added.
suite_counts() { # dir ; prints "<passed> <failed>"
    (cd "$1" && PYTHONPATH="$ADMIN_CLIENT" python3 -m pytest -q -p no:cacheprovider vmupdate/tests) > "$SCR/suite.out" 2>&1
    local passed failed
    passed=$(grep -oE '[0-9]+ passed' "$SCR/suite.out" | cut -d' ' -f1)
    failed=$(grep -oE '[0-9]+ failed' "$SCR/suite.out" | cut -d' ' -f1)
    echo "${passed:-0} ${failed:-0}"
}
r=qubes-core-admin-linux
d=$SCR/$r
git -C "$d" worktree add -q --detach "$SCR/wt-s" "$(tjson "$r" base)" || die "worktree for $r"
read -r bp bf <<< "$(suite_counts "$SCR/wt-s")"
git -C "$d" worktree remove --force "$SCR/wt-s"
read -r ap af <<< "$(suite_counts "$d")"
echo "$r: vmupdate/tests base: $bp passed, $bf failed; patched: $ap passed, $af failed"
if [ "$bf" -eq 0 ] && [ "$af" -eq 0 ] && [ $((ap - bp)) -eq 4 ]; then
    ok "$r: upstream suite passes on the base and the patched tree, 4 tests added"
else
    fail "$r: upstream suite regressed or gained an unexpected number of tests"
fi

# 5. Lint and build checks as the repositories run them.
if (cd "$SCR/qubes-antievilmaid/sbin" && shellcheck -s bash ./* ../etc/anti-evil-maid.conf) \
        && (cd "$SCR/qubes-antievilmaid/90anti-evil-maid" \
            && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*) > "$SCR/lint.out" 2>&1; then
    ok "qubes-antievilmaid: the shellcheck commands of its CI exit 0"
else
    tail -n 20 "$SCR/lint.out"; fail "qubes-antievilmaid: shellcheck reports messages"
fi
if (cd "$SCR/qubes-core-admin-linux" && black -l80 --check vmupdate \
        && PYTHONPATH="$ADMIN_CLIENT" python3 -m pylint vmupdate) > "$SCR/lint.out" 2>&1; then
    ok "qubes-core-admin-linux: black -l80 and pylint on vmupdate exit 0"
else
    tail -n 20 "$SCR/lint.out"; fail "qubes-core-admin-linux: black or pylint reports messages"
fi
mkdir -p "$SCR/inc/qubes"
cp "$LINUX_UTILS/qrexec-lib/pure.h" "$SCR/inc/qubes/pure.h"
cp "$LINUX_UTILS/qrexec-lib/libqubes-rpc-filecopy.h" "$SCR/inc/"
if gcc -g -I"$SCR/inc" -Wall -Wextra -Werror -fPIC -c \
        -o "$SCR/unpacker.o" "$SCR/qubes-core-admin-linux/dom0-updates/qfile-dom0-unpacker.c" \
        > "$SCR/cc.out" 2>&1; then
    ok "qubes-core-admin-linux: qfile-dom0-unpacker.c compiles with -Wall -Wextra -Werror"
else
    tail -n 20 "$SCR/cc.out"; fail "qubes-core-admin-linux: qfile-dom0-unpacker.c does not compile"
fi

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
