#!/bin/bash
# Checks the patch series of this directory.
#
# For every repository the script clones the recorded base commit, applies the
# patches with git am and compares every tree with trees.json. It then runs the
# new tests twice. On the base tree with only the fixes taken out they must
# fail as listed in harnesses/<repo>/expected-base-failures.txt. On the patched
# tree everything must pass. It also compares rustfmt and clippy output of the
# base and the patched tree. The GUI daemon has no tests of its own, so its C
# harnesses in harnesses/guid are built against the base and the patched tree.
#
# Settings (environment):
#   QUBES_REPOS_DIR      clones of qubes-virtgpu-host, qubes-vhost-frontend,
#                        qubes-wl-cross-domain-proxy, qubes-gui-daemon,
#                        qubes-gui-common, qubes-core-vchan-xen and
#                        qubes-linux-utils, and _deps/virglrenderer
#                        (required)
#   QUBES_RPM_OXIDE_DIR  a clone of qubes-rpm-oxide (default
#                        $QUBES_REPOS_DIR/qubes-rpm-oxide, and when that is
#                        missing a clone of github.com/QubesOS/qubes-rpm-oxide)
#   RPM_DEV_ROOT         optional directory that holds usr/include/rpm; without
#                        it the script unpacks librpm-dev into its temp dir
# Needs git, jq, cargo, gcc, pkg-config, the X11, libconfig, libnotify and Xen
# development headers, and network access for the crates. It changes nothing
# outside its temp dir, which it removes at the end.

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR to the directory with the clones}"
RPM_OXIDE_DIR="${QUBES_RPM_OXIDE_DIR:-$REPOS_DIR/qubes-rpm-oxide}"
export VIRGLRENDERER_ROOT="${VIRGLRENDERER_ROOT:-$REPOS_DIR/_deps/virglrenderer}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-patches.XXXXXX)"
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

src_of() {
    if [ "$1" != qubes-rpm-oxide ]; then
        echo "$REPOS_DIR/$1"
    elif [ -d "$RPM_OXIDE_DIR/.git" ]; then
        echo "$RPM_OXIDE_DIR"
    else
        [ -d "$RUN/qubes-rpm-oxide-src" ] \
            || git clone -q https://github.com/QubesOS/qubes-rpm-oxide "$RUN/qubes-rpm-oxide-src"
        echo "$RUN/qubes-rpm-oxide-src"
    fi
}

field() {
    tj --arg r "$1" ".[] | select(.repo == \$r) | .$2"
}

echo "git: $(git --version)"
echo "cargo: $(cargo --version)"
echo "rustc: $(rustc --version)"
echo "gcc: $(gcc --version | head -n 1)"
echo "jq: $(jq --version)"
echo

REPOS=(qubes-virtgpu-host qubes-vhost-frontend qubes-wl-cross-domain-proxy
       qubes-rpm-oxide qubes-gui-daemon)

