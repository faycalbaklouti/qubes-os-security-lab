#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding clones of the five repositories> bash verify.sh > verification.log 2>&1
# No network access is needed. The tests replace sudo, lsof, curl, qvm-run,
# systemctl and the GitHub library with stand-ins, so nothing is killed,
# unmounted, installed or sent anywhere.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "REPOS_DIR must name a directory holding the clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 shellcheck openssl xxd bunzip2 mkfifo; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done
python3 -c 'import pytest, debian.deb822' 2> /dev/null \
    || die "python3 needs pytest and python-debian"

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
export HOME="$SCR/home"
mkdir -p "$HOME"

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(qubes-builderv2 qubes-builderv2-github qubes-rpm-oxide
       qubes-app-yubikey qubes-app-thunderbird)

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
echo "shellcheck: $(shellcheck --version | sed -n 's/^version: //p')"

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

# Tests of qubes-builderv2-github import the builder's qubesbuilder package.
BUILDER=$SCR/qubes-builderv2
PYTHONPATH=$BUILDER python3 -c 'import qubesbuilder.common' 2> /dev/null \
    || die "python3 cannot import qubesbuilder (needs click, pyyaml, jinja2, ...)"

run_test() { # repo dir test-files test-expression ; output goes to $SCR/run.out
    local repo=$1 dir=$2 files=$3 expr=$4
    case "$repo" in
    qubes-builderv2)
        (cd "$dir" && python3 -m pytest -q -p no:cacheprovider "$files" -k "$expr") ;;
    qubes-builderv2-github)
        (cd "$SCR" && TREE="$dir" BUILDER="$BUILDER" python3 -m pytest -q -p no:cacheprovider \
            "$OUT/harnesses/$files" -k "$expr") ;;
    *)
        (cd "$SCR" && TREE="$dir" python3 -m pytest -q -p no:cacheprovider \
            "$OUT/harnesses/$files" -k "$expr") ;;
    esac > "$SCR/run.out" 2>&1
}

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# repo|fix subject|test files copied onto the base for arm A (upstream suite)|test file|test expression
CASES=(
"qubes-builderv2|template: kill the first process holding a mount open|tests/test_scripts.py|tests/test_scripts.py|test_umount_kill_kills_single_process"
"qubes-builderv2|template: leave sibling mounts alone in umount-kill|tests/test_scripts.py|tests/test_scripts.py|test_umount_kill_ignores_sibling_mount_points"
"qubes-builderv2|debian: keep the last entry of series.conf without a newline|tests/test_scripts.py|tests/test_scripts.py|test_debian_quilt_keeps_last_line_without_newline"
"qubes-builderv2|fetch: uncompress bzip2 files in download-file|tests/test_scripts.py|tests/test_scripts.py|test_download_file_uncompress_bzip2"
"qubes-builderv2-github|notify_issues: close only qubes-issues tickets||test_builderv2_github.py|test_foreign_repository_references_close_nothing"
"qubes-builderv2-github|github-command: pass --final to the ISO build||test_builderv2_github.py|test_build_iso_passes_final_flag"
"qubes-rpm-oxide|Make qubes-rpm-oxide architecture-specific||test_rpm_oxide_debian_control.py|test_binary_package"
"qubes-app-yubikey|Do not pass the login password to the USB qube||test_yk_auth_stdin.py|test_"
"qubes-app-thunderbird|Remove the attachment directory when the host is terminated||test_attachment_host_sigterm.py|test_sigterm_removes_staging_directory"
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

    wt=$SCR/wt-a
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    if [ -n "$tfiles" ]; then
        # shellcheck disable=SC2086
        git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    fi
    run_test "$repo" "$wt" "$tfile" "$texpr"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        fail "$repo: '$subject': test passes on the base"
    elif [ "$rc" -eq 1 ]; then
        ok "$repo: '$subject': test fails on the base"
    else
        tail -n 20 "$SCR/run.out"; die "$repo: '$subject': pytest exit code $rc on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c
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
            die "$repo: '$subject': pytest exit code $rc with the fix reverted"
        fi
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 4. Normal use: these tests pass on the base and on the patched tree.
# repo|test files copied onto the base|test file|test expression
KEEP=(
"qubes-builderv2|tests/test_scripts.py|tests/test_scripts.py|test_umount_kill_trailing_slash_keeps_mount"
"qubes-builderv2-github||test_builderv2_github.py|test_qubes_issues_references_still_close"
"qubes-app-thunderbird||test_attachment_host_sigterm.py|test_normal_run_still_replies_and_cleans_up"
)

for c in "${KEEP[@]}"; do
    IFS='|' read -r repo tfiles tfile texpr <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    head=$(git -C "$d" rev-parse HEAD)
    for arm in base patched; do
        if [ "$arm" = base ]; then
            wt=$SCR/wt-k
            git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
            if [ -n "$tfiles" ]; then
                # shellcheck disable=SC2086
                git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
            fi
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

# 5. Every new test passes on the patched tree.
ALL=(
"qubes-builderv2|tests/test_scripts.py|umount_kill or debian_quilt or download_file"
"qubes-builderv2-github|test_builderv2_github.py|test_"
"qubes-rpm-oxide|test_rpm_oxide_debian_control.py|test_"
"qubes-app-yubikey|test_yk_auth_stdin.py|test_"
"qubes-app-thunderbird|test_attachment_host_sigterm.py|test_"
)
for c in "${ALL[@]}"; do
    IFS='|' read -r repo tfile texpr <<< "$c"
    if run_test "$repo" "$SCR/$repo" "$tfile" "$texpr"; then
        ok "$repo: all new tests pass on the patched tree ($(grep -Eo '[0-9]+ passed' "$SCR/run.out"))"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: new tests fail on the patched tree"
    fi
done

# 6. Syntax and lint of the changed files: no new shellcheck findings.
sc_count() { # dir file...
    local dir=$1; shift
    (cd "$dir" && shellcheck -x -e SC1117 -f gcc "$@" 2> /dev/null | wc -l)
}
check_shell() { # repo file...
    local repo=$1; shift
    local d=$SCR/$repo base
    base=$(tjson "$repo" base)
    git -C "$d" worktree add -q --detach "$SCR/wt-l" "$base" || die "worktree for $repo"
    local before after
    before=$(sc_count "$SCR/wt-l" "$@")
    after=$(sc_count "$d" "$@")
    git -C "$d" worktree remove --force "$SCR/wt-l"
    for f in "$@"; do
        head -n 1 "$d/$f" | grep -q bash || continue
        bash -n "$d/$f" || fail "$repo: bash -n $f"
    done
    if [ "$after" -le "$before" ]; then
        ok "$repo: shellcheck findings $before on the base, $after patched"
    else
        fail "$repo: shellcheck findings rose from $before to $after"
    fi
}
check_shell qubes-builderv2 qubesbuilder/plugins/template/scripts/umount-kill \
    qubesbuilder/plugins/source_deb/scripts/debian-quilt \
    qubesbuilder/plugins/fetch/scripts/download-file
check_shell qubes-app-yubikey bin/yk-auth
python3 -m py_compile "$SCR/qubes-builderv2-github/githubbuilder/notify_issues.py" \
    "$SCR/qubes-builderv2-github/github-command.py" \
    "$SCR/qubes-app-thunderbird/native/qubes-attachment-host" \
    && ok "changed Python files compile" || fail "changed Python files do not compile"

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
