#!/bin/bash
# Rebuilds every branch from its base with git am, checks the commits and trees
# against trees.json, and runs each harness on the base (must fail) and on the
# rebuilt head (must pass).
#
# usage: verify.sh
#   BASE_REPOS  directory with one clone per repository that has the base
#               commits (default: ../work next to this directory)
#   CACHE_DIR   download cache for the Salt, Mesa, lwIP and lorax tarballs
set -uo pipefail

OUT=$(cd "$(dirname "$0")" && pwd)
export CACHE_DIR=${CACHE_DIR:-$OUT/../_cache}
BASE_REPOS=${BASE_REPOS:-$OUT/../work}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FAILURES=0

say() { echo "== $*"; }
bad() { echo "CHECK FAILED: $*"; FAILURES=$((FAILURES + 1)); }

say "tools"
for tool in git gcc python3 patch curl gpg shellcheck rpmspec sha512sum; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done
gcc --version | head -1
shellcheck --version | sed -n 2p
rpmspec --version
python3 --version

json() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$OUT/trees.json" "$1"; }

REPOS="qubes-salt qubes-antievilmaid qubes-dummy-backlight qubes-dummy-psu qubes-mesa qubes-vmm-xen-stubdom-legacy qubes-lorax"
IDENTITY="faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>"