setup_repo() {
    local repo=$1 base head total i
    local -a commits
    head="$RUN/head-$repo"
    base=$(field "$repo" base_commit)
    git clone -q --no-hardlinks "$(src_of "$repo")" "$head" || return 1
    git -C "$head" checkout -q "$base" || return 1
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" base_tree)" ]
    result "$?" "$repo: the base commit has the recorded tree"

    git -C "$head" am -q "$OUT"/patches/"$repo"/*.patch
    result "$?" "$repo: the patches apply to the base commit"

    git -C "$head" rev-list --reverse "$base..HEAD" > "$RUN/commits-$repo.txt"
    mapfile -t commits < "$RUN/commits-$repo.txt"
    total=$(field "$repo" commits | jq length)
    [ "${#commits[@]}" = "$total" ]
    result "$?" "$repo: the series has ${#commits[@]} commits as recorded"

    local bad=0
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "$(git -C "$head" rev-parse "${commits[$i]}^{tree}")" = \
          "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].tree")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: every commit has the recorded tree"
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" head_tree)" ]
    result "$?" "$repo: the patched tree matches the recorded head tree"

    [ "$(git -C "$head" log --format='%an <%ae>|%cn <%ce>' "$base..HEAD" | sort -u)" = \
      "$ID_NAME <$ID_EMAIL>|$ID_NAME <$ID_EMAIL>" ]
    result "$?" "$repo: author and committer of every commit are $ID_NAME"
    [ "$(git -C "$head" log --format=%B "$base..HEAD" | grep -ciE 'co-authored-by|signed-off-by')" = 0 ]
    result "$?" "$repo: no Co-authored-by or Signed-off-by trailer"
    [ "$(git -C "$head" log --format=%s "$base..HEAD" | grep -v '^tests: ' | grep -c '.\{61,\}')" = 0 ]
    result "$?" "$repo: no subject is longer than 60 characters"

    local -a reversed=()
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
    if [ "${#fixes[@]}" -gt 0 ] && [ "$repo" != qubes-gui-daemon ]; then
        git -C "$RUN/pre-$repo" revert --no-commit "${fixes[@]}" > /dev/null 2>&1
        result "$?" "$repo: the ${#fixes[@]} fix commits revert cleanly and leave the tests"
    fi
}

for repo in "${REPOS[@]}"; do
    setup_repo "$repo"
done
echo

prepare_rpm_sysroot() {
    local sys="$RUN/rpm-sysroot" root
    if [ -n "${RPM_DEV_ROOT:-}" ]; then
        root=$RPM_DEV_ROOT
    else
        mkdir -p "$sys/debs" "$sys/root"
        (cd "$sys/debs" && apt-get download librpm-dev libpopt-dev > /dev/null 2>&1)
        for deb in "$sys"/debs/*.deb; do
            dpkg-deb -x "$deb" "$sys/root"
        done
        root=$sys/root
    fi
    mkdir -p "$sys/lib"
    ln -sf "$(find /usr/lib/x86_64-linux-gnu -name 'librpm.so.9*' | sort | head -n 1)" "$sys/lib/librpm.so"
    ln -sf "$(find /usr/lib/x86_64-linux-gnu -name 'librpmio.so.9*' | sort | head -n 1)" "$sys/lib/librpmio.so"
    export CFLAGS="-I$root/usr/include"
    export RUSTFLAGS="-L native=$sys/lib --cap-lints warn"
    export LD_LIBRARY_PATH=/usr/lib/x86_64-linux-gnu
}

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
    echo "== $repo =="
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

prepare_rpm_sysroot
check_crates qubes-rpm-oxide \
    'cargo test --all-features --no-fail-fast' \
    'cargo clippy --all-targets --all-features' \
    'cargo fmt --all -- --check'
check_crates qubes-vhost-frontend \
    'cargo test --locked --no-fail-fast' \
    'cargo clippy --all-targets --locked' \
    'cargo fmt --all -- --check'
check_crates qubes-wl-cross-domain-proxy \
    'cargo test --locked --no-fail-fast' \
    'cargo clippy --all-targets --locked' \
    'cargo fmt --all -- --check'
GPU_PACKAGES='-p wl-proxy -p rutabaga_gfx -p qubes-virtgpu-host'
check_crates qubes-virtgpu-host \
    "cargo test --locked --no-fail-fast $GPU_PACKAGES --lib" \
    "RUSTFLAGS='--cap-lints warn' cargo clippy --all-targets --locked $GPU_PACKAGES" \
    "cargo fmt $GPU_PACKAGES -- --check"

build_harnesses() {
    local tree=$1 bin=$2 pk pl
    local common=$REPOS_DIR/qubes-gui-common/include
    local vchan=$REPOS_DIR/qubes-core-vchan-xen/vchan
    local pure=$REPOS_DIR/qubes-linux-utils/qrexec-lib
    local h=$OUT/harnesses/guid
    mkdir -p "$bin/shim/qubes"
    ln -sf "$pure/pure.h" "$bin/shim/qubes/pure.h"
    pk=$(pkg-config --cflags x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 libpng libnotify libconfig)
    pl=$(pkg-config --libs x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 libpng libnotify libconfig)
    # shellcheck disable=SC2086
    gcc -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined \
        -fno-sanitize-recover=undefined -ftrivial-auto-var-init=zero \
        -fno-strict-aliasing -ffunction-sections -fdata-sections \
        -iquote "$tree/gui-daemon" -I"$tree/include" -I"$bin/shim" \
        -I"$common" -I"$vchan" $pk \
        -o "$bin/test-guid" "$h/test-guid.c" "$h/stubs.c" \
        "$tree/gui-daemon/png.c" "$tree/gui-daemon/trayicon.c" \
        "$tree/gui-common/double-buffer.c" "$tree/gui-common/txrx-vchan.c" \
        "$tree/gui-common/error.c" "$tree/common/list.c" \
        "$pure/qube-name.c" "$pure/unicode.c" "$pure/parse-integer.c" $pl -lm \
        -Wl,--gc-sections -Wl,--wrap=waitpid -Wl,--wrap=fwrite \
        -Wl,--wrap=read_data -Wl,--wrap=fork -Wl,--wrap=fread \
        -Wl,--wrap=getrandom -Wl,--wrap=XCloseDisplay \
        -Wl,--wrap=notify_notification_show || return 1
    gcc -g -O1 -Wall -Wextra -Werror -fsanitize=undefined \
        -fno-sanitize-recover=undefined -pthread \
        -DBACKEND_VMM_xen '-DSHMOVERRIDE_LIB_PATH="/nonexistent/shmoverride.so"' \
        -iquote "$tree/shmoverride" -I"$tree/include" -I"$common" \
        -o "$bin/test-shm" "$h/test-shm.c" "$tree/common/list.c" \
        -lxenctrl -lxengnttab -ldl
}

run_harnesses() {
    local bin=$1
    (cd "$bin" && ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=print_stacktrace=0 \
        ./test-guid 2>&1; echo "exit: $?") | grep -E '^(PASS|FAIL|SKIP|exit): |ERROR: |runtime error'
    (cd "$bin" && UBSAN_OPTIONS=print_stacktrace=0 ./test-shm 2>&1; echo "exit: $?") \
        | grep -E '^(PASS|FAIL|exit): |runtime error'
}

echo "== qubes-gui-daemon =="
for arm in base head; do
    bin="$RUN/guid-$arm"
    mkdir -p "$bin"
    build_harnesses "$RUN/$arm-qubes-gui-daemon" "$bin" > "$bin/build.log" 2>&1
    result "$?" "qubes-gui-daemon ($arm): the harnesses build with -Wall -Wextra -Werror and the sanitizers"
    run_harnesses "$bin" > "$bin/run.log" 2>&1
    sed 's/^/    /' "$bin/run.log"
    if [ "$arm" = base ]; then
        grep '^FAIL: ' "$bin/run.log" | sort > "$bin/fails.txt"
        sort "$OUT/harnesses/guid/expected-base-failures.txt" > "$bin/expected.txt"
        cmp -s "$bin/fails.txt" "$bin/expected.txt"
        result "$?" "qubes-gui-daemon (base): exactly the expected checks fail ($(wc -l < "$bin/fails.txt"))"
    else
        ! grep -qE '^(FAIL|SKIP): |ERROR: |runtime error' "$bin/run.log" \
            && [ "$(grep -c '^exit: 0$' "$bin/run.log")" = 2 ] \
            && [ "$(grep -c '^PASS: ' "$bin/run.log")" = "$(grep -c . "$OUT/harnesses/guid/expected-base-failures.txt" | awk '{ print $1 + 1 }')" ]
        result "$?" "qubes-gui-daemon (patched): every check passes without sanitizer reports"
    fi
done
echo

if [ "$failures" = 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
