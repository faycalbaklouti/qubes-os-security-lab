#!/bin/bash
# Checks the patch series of this directory.
#
# For every repository the script clones the recorded base commit, applies the
# patches with git am and compares every tree with trees.json. The trees of
# linux-next are checked without a checkout, because only a few of its files
# are present. Then it runs the checks of every fix twice: on the base tree,
# where exactly the checks listed in harnesses/<repo>/expected-base-failures.txt
# must fail, and on the patched tree, where everything must pass. The Rust
# crates also get rustfmt and clippy comparisons between base and patched tree.
#
# Settings (environment):
#   QUBES_REPOS_DIR  clones of qubes-core-agent-linux, qubes-virtgpu-host (with
#                    its virglrenderer submodule), qubes-wl-cross-domain-proxy
#                    and linux-next at their base commits (default: the
#                    work directory next to this one, where virglrenderer is a
#                    clone of its own). The linux-next clone needs the blobs
#                    of the changed files.
# Needs git, jq, cargo, gcc with the sanitizers, meson, ninja, python3, dash,
# ShellCheck, sfdisk, unshare and the libdrm, libepoxy, gbm and X11 development
# files, and network access for the crates. It changes nothing outside its temp
# dir, which it removes at the end.

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:-$(cd "$OUT/.." && pwd)/work}"
export TMPDIR="${TMPDIR:-/tmp}"
export GIT_NO_LAZY_FETCH=1
RUN="$(mktemp -d "$TMPDIR/verify-patches.XXXXXX")"
trap 'rm -rf -- "$RUN"' EXIT

ID_NAME=faycalbaklouti
ID_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_AUTHOR_NAME=$ID_NAME GIT_AUTHOR_EMAIL=$ID_EMAIL
export GIT_COMMITTER_NAME=$ID_NAME GIT_COMMITTER_EMAIL=$ID_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

failures=0

git() {
    command git -c advice.detachedHead=false "$@"
}

result() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

tj() {
    jq -r "$@" "$OUT/trees.json"
}

field() {
    tj --arg r "$1" ".[] | select(.repo == \$r) | .$2"
}

src_of() {
    if [ -d "$REPOS_DIR/$1" ]; then
        echo "$REPOS_DIR/$1"
    else
        echo "$REPOS_DIR/qubes-virtgpu-host/$1"
    fi
}

echo "git: $(git --version)"
echo "cargo: $(cargo --version)"
echo "rustc: $(rustc --version)"
echo "gcc: $(gcc --version | head -n 1)"
echo "meson: $(meson --version)"
echo "shellcheck: $(shellcheck --version | sed -n 2p)"
echo "sfdisk: $(sfdisk --version)"
echo "dash: $(dpkg-query -W -f='${Package} ${Version}' dash 2> /dev/null)"
echo "jq: $(jq --version)"
echo

check_series_metadata() {   # REPO CLONE-DIR
    local repo=$1 head=$2 base bad=0 i total
    local -a commits
    base=$(field "$repo" base_commit)
    git -C "$head" rev-list --reverse "$base..HEAD" > "$RUN/commits-$repo.txt"
    mapfile -t commits < "$RUN/commits-$repo.txt"
    total=$(field "$repo" commits | jq length)
    [ "${#commits[@]}" = "$total" ]
    result "$?" "$repo: the series has ${#commits[@]} commits as recorded"
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "$(git -C "$head" rev-parse "${commits[$i]}^{tree}")" = \
          "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].tree")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: every commit has the recorded tree"
    bad=0
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "${commits[$i]}" = "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].commit")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: every commit has the recorded commit hash"
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" head_tree)" ]
    result "$?" "$repo: the patched tree matches the recorded head tree"
    [ "$(git -C "$head" log --format='%an <%ae>|%cn <%ce>' "$base..HEAD" | sort -u)" = \
      "$ID_NAME <$ID_EMAIL>|$ID_NAME <$ID_EMAIL>" ]
    result "$?" "$repo: author and committer of every commit are $ID_NAME"
    [ "$(git -C "$head" log --format=%B "$base..HEAD" | grep -ciE 'co-authored-by|signed-off-by')" = 0 ]
    result "$?" "$repo: no Co-authored-by or Signed-off-by trailer"
    [ "$(git -C "$head" log --format=%s "$base..HEAD" | grep -v '^tests: ' | grep -c '.\{73,\}')" = 0 ]
    result "$?" "$repo: no subject is longer than 72 characters"
}