say "git am reproduces every commit and tree"
for r in $REPOS; do
    base=$(json "d['$r']['base']")
    git clone -q --no-hardlinks "$BASE_REPOS/$r" "$TMP/head/$r" 2> /dev/null \
        || { bad "$r: cannot clone $BASE_REPOS/$r"; continue; }
    (
        cd "$TMP/head/$r" || exit 1
        git checkout -q -B fix/security-hardening "$base" || exit 1
        git config user.name faycalbaklouti
        git config user.email 133955468+faycalbaklouti@users.noreply.github.com
        git config commit.gpgsign false
        git am -q --committer-date-is-author-date "$OUT"/patches/"$r"/*.patch || exit 1
    ) || { bad "$r: git am failed"; continue; }
    head=$(git -C "$TMP/head/$r" rev-parse HEAD)
    tree=$(git -C "$TMP/head/$r" rev-parse 'HEAD^{tree}')
    n=$(git -C "$TMP/head/$r" rev-list --count "$base..HEAD")
    [ "$head" = "$(json "d['$r']['head']")" ] || bad "$r: head $head differs from trees.json"
    [ "$tree" = "$(json "d['$r']['head_tree']")" ] || bad "$r: tree $tree differs from trees.json"
    [ "$n" = "$(json "d['$r']['commits']")" ] || bad "$r: $n commits differ from trees.json"
    odd=$(git -C "$TMP/head/$r" log --format='%an <%ae>%n%cn <%ce>' "$base..HEAD" | sort -u | grep -vxF "$IDENTITY")
    [ -z "$odd" ] || bad "$r: unexpected author or committer: $odd"
    git -C "$TMP/head/$r" log --format=%B "$base..HEAD" | grep -Eiq '^(Co-authored-by|Signed-off-by):' \
        && bad "$r: a commit has a Co-authored-by or Signed-off-by trailer"
    echo "$r: $n commits, head $head, tree $tree"
    mkdir -p "$TMP/pre/$r"
    git -C "$TMP/head/$r" archive "$base" | tar -x -C "$TMP/pre/$r"
done

# harness REPO SCRIPT IDS...: base must fail with every ID, head must pass.
harness() {
    local repo=$1 script=$2
    shift 2
    local ids=("$@") id
    say "$repo: $script on the base (must fail)"
    (cd "$OUT" && bash "harnesses/$script" "$TMP/pre/$repo") > "$TMP/pre-$script.log" 2>&1
    local rc=$?
    cat "$TMP/pre-$script.log"
    [ "$rc" -ne 0 ] || bad "$repo: $script passed on the base"
    for id in "${ids[@]}"; do
        grep -q "^FAIL $id " "$TMP/pre-$script.log" || bad "$repo: $script has no failing $id check on the base"
    done
    say "$repo: $script on the head (must pass)"
    (cd "$OUT" && bash "harnesses/$script" "$TMP/head/$repo") > "$TMP/head-$script.log" 2>&1
    rc=$?
    cat "$TMP/head-$script.log"
    [ "$rc" -eq 0 ] || bad "$repo: $script failed on the head"
    grep -q '^FAIL ' "$TMP/head-$script.log" && bad "$repo: $script reports a failing check on the head"
    local passes
    passes=$(grep -c '^PASS ' "$TMP/head-$script.log")
    echo "$repo: $script: $passes checks pass on the head, $(grep -c '^FAIL ' "$TMP/pre-$script.log") fail on the base"
    for id in "${ids[@]}"; do
        grep -q "^PASS $id " "$TMP/head-$script.log" || bad "$repo: $script has no passing $id check on the head"
    done
}

harness qubes-salt salt_packaging.sh salt-utc salt-config salt-postinst salt-stop
harness qubes-antievilmaid aem_unseal_traps.sh aem-trap
harness qubes-dummy-backlight dummy_scriptlets.sh dummy-preun
harness qubes-dummy-psu dummy_scriptlets.sh dummy-preun
harness qubes-mesa mesa_vdrm.sh mesa-vdrm
harness qubes-vmm-xen-stubdom-legacy stubdom_legacy.sh stubdom-dhcp stubdom-rx stubdom-gntalloc
harness qubes-lorax lorax_gpgkey.sh lorax-gpgkey

say "warnings in the legacy stubdomain C files do not grow"
for what in dhcpserver gntalloc; do
    before=$(grep "^$what.c warnings" "$TMP/pre-stubdom_legacy.sh.log" | grep -o '[0-9]*$')
    after=$(grep "^$what.c warnings" "$TMP/head-stubdom_legacy.sh.log" | grep -o '[0-9]*$')
    echo "$what.c: $before warnings on the base, $after on the head"
    [ -n "$before" ] && [ -n "$after" ] && [ "$after" -le "$before" ] || bad "$what.c has more warnings on the head"
done

say "shellcheck and syntax checks of the changed scripts"
shellcount() { (cd "$1" && shellcheck -s "$2" -S warning -f gcc "${@:3}" 2> /dev/null | grep -c 'warning:'); }
for f in salt-master.postinst salt-master.init; do
    path=debian-pkg/debian/$f
    sh -n "$TMP/head/qubes-salt/$path" || bad "sh -n $f"
    before=$(shellcount "$TMP/pre/qubes-salt" sh "$path")
    after=$(shellcount "$TMP/head/qubes-salt" sh "$path")
    echo "$f: shellcheck warnings $before on the base, $after on the head"
    [ "$after" -lt "$before" ] || bad "$f: shellcheck warnings did not drop"
done
for tree in pre head; do
    (cd "$TMP/$tree/qubes-antievilmaid/90anti-evil-maid" \
        && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib* \
        && cd ../sbin && shellcheck -s bash ./* ../etc/anti-evil-maid.conf) \
        && echo "qubes-antievilmaid ($tree): shellcheck clean with the repository's lint commands" \
        || bad "qubes-antievilmaid ($tree): shellcheck"
done
bash -n "$TMP/head/qubes-antievilmaid/90anti-evil-maid/anti-evil-maid-unseal" \
    && bash -n "$TMP/head/qubes-antievilmaid/sbin/anti-evil-maid-lib-tpm1" \
    && bash -n "$TMP/head/qubes-antievilmaid/sbin/anti-evil-maid-lib-tpm2" || bad "bash -n on the AEM scripts"
for h in "$OUT"/harnesses/*.sh; do bash -n "$h" || bad "bash -n $h"; done
python3 -m py_compile "$OUT/harnesses/lorax_gpgkey.py" || bad "py_compile lorax_gpgkey.py"
rm -rf "$OUT/harnesses/__pycache__"

if [ "$FAILURES" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILURES CHECK(S) FAILED"
    exit 1
fi
