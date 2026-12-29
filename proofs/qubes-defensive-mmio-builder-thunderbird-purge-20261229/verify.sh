#!/bin/bash
# Re-runs every pre-fix and post-fix check. Output goes to stdout.
# REPOS_DIR holds the four checkouts (qubes-vmm-xen, qubes-builderv2,
# qubes-app-thunderbird, qubes-core-admin-client), each with its commits on top
# of its base. XEN_BASE is the pristine Xen 4.19.6 tree with patch 0300 applied.
# PYLINT_PYTHON may name a Python that has pylint, sphinx and pytest-asyncio.
DIR="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${REPOS_DIR:-$DIR/../repos}"
XEN_BASE="${XEN_BASE:-$REPOS_DIR/xen-base}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
section() { printf '\n######## %s\n' "$*"; }
run() { printf '$ %s\n' "$*"; "$@" 2>&1; printf '[exit %s]\n' "$?"; }

section "versions"
gcc --version | head -1
python3 --version
python3 -m pytest --version 2>&1 | head -1
python3 -m pylint --version 2>&1 | head -1

section "1. qubes-vmm-xen: patch 0301 sub-page MMIO write offset"
cd "$REPOS_DIR/qubes-vmm-xen" || exit 1
P=0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch
T=$TMP/xen
mkdir -p "$T"
extract() {
    awk '/^\+static void subpage_mmio_write_emulate\(/{on=1} on{print substr($0,2)} on && /^\+}$/{exit}'
}
git show HEAD~1:$P | extract > "$T/prefix.h"
extract < $P > "$T/postfix.h"
echo "--- apply 0301 before and after the fix to pristine Xen 4.19.6 (with 0300)"
for v in HEAD~1 HEAD; do
    rm -rf "$TMP/xen-try" && cp -a "$XEN_BASE" "$TMP/xen-try"
    git show $v:$P > "$T/try.patch"
    (cd "$TMP/xen-try" && patch -p1 --no-backup-if-mismatch < "$T/try.patch" > /dev/null; echo "$v: patch exit $?")
done
rm -rf "$TMP/xen-try"
for v in prefix postfix; do
    echo "--- $v function"
    gcc -Wall -Wextra -Werror -fsanitize=address,undefined -g \
        -DFUNC_FILE="\"$T/$v.h\"" "$DIR/test_subpage_mmio.c" -o "$T/t_$v" || exit 9
    "$T/t_$v" | tail -8
    echo "[exit ${PIPESTATUS[0]}]"
done

section "2. qubes-builderv2: SigLevel for the Qubes repositories"
cd "$REPOS_DIR/qubes-builderv2" || exit 1
F=qubesbuilder/plugins/chroot_archlinux/conf/pacman.conf.j2
echo "--- before the fix"
git checkout -q HEAD~2 -- $F
run python3 -m pytest -q -p no:cacheprovider tests/test_scripts.py -k pacman_conf
git checkout -q HEAD -- $F
echo "--- after the fix"
run python3 -m pytest -q -p no:cacheprovider tests/test_scripts.py -k pacman_conf
echo "--- rendered stanzas (testing repository and local builder repository enabled)"
python3 qubesbuilder/plugins/chroot_archlinux/scripts/generate-pacman $F "$TMP/pacman.conf" \
    --enable-builder-local --use-qubes-repo-version 4.3 --use-qubes-repo-testing
sed -n '/^\[qubes/,$p' "$TMP/pacman.conf" | grep -v '^$'
echo "--- helper tests of the same module"
run python3 -m pytest -q -p no:cacheprovider tests/test_functions.py
run black -l80 --check qubesbuilder/plugins/chroot_archlinux
git status --short

section "3. qubes-app-thunderbird: view-only attachments"
cd "$REPOS_DIR/qubes-app-thunderbird" || exit 1
F=native/qubes-attachment-host
echo "--- before the fix"
git checkout -q HEAD~2 -- $F
run python3 -m unittest -v tests.test_attachment_host
git checkout -q HEAD -- $F
echo "--- after the fix"
run python3 -m unittest -v tests.test_attachment_host
git status --short

section "4. qubes-core-admin-client: qvm-template purge"
cd "$REPOS_DIR/qubes-core-admin-client" || exit 1
F=qubesadmin/tools/qvm_template.py
echo "--- before the fix"
git checkout -q HEAD~2 -- $F
PYTHONPATH=test-packages run python3 -m unittest -v \
    qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_215_remove_purge_keeps_netvm_users
git checkout -q HEAD -- $F
echo "--- after the fix, whole qvm-template test module"
PYTHONPATH=test-packages run python3 -m unittest qubesadmin.tests.tools.qvm_template
echo "--- pylint, as in CI"
PYTHONPATH=test-packages ${PYLINT_PYTHON:-python3} -m pylint \
    --extension-pkg-whitelist=rpm,lxml qubesadmin 2>&1 | tail -3
git status --short

section "5. patches replay on a clean base"
rm -rf "$TMP/replay"
for spec in "qubes-vmm-xen bc26792 01-qubes-vmm-xen-subpage-ro-mmio-offset.patch" \
            "qubes-builderv2 2dfa6e1 02a-qubes-builderv2-arch-siglevel-fix.patch 02b-qubes-builderv2-arch-siglevel-test.patch" \
            "qubes-app-thunderbird 20cd354 03a-qubes-app-thunderbird-view-only-fix.patch 03b-qubes-app-thunderbird-view-only-test.patch" \
            "qubes-core-admin-client e25f815 04a-qubes-core-admin-client-template-purge-fix.patch 04b-qubes-core-admin-client-template-purge-test.patch"; do
    set -- $spec
    repo=$1; base=$2; shift 2
    git -C "$REPOS_DIR/$repo" worktree add -q --detach "$TMP/replay/$repo" "$base"
    for p in "$@"; do
        git -C "$TMP/replay/$repo" -c user.name=replay -c user.email=replay@example.invalid am -q "$DIR/$p" && echo "$repo: applied $p"
    done
    echo "$repo: tree $(git -C "$TMP/replay/$repo" rev-parse 'HEAD^{tree}') (checkout $(git -C "$REPOS_DIR/$repo" rev-parse 'HEAD^{tree}'))"
    git -C "$REPOS_DIR/$repo" worktree remove --force "$TMP/replay/$repo"
done
