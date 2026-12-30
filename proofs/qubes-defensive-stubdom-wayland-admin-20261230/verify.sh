#!/bin/bash
# Runs every check of this directory before and after the fixes. Output goes to
# stdout, the exit status is 0 only when every check behaves as expected: each
# "before" run fails and each "after" run passes.
#
# The script applies the patches of this directory to scratch worktrees at the
# bases of trees.json and leaves the checkouts alone.
#
# REPOS_DIR     directory with checkouts of qubes-gui-agent-xen-hvm-stubdom,
#               qubes-gui-common, qubes-vmm-xen-stubdom-linux, qubes-virtgpu-host,
#               qubes-vhost-frontend, qubes-core-admin and qubes-core-qrexec.
#               Every base commit of trees.json has to be in them.
#               Default: ../repos next to this directory.
# QEMU_TARBALL  optional, a local qemu-11.1.3.tar.xz. Without it the script downloads it.
# CARGO_TARGET_DIR optional, a directory that keeps one build directory per worktree between runs.
#
# Needs: git, gcc with the sanitizers, pkg-config and glib-2.0 development files,
# patch, python3, tar and xz, cargo and rustc (with rustfmt and clippy), black,
# pylint, pytest, and network access for the Rust crates.
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
TMP="$(mktemp -d)"
export PYTHONDONTWRITEBYTECODE=1
TARGET_ROOT="${CARGO_TARGET_DIR:-$TMP/target}"
unset CARGO_TARGET_DIR
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
QEMU_VERSION=11.1.3
QEMU_SHA256=5a8289c7940dc77d3873c81a6c29ba3afe1446fc9d36e77fa1658cdbecb84b22
QEMU_URL="https://download.qemu.org/qemu-$QEMU_VERSION.tar.xz"
MISMATCHES=0
trap 'for w in "$TMP"/wt/*; do [ -d "$w" ] && git -C "$w" worktree remove --force "$w" 2> /dev/null; done; rm -rf "$TMP"' EXIT

