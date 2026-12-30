#!/bin/bash
# Checks the patch series in this directory against fresh clones of the three repositories.
#
# For every repository it applies the series in order with `git am` and checks, per commit,
# that the tree is the recorded one (series.txt, trees.json), that the build adds no
# warning, that `cargo fmt --check` is clean and that all tests pass. For every tests patch
# it also applies that patch alone on the tree before its fix and expects `cargo test` to
# fail there. Scratch clones and build output are deleted on exit.
#
# Needs: git, bash, a Rust toolchain (RUSTUP_HOME/CARGO_HOME, default ../rt next to this
# directory or the cargo already in PATH), libdrm headers, and for qubes-virtgpu-host the
# virglrenderer sources at the commit its submodule names (VIRGLRENDERER_ROOT).
# REPOS must hold read-only clones of the three upstream repositories.
# shellcheck disable=SC2015
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
RT=${RT:-$HERE/../rt}
REPOS=${REPOS:-$HERE/../repos}
WORK=$(mktemp -d "${TMPDIR:-/tmp}/verify-series.XXXXXX")
# Build scripts such as rustix's leave probe files in TMPDIR, so give them a scratch one.
mkdir -p "$WORK/tmp" && export TMPDIR=$WORK/tmp
MIN_FREE_GIB=${MIN_FREE_GIB:-15}

if ! command -v cargo >/dev/null 2>&1; then
    export RUSTUP_HOME=${RUSTUP_HOME:-$RT/rustup} CARGO_HOME=${CARGO_HOME:-$RT/cargo}
    export PATH=$CARGO_HOME/bin:$PATH
fi
export VIRGLRENDERER_ROOT=${VIRGLRENDERER_ROOT:-$RT/virgl}
export GIT_AUTHOR_NAME=faycalbaklouti GIT_COMMITTER_NAME=faycalbaklouti
export GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL

cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT

fails=0
pass() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
free_gib() { df -BG --output=avail / | tail -1 | tr -dc '0-9'; }

echo "== start: $(date -u +%FT%TZ), free on / and /tmp: $(free_gib) GiB"
echo "== $(cargo --version), $(git --version)"

# Name, upstream directory, base commit, cargo packages
repo_info() {
    case $1 in
        vhost)   NAME=qubes-vhost-frontend;        BASE=7f6c41f; PKGS=();;
        virtgpu) NAME=qubes-virtgpu-host;          BASE=a1c072b; PKGS=(-p qubes-virtgpu-host -p wl-secproxy);;
        wlproxy) NAME=qubes-wl-cross-domain-proxy; BASE=8824e1e; PKGS=();;
    esac
}

warnings() { cargo check "${PKGS[@]}" --all-targets 2>&1 | grep -c '^warning'; }
fmt_clean() { ! cargo fmt --all -- --check 2>&1 | grep -qv '^Warning:'; }
run_tests() { cargo test "${PKGS[@]}" 2>&1; }

