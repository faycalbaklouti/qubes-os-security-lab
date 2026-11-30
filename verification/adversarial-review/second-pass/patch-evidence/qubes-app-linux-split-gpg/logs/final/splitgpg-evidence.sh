#!/bin/bash
set -u
export LC_ALL=C GIT_COMMITTER_NAME=v GIT_COMMITTER_EMAIL=v@invalid
R=/srv/qubes-lab/repos/qubes-app-linux-split-gpg
D=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-app-linux-split-gpg
S=$D/scratch/ev; L=$D/logs/final; rm -rf $S $L; mkdir -p $S $L
C1=$(git -C $R rev-parse --short fix/security-hardening~1); C2=$(git -C $R rev-parse --short fix/security-hardening)
hdr() { echo "# code under test: $1"; echo "# test file: $2"; echo "# $(gpg --version | head -1); $(gcc --version | head -1); $(python3 --version)"; }
run() {
  local n=$1 code=$2 tref=$3 cf=${4:-} lf=${5:-} w=$S/$1
  git -C $R worktree add -q --detach $w $code
  git -C $R show $tref:src/test_trust_options.py > $w/src/test_trust_options.py
  git -C $R show $C2:src/Makefile > $w/src/Makefile
  { hdr "$code ($(git -C $R log -1 --format=%s $code))" "src/test_trust_options.py from $tref"; [ -n "$cf" ] && echo "# CFLAGS=$cf LDFLAGS=$lf ASAN_OPTIONS=$ASAN_OPTIONS"
    echo '$ make -C src check'; CFLAGS="$cf" LDFLAGS="$lf" make -C $w/src check 2>&1; echo "make check exit=$?"; } > $L/$n.log
  echo "[$n] $(grep -E '^(Ran|OK|FAILED)' $L/$n.log | tr '\n' ' ') warnings=$(grep -c 'warning:' $L/$n.log) sanitizer_reports=$(cat $S/asan.* $S/ubsan.* 2>/dev/null | grep -c -E 'ERROR|runtime error')"
  grep -E '^(FAIL|ERROR): ' $L/$n.log | sed 's/^/    /'
}
export ASAN_OPTIONS=log_path=$S/asan:halt_on_error=1:detect_leaks=1 UBSAN_OPTIONS=log_path=$S/ubsan:print_stacktrace=1:halt_on_error=1
run 01-before-v2.0.88 origin/main $C2
run 02-commit1-own-tests $C1 $C1
run 03-commit1-final-tests $C1 $C2
run 04-commit2-final-tests $C2 $C2
run 05-commit2-sanitizers $C2 $C2 "-fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer" "-fsanitize=address,undefined"
run 06-commit2-fortify3-O2 $C2 $C2 "-O2 -D_FORTIFY_SOURCE=3 -fstack-protector-strong -fstack-clash-protection -fcf-protection"
w=$S/07-unpatched-client; git -C $R worktree add -q --detach $w $C2; git -C $R worktree add -q --detach $S/old origin/main
make -C $S/old/src gpg-client > /dev/null 2>&1; make -C $w/src all > /dev/null 2>&1; cp $S/old/src/gpg-client $w/src/gpg-client
{ hdr "$C2 with gpg-client built from origin/main (v2.0.88)" "src/test_trust_options.py from $C2"; echo '$ python3 src/test_trust_options.py -v (gpg-server patched, gpg-client unpatched)'; (cd $w/src && python3 test_trust_options.py -v) 2>&1; echo "exit=$?"; } > $L/07-patched-server-unpatched-client.log
echo "[07-patched-server-unpatched-client] $(grep -E '^(Ran|OK|FAILED)' $L/07-patched-server-unpatched-client.log | tr '\n' ' ')"; grep -E '^(FAIL|ERROR): ' $L/07-patched-server-unpatched-client.log | sed 's/^/    /'
{ echo "# tests/splitgpg/tests.py test_080_option_parser runs: qubes-gpg-client <opt> --garbage-1 --garbage-2"
  for t in old:origin/main 07-unpatched-client:$C2; do d=$S/${t%%:*}; [ "${t%%:*}" = 07-unpatched-client ] && make -C $d/src gpg-client > /dev/null 2>&1 && rm -f $d/src/gpg-client && make -C $d/src gpg-client > /dev/null 2>&1
    ln -sf $d/src/gpg-client $S/qubes-gpg-client; echo "== ${t#*:}: \$ QUBES_GPG_DOMAIN=x qubes-gpg-client --trust-model --garbage-1 --garbage-2"
    QUBES_GPG_DOMAIN=x QREXEC_CLIENT_PATH=/bin/false $S/qubes-gpg-client --trust-model --garbage-1 --garbage-2 2>&1 | cat -A; echo "exit=${PIPESTATUS[0]}"; done
  echo "== python3 -m py_compile tests/splitgpg/tests.py"; python3 -m py_compile $R/tests/splitgpg/tests.py && echo "py_compile ok"; } > $L/08-upstream-option-parser-check.log 2>&1
cat $L/08-upstream-option-parser-check.log | sed 's/^/    /'
git -C $R format-patch --stdout origin/main..fix/security-hardening > $D/qubes-app-linux-split-gpg.patch
w=$S/am; git -C $R worktree add -q --detach $w origin/main
{ echo "\$ git am qubes-app-linux-split-gpg.patch (fresh worktree at origin/main $(git -C $R rev-parse --short origin/main))"; git -C $w am $D/qubes-app-linux-split-gpg.patch 2>&1; echo "git am exit=$?"
  echo "tree after am: $(git -C $w rev-parse HEAD^{tree}); branch tree: $(git -C $R rev-parse fix/security-hardening^{tree})"; } > $L/09-git-am-proof.log
tail -n 2 $L/09-git-am-proof.log | sed 's/^/    /'
echo "patch: commits=$(grep -c '^From [0-9a-f]\{40\}' $D/qubes-app-linux-split-gpg.patch) trailers=$(grep -c 'Co-authored-by: sisyphus-dev-ai' $D/qubes-app-linux-split-gpg.patch) bad=$(grep -c -E 'security@qubes-os\.org|ubuntu@ip-' $D/qubes-app-linux-split-gpg.patch)"
for w in $(git -C $R worktree list --porcelain | awk '/^worktree /{print $2}' | grep "$S"); do git -C $R worktree remove --force $w; done
rm -rf $S; pgrep -af 'gpg-agent' | grep -c split-gpg-test || true