section() { printf '\n######## %s\n' "$*"; }
base_of() { python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$1']['base_commit'])"; }
tree_of() { python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$1']['commits'][-1]['tree'])"; }

# worktree REPO NAME PATCH...: scratch worktree at the base of REPO with the patches applied
worktree() {
    local repo="$1" name="$2"
    shift 2
    git -C "$REPOS_DIR/$repo" worktree add -q --detach "$TMP/wt/$name" "$(base_of "$repo")" || exit 1
    for p in "$@"; do
        git -C "$TMP/wt/$name" "${GIT_ID[@]}" am -q "$DIR/$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local repo="$1" name="$2" got want
    got="$(git -C "$TMP/wt/$name" rev-parse 'HEAD^{tree}')"
    want="$(tree_of "$repo")"
    if [ "$got" = "$want" ]; then echo "$repo: tree $got matches trees.json"; else
        echo "$repo: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# expect fail|pass LABEL COMMAND...: runs the command and compares its exit status with the expectation
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -ne 0 ]; }; then
        echo "[exit $rc] as expected: $label"
    else
        echo "[exit $rc] NOT as expected, wanted $want: $label"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
gui_stubdom_test() { # NAME WORKTREE
    local name="$1" wt="$2"
    python3 "$DIR/extract_c.py" "$wt/gui-agent-qemu/qubes-gui.c" --func send_wmhints > "$TMP/c/$name.inc"
    (cd "$TMP/c" && gcc -O0 -Wall -Wextra -Werror -fsanitize=address,undefined \
        -DSEND_WMHINTS_SRC="\"$name.inc\"" -I. -o "t_$name" test_stubdom_wmhints.c && ./"t_$name")
}
mapcache_test() { # NAME SOURCE-FILE
    local name="$1" src="$2"
    python3 "$DIR/extract_c.py" "$src" \
        --block 'typedef struct MapCacheEntry {' '} MapCache;' \
        --func mapcache_lock --func mapcache_unlock --func test_bits --func xen_remap_bucket \
        --func xen_map_cache_unlocked --func xen_invalidate_map_cache_entry_unlocked \
        --func xen_invalidate_map_cache_single > "$TMP/c/$name.inc"
    (cd "$TMP/c" && gcc -O0 -Wall -Wextra -Werror -fsanitize=address,undefined \
        -DMAPCACHE_SRC="\"$name.inc\"" -I. $(pkg-config --cflags glib-2.0) \
        -o "t_$name" test_qemu_dma_cache.c $(pkg-config --libs glib-2.0) && ./"t_$name")
}
# findings of cargo clippy, one per line, so the runs before and after can be compared
clippy_findings() { # WORKTREE CARGO-ARGS...
    local wt="$1"
    shift
    (cd "$wt" && CARGO_TARGET_DIR="$TARGET_ROOT/$(basename "$wt")" cargo clippy "$@" 2>&1 | grep -E '^(error|warning)' | grep -v -E 'generated|could not compile|build failed' | sort | uniq -c)
}

mkdir -p "$TMP/wt" "$TMP/c" "$TMP/q"
cp "$DIR/test_stubdom_wmhints.c" "$DIR/test_qemu_dma_cache.c" "$TMP/c/"

section "versions"
git --version
gcc --version | head -1
python3 --version
cargo --version
rustc --version
black --version
python3 -m pylint --version | head -1
python3 -m pytest --version
patch --version | head -1

section "1. qubes-gui-agent-xen-hvm-stubdom: window hints message is zeroed"
worktree qubes-gui-agent-xen-hvm-stubdom gui-before
worktree qubes-gui-agent-xen-hvm-stubdom gui-after 01-*.patch
tree_check qubes-gui-agent-xen-hvm-stubdom gui-after
git -C "$REPOS_DIR/qubes-gui-common" show "$(base_of qubes-gui-common)":include/qubes-gui-protocol.h > "$TMP/c/qubes-gui-protocol.h"
echo "--- send_wmhints() before the fix"
expect fail "stack bytes reach the wire before the fix" gui_stubdom_test before "$TMP/wt/gui-before"
echo "--- send_wmhints() after the fix"
expect pass "no stack bytes reach the wire after the fix" gui_stubdom_test after "$TMP/wt/gui-after"

section "2. qubes-vmm-xen-stubdom-linux: invalidate walks the chained cache entries"
if [ -n "$QEMU_TARBALL" ]; then cp "$QEMU_TARBALL" "$TMP/qemu.tar.xz"; else curl -sSf -o "$TMP/qemu.tar.xz" "$QEMU_URL"; fi
echo "$QEMU_SHA256  $TMP/qemu.tar.xz" | sha256sum -c - | sed "s|$TMP/||"
tar -xf "$TMP/qemu.tar.xz" -C "$TMP/q" "qemu-$QEMU_VERSION/hw/xen/xen-mapcache.c" "qemu-$QEMU_VERSION/include/qemu/queue.h"
cp "$TMP/q/qemu-$QEMU_VERSION/include/qemu/queue.h" "$TMP/c/queue.h"
worktree qubes-vmm-xen-stubdom-linux sl-before
worktree qubes-vmm-xen-stubdom-linux sl-after 02-*.patch
tree_check qubes-vmm-xen-stubdom-linux sl-after
INNER=qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch
echo "--- hunk counts of the changed quilt patch and of the commit that changes it"
expect pass "hunk counts match" python3 "$DIR/check_hunk_counts.py" "$TMP/wt/sl-after/$INNER" "$DIR"/02-*.patch
for v in before after; do
    mkdir -p "$TMP/q/$v/hw/xen"
    cp "$TMP/q/qemu-$QEMU_VERSION/hw/xen/xen-mapcache.c" "$TMP/q/$v/hw/xen/"
    echo "--- patch -p1 --dry-run -F0 of the $v quilt patch on QEMU $QEMU_VERSION"
    (cd "$TMP/q/$v" && patch -p1 --dry-run -F0 < "$TMP/wt/sl-$v/$INNER" && patch -p1 -F0 -s < "$TMP/wt/sl-$v/$INNER")
done
echo "--- map cache before the fix"
expect fail "released chained DMA mapping survives an invalidate" mapcache_test before "$TMP/q/before/hw/xen/xen-mapcache.c"
echo "--- map cache after the fix"
expect pass "invalidate unmaps every unlocked mapping" mapcache_test after "$TMP/q/after/hw/xen/xen-mapcache.c"

section "3a. qubes-virtgpu-host: wl-secproxy keeps a nonzero size for a tiny viewport source"
worktree qubes-virtgpu-host vg-before 03c-*.patch
worktree qubes-virtgpu-host vg-after 03a-*.patch 03c-*.patch
tree_check qubes-virtgpu-host vg-after
echo "--- cargo test before the fix (test commit only)"
expect fail "viewport tests fail before the fix" bash -c "cd '$TMP/wt/vg-before' && export CARGO_TARGET_DIR='$TARGET_ROOT/vg-before' && cargo test -p wl-secproxy --lib 2>&1 | grep -E '^(test |test result|thread|  left|  right|x = )'; exit \${PIPESTATUS[0]}"
echo "--- cargo test after the fix"
expect pass "viewport tests pass after the fix" bash -c "cd '$TMP/wt/vg-after' && export CARGO_TARGET_DIR='$TARGET_ROOT/vg-after' && cargo test -p wl-secproxy --lib 2>&1 | grep -E '^(test |test result)'; exit \${PIPESTATUS[0]}"
echo "--- cargo fmt after the fix (the stable channel ignores the unstable options of rustfmt.toml)"
expect pass "wl-secproxy is formatted" bash -c "cd '$TMP/wt/vg-after' && export CARGO_TARGET_DIR='$TARGET_ROOT/vg-after' && cargo fmt -p wl-secproxy -- --check 2>&1 | grep -v '^Warning'; exit \${PIPESTATUS[0]}"
echo "--- cargo clippy findings, before and after"
clippy_findings "$TMP/wt/vg-before" -p wl-secproxy --all-targets > "$TMP/clippy-vg-before"
clippy_findings "$TMP/wt/vg-after" -p wl-secproxy --all-targets > "$TMP/clippy-vg-after"
cat "$TMP/clippy-vg-after"
expect pass "the fix adds no clippy finding" diff "$TMP/clippy-vg-before" "$TMP/clippy-vg-after"

section "3b. qubes-vhost-frontend: a status write of zero and a new activation stop the worker"
worktree qubes-vhost-frontend vh-before 03d-*.patch
worktree qubes-vhost-frontend vh-after 03b-*.patch 03d-*.patch 03e-*.patch
tree_check qubes-vhost-frontend vh-after
echo "--- cargo test before the fix (activation test only)"
expect fail "the old worker is not stopped before the fix" bash -c "cd '$TMP/wt/vh-before' && export CARGO_TARGET_DIR='$TARGET_ROOT/vh-before' && cargo test 2>&1 | grep -E '^(test |test result|thread|called)'; exit \${PIPESTATUS[0]}"
echo "--- cargo test after the fix"
expect pass "both tests pass after the fix" bash -c "cd '$TMP/wt/vh-after' && export CARGO_TARGET_DIR='$TARGET_ROOT/vh-after' && cargo test 2>&1 | grep -E '^(test |test result)'; exit \${PIPESTATUS[0]}"
echo "--- cargo fmt after the fix"
expect pass "qubes-vhost-frontend is formatted" bash -c "cd '$TMP/wt/vh-after' && export CARGO_TARGET_DIR='$TARGET_ROOT/vh-after' && cargo fmt --all -- --check"
echo "--- cargo clippy findings, before and after (the base already has some)"
clippy_findings "$TMP/wt/vh-before" --all-targets > "$TMP/clippy-vh-before"
clippy_findings "$TMP/wt/vh-after" --all-targets > "$TMP/clippy-vh-after"
cat "$TMP/clippy-vh-after"
expect pass "the fix adds no clippy finding" diff "$TMP/clippy-vh-before" "$TMP/clippy-vh-after"

section "4. qubes-core-admin: features are checked before they are stored, preload delay is finite"
CA_PYTHONPATH="test-packages:$REPOS_DIR/qubes-core-qrexec"
worktree qubes-core-admin ca-before 04b-1-*.patch 04b-2-*.patch
worktree qubes-core-admin ca-after 04a-1-*.patch 04a-2-*.patch 04b-1-*.patch 04b-2-*.patch
tree_check qubes-core-admin ca-after
for w in ca-before ca-after; do (cd "$TMP/wt/$w" && python3 setup.py -q egg_info --egg-base test-packages > /dev/null 2>&1); done
echo "--- the test helpers leave TestEmitter.fire_event_async on TestEmitter"
for w in ca-before ca-after; do
    expect pass "fire_event_async is in TestEmitter.__dict__ ($w)" bash -c "cd '$TMP/wt/$w' && PYTHONPATH='$CA_PYTHONPATH' python3 -c \"import qubes.tests; assert 'fire_event_async' in qubes.tests.TestEmitter.__dict__\""
done
NEW_TESTS=(
    "qubes/tests/ext_custom_persist.py::TC_40_CustomPersist::test_016_rejected_feature_is_not_stored"
    "qubes/tests/ext_custom_persist.py::TC_40_CustomPersist::test_017_accepted_feature_is_stored_and_written_to_qdb"
    "qubes/tests/ext_vm_config.py::TC_20_VmConfig::test_003_rejected_feature_is_not_stored"
    "qubes/tests/ext_vm_config.py::TC_20_VmConfig::test_004_accepted_feature_is_stored_and_written_to_qdb"
    "qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_803_preload_set_delay"
    "qubes/tests/vm/mix/dvmtemplate.py::TC_00_DVMTemplateMixin::test_010_dvm_preload_get_delay"
)
ca_pytest() {
    local wt="$1" rc
    shift
    (cd "$wt" && PYTHONPATH="$CA_PYTHONPATH" QUBES_TEST=1 python3 -m pytest -p no:cacheprovider -v "$@" > "$TMP/pytest.out" 2>&1)
    rc=$?
    grep -E ' (PASSED|FAILED|ERROR|SKIPPED)|^(FAILED|ERROR) |[0-9]+ (passed|failed)' "$TMP/pytest.out"
    return $rc
}
echo "--- new tests, fixes not applied"
expect fail "the new tests fail without the fixes" ca_pytest "$TMP/wt/ca-before" "${NEW_TESTS[@]}"
echo "--- new tests, fixes applied"
expect pass "the new tests pass with the fixes" ca_pytest "$TMP/wt/ca-after" "${NEW_TESTS[@]}"
echo "--- test modules of the touched code, fixes applied"
expect pass "the touched test modules pass" ca_pytest "$TMP/wt/ca-after" qubes/tests/ext_custom_persist.py \
    qubes/tests/ext_vm_config.py qubes/tests/ext_services.py qubes/tests/vm/adminvm.py qubes/tests/vm/mix/dvmtemplate.py
CHANGED=(qubes/ext/custom_persist.py qubes/ext/vm_config.py qubes/vm/adminvm.py qubes/vm/mix/dvmtemplate.py
    qubes/tests/__init__.py qubes/tests/ext_custom_persist.py qubes/tests/ext_vm_config.py
    qubes/tests/vm/adminvm.py qubes/tests/vm/mix/dvmtemplate.py)
echo "--- black -l80 on the changed files"
expect pass "black is clean" bash -c "cd '$TMP/wt/ca-after' && black -l80 --check ${CHANGED[*]} 2>&1"
echo "--- pylint on the changed files"
expect pass "pylint rates 10.00/10" bash -c "cd '$TMP/wt/ca-after' && PYTHONPATH='$CA_PYTHONPATH' python3 -m pylint ${CHANGED[*]} 2>&1 | tail -3; exit \${PIPESTATUS[0]}"

section "result"
if [ "$MISMATCHES" -eq 0 ]; then echo "ALL CHECKS BEHAVED AS EXPECTED"; else echo "$MISMATCHES CHECKS DID NOT BEHAVE AS EXPECTED"; fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