for repo in vhost virtgpu wlproxy; do
    repo_info "$repo"
    echo
    echo "=================== $NAME @ $BASE"
    export CARGO_TARGET_DIR=$WORK/target-$repo
    dir=$WORK/$repo
    git clone -q --shared --no-checkout "$REPOS/$NAME" "$dir" || { fail "$NAME: clone"; continue; }
    cd "$dir" || continue
    git checkout -q -b series "$BASE"
    base_tree=$(git rev-parse "HEAD^{tree}")
    if grep -q "\"base_tree\": \"$base_tree\"" "$HERE/trees.json"; then
        pass "$NAME: base tree $base_tree matches trees.json"
    else
        fail "$NAME: base tree $base_tree is not the recorded one"
    fi

    base_warn=$(warnings)
    echo "-- warnings on base: $base_warn"
    run_tests > "$WORK/base-test.log"; echo "-- tests on base: $(grep -h 'test result' "$WORK/base-test.log" | sed 's/finished.*//' | tr '\n' ' ')"
    pre=$BASE

    while IFS='|' read -r -u 3 r patch kind tree; do
        [ "$r" = "$repo" ] || continue
        echo
        echo "---- $patch ($kind)"
        if [ "$kind" = tests ]; then
            # The tests must fail on the tree before the fix they belong to.
            git checkout -q -b before "$pre"
            if git am -q "$HERE/$patch" 2>"$WORK/am.err"; then
                if cargo test "${PKGS[@]}" > "$WORK/before.log" 2>&1; then
                    fail "$patch: tests PASS before the fix"
                else
                    why=$(grep -m1 -E '^error(\[E[0-9]+\])?:|panicked at|FAILED' "$WORK/before.log")
                    pass "$patch: tests fail before the fix ($why)"
                fi
            else
                fail "$patch: does not apply before the fix: $(head -3 "$WORK/am.err")"
                git am --abort 2>/dev/null
            fi
            git checkout -q -f series
            git branch -q -D before
        else
            pre=$(git rev-parse HEAD)
        fi

        if ! git am -q "$HERE/$patch" 2>"$WORK/am.err"; then
            fail "$patch: git am failed: $(head -3 "$WORK/am.err")"
            git am --abort 2>/dev/null
            break
        fi
        got=$(git rev-parse "HEAD^{tree}")
        [ "$got" = "$tree" ] && pass "$patch: tree $got as recorded" || fail "$patch: tree $got, recorded $tree"
        author=$(git log -1 --format='%an <%ae>|%cn <%ce>')
        want='faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>'
        [ "$author" = "$want|$want" ] && pass "$patch: author and committer" || fail "$patch: identity $author"
        if git log -1 --format=%B | grep -qiE '^(Co-authored-by|Signed-off-by):'; then
            fail "$patch: has a Co-authored-by or Signed-off-by trailer"
        fi

        if [ "$patch" = 04a-virtgpu-start-script-ulimit-n.patch ]; then
            bash -n xxx-start-virtgpu && pass "$patch: bash -n" || fail "$patch: bash -n"
            new=$(shellcheck xxx-start-virtgpu | grep -c '^In ')
            old=$(git show "HEAD~1:xxx-start-virtgpu" | shellcheck - | grep -c '^In ')
            [ "$new" -le "$old" ] && pass "$patch: shellcheck findings $old -> $new" || fail "$patch: shellcheck findings $old -> $new"
        fi

        w=$(warnings)
        [ "$w" -le "$base_warn" ] && pass "$patch: build warnings $base_warn -> $w" || fail "$patch: build warnings $base_warn -> $w"
        fmt_clean && pass "$patch: cargo fmt --check" || fail "$patch: cargo fmt --check"
        if run_tests > "$WORK/test.log"; then
            pass "$patch: cargo test: $(grep -h 'test result' "$WORK/test.log" | grep -v ' 0 passed' | sed 's/; finished.*//' | tr '\n' ' ')"
        else
            fail "$patch: cargo test"; tail -20 "$WORK/test.log"
        fi
    done 3< <(grep -v '^#' "$HERE/series.txt")

    final=$(git rev-parse "HEAD^{tree}")
    grep -q "\"head_tree\": \"$final\"" "$HERE/trees.json" && pass "$NAME: final tree $final" || fail "$NAME: final tree $final"
    echo "-- $(git diff --shortstat "$BASE")"
    cd "$WORK" || exit 1
    rm -rf "$dir" "$CARGO_TARGET_DIR"
done

cleanup
echo
echo "== end: $(date -u +%FT%TZ), free on / and /tmp: $(free_gib) GiB, scratch directory removed: $([ -e "$WORK" ] && echo no || echo yes)"
[ "$(free_gib)" -ge "$MIN_FREE_GIB" ] || fail "less than $MIN_FREE_GIB GiB free"
if [ "$fails" -eq 0 ]; then echo "RESULT: all checks passed"; else echo "RESULT: $fails check(s) FAILED"; fi
exit "$fails"
