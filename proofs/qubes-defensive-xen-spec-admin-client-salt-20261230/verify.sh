#!/bin/bash
# Re-runs every check before and after the patches. Output goes to stdout.
#
# REPOS_DIR   directory with checkouts of qubes-vmm-xen, qubes-core-admin-client,
#             qubes-mgmt-salt-base-topd and qubes-app-thunderbird. Each checkout
#             needs the base commit of trees.json. The script applies the patches
#             of this directory to scratch worktrees and leaves the checkouts alone.
# XEN_SRC     optional, a Xen 4.19.6 source tree for the real configure and Kconfig runs
# SALT_PYTHON Python with Salt installed, for the qubes-mgmt-salt-base-topd tests
# PYLINT_PYTHON Python with pylint, sphinx and pytest-asyncio, for qubes-core-admin-client
# CONTAINER_TOOL container tool for the Fedora 41 build, docker by default
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
SALT_PYTHON="${SALT_PYTHON:-python3}"
PYLINT_PYTHON="${PYLINT_PYTHON:-python3}"
TMP="$(mktemp -d)"
export PYTHONDONTWRITEBYTECODE=1
export XEN_SRC
trap 'for w in "$TMP"/wt/*; do [ -d "$w" ] && git -C "$w" worktree remove --force "$w" 2> /dev/null; done; rm -rf "$TMP"' EXIT

section() { printf '\n######## %s\n' "$*"; }
run() { printf '$ %s\n' "$*"; "$@" 2>&1; printf '[exit %s]\n' "$?"; }
base_of() { python3 -c "import json,sys; print(json.load(open('$DIR/trees.json'))['$1']['base_commit'])"; }

# worktree REPO NAME PATCH...: scratch worktree at the base of REPO with the patches applied
worktree() {
    local repo="$1" name="$2"
    shift 2
    git -C "$REPOS_DIR/$repo" worktree add -q --detach "$TMP/wt/$name" "$(base_of "$repo")" || exit 1
    for p in "$@"; do
        git -C "$TMP/wt/$name" -c user.name=verify -c user.email=verify@example.invalid \
            -c commit.gpgsign=false am -q "$DIR/$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local repo="$1" name="$2" want
    want="$(python3 -c "import json; print(json.load(open('$DIR/trees.json'))['$repo']['commits'][-1]['tree'])")"
    echo "$repo: tree $(git -C "$TMP/wt/$name" rev-parse 'HEAD^{tree}') (expected $want)"
}

section "versions"
python3 --version
git --version
rpm --version
rpmspec --version
"$SALT_PYTHON" -c 'import salt.version; print("salt", salt.version.__version__)'
"$PYLINT_PYTHON" -m pylint --version 2>&1 | head -1
"${CONTAINER_TOOL:-docker}" --version
echo "XEN_SRC: ${XEN_SRC:+set}"

section "1. qubes-vmm-xen: configure order and CONFIG_SCRUB_DEBUG"
worktree qubes-vmm-xen xen 01a-*.patch 01b-*.patch
tree_check qubes-vmm-xen xen
for rev in HEAD~2 HEAD~1 HEAD; do
    echo "--- $rev ($(git -C "$TMP/wt/xen" log -1 --format=%s "$rev"))"
    "$DIR/check_xen.sh" "$TMP/wt/xen" "$rev" 2>&1 | grep -E '^(PASS|FAIL|---)'
    echo "[exit ${PIPESTATUS[0]}]"
done
echo "--- recorded commands and configure arguments after both patches"
"$DIR/check_xen.sh" "$TMP/wt/xen" HEAD 2>&1 | sed -n '/^--- recorded commands/,/^--- configure arguments/p;/^--- configure arguments/,/^PASS\|^FAIL/p' | grep -v -E '^(PASS|FAIL)'

section "2. qubes-core-admin-client: device ids, port 65536, pool flag, cache refresh"
NEW_TESTS="qubesadmin.tests.devices.TC_01_VirtualDevice \
qubesadmin.tests.firewall.TC_03_DstPorts.test_006_highest_port \
qubesadmin.tests.storage.TestPool.test_013_ephemeral_volatile \
qubesadmin.tests.storage.TestPool.test_014_refresh_cache_removed_pool"
TOUCHED="qubesadmin.tests.devices qubesadmin.tests.firewall qubesadmin.tests.storage \
qubesadmin.tests.events qubesadmin.tests.tools.qvm_device qubesadmin.tests.tools.qvm_firewall \
qubesadmin.tests.tools.qvm_pool qubesadmin.tests.app.TC_00_VMCollection \
qubesadmin.tests.app.TC_30_ContainerCacheInvalidation"
worktree qubes-core-admin-client acc-before 02b-*.patch
worktree qubes-core-admin-client acc-after 02a-*.patch 02b-*.patch
tree_check qubes-core-admin-client acc-after
export PYTHONPATH=test-packages
echo "--- new tests, fixes not applied"
(cd "$TMP/wt/acc-before" && run python3 -m unittest -v $NEW_TESTS 2>&1 | grep -E '^(test_|Ran|FAILED|OK|\[exit)|Error')
echo "--- new tests, fixes applied"
(cd "$TMP/wt/acc-after" && run python3 -m unittest -v $NEW_TESTS 2>&1 | grep -E '^(test_|Ran|FAILED|OK|\[exit)')
echo "--- tests of the touched modules, fixes applied"
(cd "$TMP/wt/acc-after" && run xvfb-run -a python3 -m unittest $TOUCHED 2>&1 | grep -E '^(Ran|FAILED|OK|\[exit)')
echo "--- tests/app.py clone tests, which fail without the patches as well"
for w in acc-before acc-after; do
    (cd "$TMP/wt/$w" && echo "$w: $(xvfb-run -a python3 -m unittest qubesadmin.tests.app 2>&1 | grep -E '^(FAILED|OK)')")
done
echo "--- pylint, as in CI"
(cd "$TMP/wt/acc-after" && "$PYLINT_PYTHON" -m pylint --extension-pkg-whitelist=rpm,lxml qubesadmin 2>&1 | tail -3)
unset PYTHONPATH

section "3. qubes-mgmt-salt-base-topd: top file rendering and merging"
worktree qubes-mgmt-salt-base-topd topd-before 03b-*.patch
worktree qubes-mgmt-salt-base-topd topd-after 03a-*.patch 03b-*.patch
tree_check qubes-mgmt-salt-base-topd topd-after
for seed in 1 2 3; do
    echo "--- tests, fixes not applied, PYTHONHASHSEED=$seed"
    (cd "$TMP/wt/topd-before" && PYTHONHASHSEED=$seed run "$SALT_PYTHON" -m unittest discover -s tests -v 2>&1 | grep -E '^(test_|Ran|FAILED|OK|\[exit)')
done
for seed in 1 2 3; do
    echo "--- tests, fixes applied, PYTHONHASHSEED=$seed"
    (cd "$TMP/wt/topd-after" && PYTHONHASHSEED=$seed run "$SALT_PYTHON" -m unittest discover -s tests -v 2>&1 | grep -E '^(test_|Ran|FAILED|OK|\[exit)')
done

section "4. qubes-app-thunderbird: install directories of the package"
worktree qubes-app-thunderbird tb 04-*.patch
tree_check qubes-app-thunderbird tb
for rev in HEAD~1 HEAD; do
    echo "--- $rev ($(git -C "$TMP/wt/tb" log -1 --format=%s "$rev"))"
    "$DIR/check_thunderbird.sh" "$TMP/wt/tb" "$rev"
    echo "[exit $?]"
done