setup_repo() {   # REPO
    local repo=$1 head base i
    local -a commits reversed=()
    head="$RUN/head-$repo"
    base=$(field "$repo" base_commit)
    git clone -q --no-hardlinks "$(src_of "$repo")" "$head" || return 1
    git -C "$head" checkout -q "$base" || return 1
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" base_tree)" ]
    result "$?" "$repo: the base commit has the recorded tree"

    git -C "$head" am -q --committer-date-is-author-date "$OUT"/patches/"$repo"/*.patch
    result "$?" "$repo: the patches apply to the base commit"
    check_series_metadata "$repo" "$head"

    mapfile -t commits < "$RUN/commits-$repo.txt"
    for ((i = ${#commits[@]} - 1; i >= 0; i--)); do
        reversed+=("${commits[$i]}")
    done
    git -C "$head" revert --no-commit "${reversed[@]}" > /dev/null 2>&1
    git -C "$head" diff --quiet "$base" --
    result "$?" "$repo: reverting the whole series restores the base tree"
    git -C "$head" revert --quit > /dev/null 2>&1
    git -C "$head" reset -q --hard HEAD

    git clone -q "$head" "$RUN/base-$repo" || return 1
    git -C "$RUN/base-$repo" checkout -q "$base"
    git clone -q "$head" "$RUN/pre-$repo" || return 1
    local -a fixes=()
    for ((i = ${#commits[@]} - 1; i >= 0; i--)); do
        [ "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].kind")" = fix ] && fixes+=("${commits[$i]}")
    done
    git -C "$RUN/pre-$repo" revert --no-commit "${fixes[@]}" > /dev/null 2>&1
    result "$?" "$repo: the ${#fixes[@]} fix commits revert cleanly and leave the tests"
}

setup_linux_next() {
    local repo=linux-next src base idx tree i total bad=0 authors
    src=$(src_of "$repo")
    base=$(field "$repo" base_commit)
    idx="$RUN/linux-next.index"
    export GIT_INDEX_FILE=$idx
    git -C "$src" read-tree "$base"
    [ "$(git -C "$src" write-tree --missing-ok)" = "$(field "$repo" base_tree)" ]
    result "$?" "$repo: the base commit has the recorded tree"
    total=$(field "$repo" commits | jq length)
    for ((i = 0; i < total; i++)); do
        git -C "$src" apply --cached "$OUT/patches/$repo/$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].patch")" || bad=$((bad + 1))
        tree=$(git -C "$src" write-tree --missing-ok)
        [ "$tree" = "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].tree")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: the $total patches apply and every step has the recorded tree"
    [ "$tree" = "$(field "$repo" head_tree)" ]
    result "$?" "$repo: the patched tree matches the recorded head tree"
    unset GIT_INDEX_FILE
    authors=$(grep -h '^From: ' "$OUT"/patches/"$repo"/*.patch | sort -u)
    [ "$authors" = "From: $ID_NAME <$ID_EMAIL>" ]
    result "$?" "$repo: every patch has the author $ID_NAME"
    [ "$(cat "$OUT"/patches/"$repo"/*.patch | grep -ciE '^(co-authored-by|signed-off-by):')" = 0 ]
    result "$?" "$repo: no Co-authored-by or Signed-off-by trailer"
}

for repo in qubes-core-agent-linux virglrenderer qubes-virtgpu-host qubes-wl-cross-domain-proxy; do
    setup_repo "$repo"
done
setup_linux_next
echo

# Writes the lines that begin with FAIL, sorted, of a log.
failed_checks() {
    grep '^FAIL' "$1" | sort
}

# The checks of a harness must fail exactly as listed on the base tree and not
# at all on the patched tree.
compare_harness() {   # LABEL BASE-LOG HEAD-LOG HEAD-RC EXPECTED
    local label=$1 base_log=$2 head_log=$3 head_rc=$4 expected=$5
    failed_checks "$base_log" > "$RUN/base-fails.txt"
    sort "$expected" > "$RUN/expected-fails.txt"
    cmp -s "$RUN/base-fails.txt" "$RUN/expected-fails.txt"
    result "$?" "$label (base): exactly the expected checks fail ($(wc -l < "$RUN/expected-fails.txt"))"
    sed 's/^/    base: /' "$RUN/base-fails.txt"
    [ "$head_rc" = 0 ] && ! grep -q '^FAIL' "$head_log"
    result "$?" "$label (patched): every check passes"
}

echo "== qubes-core-agent-linux (qubes-rpc/resize-rootfs)"
RR=qubes-rpc/resize-rootfs
H="$OUT/harnesses/qubes-core-agent-linux"
bash "$H/test-resize-rootfs.sh" "$RUN/base-qubes-core-agent-linux/$RR" > "$RUN/resize-base.log" 2>&1
bash "$H/test-resize-rootfs.sh" "$RUN/head-qubes-core-agent-linux/$RR" > "$RUN/resize-head.log" 2>&1
rc=$?
grep -E '^(PASS|FAIL)' "$RUN/resize-head.log" | sed 's/^/    /'
compare_harness "resize-rootfs" "$RUN/resize-base.log" "$RUN/resize-head.log" "$rc" "$H/expected-base-failures.txt"
for arm in base head; do
    dash -n "$RUN/$arm-qubes-core-agent-linux/$RR" && bash -n "$RUN/$arm-qubes-core-agent-linux/$RR"
    result "$?" "resize-rootfs ($arm): the script has valid sh syntax"
    (cd "$RUN/$arm-qubes-core-agent-linux" && shellcheck -e SC1117 "$RR") > "$RUN/shellcheck-$arm.log" 2>&1
    echo "    shellcheck ($arm): $(grep -c '^In ' "$RUN/shellcheck-$arm.log") findings"
done
[ "$(grep -c '^In ' "$RUN/shellcheck-head.log")" -le "$(grep -c '^In ' "$RUN/shellcheck-base.log")" ]
result "$?" "resize-rootfs: shellcheck with the CI options finds nothing new"
shellcheck "$H/test-resize-rootfs.sh"
result "$?" "the resize-rootfs harness passes shellcheck"
echo

echo "== virglrenderer (drm_context.c and the amdgpu and i915 hooks)"
H="$OUT/harnesses/virglrenderer"
bash "$H/build-and-run.sh" "$RUN/base-virglrenderer" "$RUN/vr-base-build" > "$RUN/vr-base.log" 2>&1
bash "$H/build-and-run.sh" "$RUN/head-virglrenderer" "$RUN/vr-head-build" > "$RUN/vr-head.log" 2>&1
rc=$?
grep -h '^virglrenderer builds' "$RUN/vr-base.log" "$RUN/vr-head.log" | sed 's/^/    /'
grep -E '^(PASS|FAIL)' "$RUN/vr-head.log" | sed 's/^/    /'
compare_harness "virglrenderer shmem hooks" "$RUN/vr-base.log" "$RUN/vr-head.log" "$rc" "$H/expected-base-failures.txt"
shellcheck "$H/build-and-run.sh"
result "$?" "the virglrenderer harness script passes shellcheck"
echo

failed_tests() {
    awk '/^test .* \.\.\. FAILED$/ { sub(/^test /, ""); sub(/ \.\.\. FAILED$/, ""); print }' "$1" | sort -u
}

# Writes "message @ file" for every clippy finding, without line numbers.
clippy_findings() {
    awk '
        /^(warning|error)(\[|:)/ { msg = $0; next }
        /^ *--> / && msg != "" {
            loc = $2; sub(/:[0-9]+:[0-9]+$/, "", loc)
            if (msg !~ /generated|could not compile|build failed/) print msg " @ " loc
            msg = ""
        }' "$1" | sort
}

# REPO TEST-COMMAND CLIPPY-COMMAND FMT-COMMAND, run in a clone of the repo
check_crates() {
    local repo=$1 test_cmd=$2 clippy_cmd=$3 fmt_cmd=$4 arm dir log rc
    local expected="$OUT/harnesses/$repo/expected-base-failures.txt"
    echo "== $repo (cargo)"
    for arm in head pre; do
        dir="$RUN/$arm-$repo"
        log="$RUN/test-$repo-$arm.log"
        (cd "$dir" && CARGO_TARGET_DIR="$RUN/target-$repo-$arm" bash -c "$test_cmd") > "$log" 2>&1
        rc=$?
        failed_tests "$log" > "$RUN/failed-$repo-$arm.txt"
        grep -E '^test result: ' "$log" | sed 's/^/    /'
        if [ "$arm" = head ]; then
            [ "$rc" = 0 ] && [ ! -s "$RUN/failed-$repo-head.txt" ]
            result "$?" "$repo: all tests pass on the patched tree"
        else
            sed 's/^/    fails without the fixes: /' "$RUN/failed-$repo-pre.txt"
            sort "$expected" > "$RUN/expected-$repo.txt"
            [ "$rc" != 0 ] && cmp -s "$RUN/failed-$repo-pre.txt" "$RUN/expected-$repo.txt"
            result "$?" "$repo: without the fixes exactly the expected tests fail ($(wc -l < "$RUN/failed-$repo-pre.txt"))"
        fi
    done
    local before after
    for arm in base head; do
        dir="$RUN/$arm-$repo"
        (cd "$dir" && CARGO_TARGET_DIR="$RUN/target-$repo-$arm-fmt" bash -c "$fmt_cmd") 2>&1 | grep -c '^Diff in' > "$RUN/fmt-$repo-$arm.count"
        (cd "$dir" && CARGO_TARGET_DIR="$RUN/target-$repo-$arm-clippy" bash -c "$clippy_cmd") > "$RUN/clippy-$repo-$arm.log" 2>&1
        clippy_findings "$RUN/clippy-$repo-$arm.log" > "$RUN/clippy-$repo-$arm.txt"
    done
    before=$(cat "$RUN/fmt-$repo-base.count")
    after=$(cat "$RUN/fmt-$repo-head.count")
    [ "$after" -le "$before" ]
    result "$?" "$repo: rustfmt differences $before -> $after, none added"
    comm -13 "$RUN/clippy-$repo-base.txt" "$RUN/clippy-$repo-head.txt" > "$RUN/clippy-$repo-new.txt"
    [ ! -s "$RUN/clippy-$repo-new.txt" ]
    result "$?" "$repo: clippy findings $(wc -l < "$RUN/clippy-$repo-base.txt") -> $(wc -l < "$RUN/clippy-$repo-head.txt"), none added"
    sed 's/^/    new clippy finding: /' "$RUN/clippy-$repo-new.txt"
    echo
}

check_crates qubes-virtgpu-host \
    "cargo test --locked --no-fail-fast -p wl-secproxy --lib" \
    "cargo clippy --all-targets --locked -p wl-secproxy" \
    "cargo fmt -p wl-secproxy -- --check"
check_crates qubes-wl-cross-domain-proxy \
    'cargo test --locked --no-fail-fast' \
    'cargo clippy --all-targets --locked' \
    'cargo fmt --all -- --check'

echo "== qubes-wl-cross-domain-proxy (qubes-wayland.sh)"
H="$OUT/harnesses/qubes-wl-cross-domain-proxy"
bash "$H/test-qubes-wayland.sh" "$RUN/base-qubes-wl-cross-domain-proxy/qubes-wayland.sh" > "$RUN/profile-base.log" 2>&1
bash "$H/test-qubes-wayland.sh" "$RUN/head-qubes-wl-cross-domain-proxy/qubes-wayland.sh" > "$RUN/profile-head.log" 2>&1
rc=$?
grep -E '^(PASS|FAIL)' "$RUN/profile-head.log" | sed 's/^/    /'
compare_harness "qubes-wayland.sh" "$RUN/profile-base.log" "$RUN/profile-head.log" "$rc" "$H/expected-base-failures-shell.txt"
PROFILE_BASE="$RUN/base-qubes-wl-cross-domain-proxy/qubes-wayland.sh"
PROFILE_HEAD="$RUN/head-qubes-wl-cross-domain-proxy/qubes-wayland.sh"
shellcheck -s sh "$PROFILE_BASE" 2> /dev/null | grep -q SC3028
result "$?" "qubes-wayland.sh (base): shellcheck reports that UID is undefined in POSIX sh"
dash -n "$PROFILE_HEAD" && shellcheck -s sh "$PROFILE_HEAD"
result "$?" "qubes-wayland.sh (patched): valid sh syntax and shellcheck clean"
shellcheck "$H/test-qubes-wayland.sh"
result "$?" "the qubes-wayland.sh harness passes shellcheck"
echo

echo "== linux-next (C harnesses of the changed functions)"
H="$OUT/harnesses/linux-next"
CFLAGS="-O2 -g -Wall -Wextra -Wno-sign-compare -Wno-unused-parameter -Werror \
 -fsanitize=address,undefined -fno-sanitize-recover=undefined"
export ASAN_OPTIONS=detect_leaks=1
export UBSAN_OPTIONS=print_stacktrace=0
LN_BASE=$(field linux-next base_commit)
LN_HEAD=$(field linux-next head_commit)
LN_SRC=$(src_of linux-next)
if git -C "$LN_SRC" cat-file -e "$LN_HEAD^{commit}" 2> /dev/null; then
    for v in pre post; do
        rev=$LN_BASE
        [ $v = post ] && rev=$LN_HEAD
        mkdir -p "$RUN/src/$v"
        python3 "$H/extract.py" "$LN_SRC" "$rev" "$RUN/src/$v"
        diff -r "$RUN/src/$v" "$H/src/$v" > /dev/null
        result "$?" "linux-next: the bundled sources in src/$v match the code at $rev"
    done
else
    echo "SKIP: no linux-next clone with $LN_HEAD, using the bundled sources only"
fi
# harness | text that the run on the old code must contain
CASES='
h1_queue_ctrl_sgs|the caller would wait_for_completion() forever
h2_dma_linear|FAIL: an allocation of size 0 fails
h2_dma_linear|FAIL: a free of size 0 does nothing
h2_dma_linear|FAIL: an allocation of a size that rounds up to 0 fails
h3_xenbus_disconnect|platform device not unregistered
'
for h in "$H"/harness/h*.c; do
    n=$(basename "$h" .c)
    for v in pre post; do
        def=
        [ $v = pre ] && def=-DPRE_FIX
        # shellcheck disable=SC2086
        gcc $CFLAGS $def -I"$H/shim" -I"$H/src/$v" -o "$RUN/$n.$v" "$h" 2> "$RUN/$n.$v.cc"
        result "$?" "linux-next: $n ($v) builds with 0 warnings"
        "$RUN/$n.$v" > "$RUN/$n.$v.log" 2>&1
        echo "$?" > "$RUN/$n.$v.rc"
    done
    [ "$(cat "$RUN/$n.pre.rc")" != 0 ]
    result "$?" "linux-next: $n (before the fix) fails"
    while IFS='|' read -r case_h text; do
        [ "$case_h" = "$n" ] || continue
        grep -qF "$text" "$RUN/$n.pre.log"
        result "$?" "linux-next: $n (before the fix) shows: $text"
    done <<< "$CASES"
    [ "$(cat "$RUN/$n.post.rc")" = 0 ] && ! grep -q 'FAIL' "$RUN/$n.post.log"
    result "$?" "linux-next: $n (after the fix) passes"
    sed 's/^/    /' "$RUN/$n.post.log"
done
echo

if [ "$failures" = 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
