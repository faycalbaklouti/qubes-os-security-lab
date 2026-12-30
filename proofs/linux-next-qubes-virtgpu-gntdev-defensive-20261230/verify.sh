#!/bin/bash
# Build every harness against the code before and after the patches and check
# that each defect is caught before and gone after.
#
#   ./verify.sh                  uses the bundled source snippets in src/
#   LINUX_NEXT=/path ./verify.sh additionally checks the snippets against git
#
# Needs gcc with AddressSanitizer and UndefinedBehaviorSanitizer. The scratch
# directory is removed on exit.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

CC=${CC:-gcc}
# The kernel builds with -Wno-sign-compare and -Wno-unused-parameter too.
CFLAGS="-O2 -g -Wall -Wextra -Wno-sign-compare -Wno-unused-parameter -Werror \
 -fsanitize=address,undefined -fno-sanitize-recover=undefined"
export ASAN_OPTIONS=detect_leaks=1
export UBSAN_OPTIONS=print_stacktrace=0
# The checkout is a blobless clone: never go to the network for a blob.
export GIT_NO_LAZY_FETCH=1

BASE=$(sed -n 's/.*"base": "\([0-9a-f]*\)".*/\1/p' "$HERE/trees.json" | head -1)
HEAD_COMMIT=$(sed -n 's/.*"head": "\([0-9a-f]*\)".*/\1/p' "$HERE/trees.json" | head -1)
HEAD_TREE=$(sed -n 's/.*"head_tree": "\([0-9a-f]*\)".*/\1/p' "$HERE/trees.json" | head -1)
bad=0
ok()   { printf 'PASS  %s\n' "$*"; }
fail() { printf 'FAIL  %s\n' "$*"; bad=$((bad + 1)); }

echo "== source cross-check"
WT=${LINUX_NEXT:-$HERE/../worktrees/linux-next}
if git -C "$WT" cat-file -e "$HEAD_COMMIT^{commit}" 2>/dev/null; then
	for v in pre post; do
		rev=$BASE; [ $v = post ] && rev=$HEAD_COMMIT
		mkdir -p "$TMP/src/$v"
		python3 "$HERE/extract.py" "$WT" "$rev" "$TMP/src/$v"
		if diff -r "$TMP/src/$v" "$HERE/src/$v" >/dev/null; then
			ok "bundled src/$v matches the code at $rev"
		else
			fail "bundled src/$v differs from the code at $rev"
		fi
	done
	export GIT_INDEX_FILE=$TMP/index
	git -C "$WT" read-tree "$BASE"
	for p in "$HERE"/0*.patch; do
		git -C "$WT" apply --cached "$p" || fail "$(basename "$p") does not apply"
	done
	tree=$(git -C "$WT" write-tree --missing-ok)
	unset GIT_INDEX_FILE
	if [ "$tree" = "$HEAD_TREE" ]; then
		ok "the patch series applied to $BASE gives tree $HEAD_TREE"
	else
		fail "patched tree $tree differs from $HEAD_TREE"
	fi
else
	echo "SKIP  no linux-next checkout with $HEAD_COMMIT, using the bundled snippets only"
fi

echo "== build"
for h in "$HERE"/harness/h*.c; do
	n=$(basename "$h" .c)
	for v in pre post; do
		def=; [ $v = pre ] && def=-DPRE_FIX
		if $CC $CFLAGS $def -I"$HERE/shim" -I"$HERE/src/$v" -o "$TMP/$n.$v" "$h" 2>"$TMP/$n.$v.cc"; then
			ok "$n ($v) builds with 0 warnings"
		else
			fail "$n ($v) does not build"; cat "$TMP/$n.$v.cc"
		fi
	done
done

# harness | arguments | result before the fix | text the failing run must show
# After the fix every case must pass.
CASES='
h1_gntdev_shift|1|ok|
h1_gntdev_shift|65536|ok|
h1_gntdev_shift|524287|ok|
h1_gntdev_shift|524288|fail|left shift of 524288 by 12 places
h1_gntdev_shift|1048576|fail|sg table size for 1048576 pages is 0
h1_gntdev_shift|4194304|fail|left shift of 4194304 by 12 places
h2_gntdev_mmap|shared|fail|VMA has both VM_PFNMAP and VM_MIXEDMAP
h2_gntdev_mmap|private|fail|private mapping returned 0
h3_evtchn_unbind|unbind|fail|pinned by its eventfd
h3_evtchn_unbind|other-port|ok|
h3_evtchn_unbind|unknown|ok|
h3_evtchn_unbind|close|ok|
h4_vbuf_pool|hijack|fail|backend redirected resp_cb to attacker code
h4_vbuf_pool|cursor|ok|
h4_vbuf_pool|inline|ok|
h4_vbuf_pool|fill|ok|
h5_probe_cleanup|find_vqs|fail|command pool freed 0 times
h5_probe_cleanup|alloc_vbufs|ok|
h5_probe_cleanup|scanouts|ok|
h5_probe_cleanup|late|ok|
h5_probe_cleanup|find_vqs nopool|ok|
h6_blob_align|1000 4096|ok|
h6_blob_align|1001 4096|ok|
h6_blob_align|fffffffffffff000 4096|ok|
h6_blob_align|fffffffffffff001 4096|fail|wraps and was accepted as 0
h6_blob_align|ffffffffffffffff 4096|fail|wraps and was accepted as 0
h6_blob_align|fffffffffffe0001 131072|fail|wraps and was accepted as 0
'

echo "== run"
while IFS='|' read -r n args pre_want needle; do
	[ -z "$n" ] && continue
	# shellcheck disable=SC2086
	"$TMP/$n.pre" $args >"$TMP/out" 2>&1; pre_rc=$?
	# shellcheck disable=SC2086
	"$TMP/$n.post" $args >"$TMP/out.post" 2>&1; post_rc=$?
	if [ "$pre_want" = fail ]; then
		if [ $pre_rc -ne 0 ] && grep -q -F "$needle" "$TMP/out"; then
			ok "$n $args: before the fix: $needle"
		else
			fail "$n $args: expected the defect ($needle), exit $pre_rc"; cat "$TMP/out"
		fi
	else
		[ $pre_rc -eq 0 ] && ok "$n $args: before the fix: passes (regression guard)" \
			|| { fail "$n $args: expected a pass before the fix"; cat "$TMP/out"; }
	fi
	if [ $post_rc -eq 0 ]; then
		ok "$n $args: after the fix: clean"
	else
		fail "$n $args: after the fix"; cat "$TMP/out.post"
	fi
done <<EOF
$CASES
EOF

echo "== result"
if [ $bad -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "$bad CHECKS FAILED"; fi
exit $((bad != 0))
