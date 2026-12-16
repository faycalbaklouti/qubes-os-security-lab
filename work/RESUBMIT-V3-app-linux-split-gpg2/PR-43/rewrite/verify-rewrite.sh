#!/bin/bash
# Lane verification for QubesOS/qubes-app-linux-split-gpg2#43 (scratch).
# Runs the repository's CI commands on main and on each commit, the three
# arms of the wrong-usage test, two mutation arms and two scratch checks.
set -u
LD=/srv/lanes/RESUBMIT-V3-app-linux-split-gpg2
REPO=$LD/work/rewrite
OUT=$LD/logs/verify-rewrite
ARMS=$LD/work/arms-rewrite
export PATH=$LD/venv/bin:$PATH
rm -rf "$ARMS" && mkdir -p "$ARMS" "$OUT"

C1=$(git -C "$REPO" rev-parse HEAD~2)
C2=$(git -C "$REPO" rev-parse HEAD~1)
C3=$(git -C "$REPO" rev-parse HEAD)
MAIN=$(git -C "$REPO" rev-parse origin/main)
{ echo "main $MAIN"; echo "c1 $C1 $(git -C "$REPO" log -1 --format=%s $C1)";
  echo "c2 $C2 $(git -C "$REPO" log -1 --format=%s $C2)"; echo "c3 $C3 $(git -C "$REPO" log -1 --format=%s $C3)";
  gpg --version | head -2; python3 --version; pylint --version | head -1; mypy --version; } > "$OUT/versions.txt"

tree() { mkdir -p "$ARMS/$1" && git -C "$REPO" archive "$2" | tar -x -C "$ARMS/$1"; }

ci() {
    local name=$1
    ( cd "$ARMS/$name" &&
      { python3 setup.py build > "$OUT/ci-$name-build.log" 2>&1; echo "setup.py build exit=$?"; } &&
      { ENABLE_SLOW_TESTS=1 USER=${USER:-root} timeout 900 ./run-tests.sh --coverage > "$OUT/ci-$name-tests.log" 2>&1; echo "run-tests exit=$?"; } &&
      { pylint splitgpg2 > "$OUT/ci-$name-pylint.log" 2>&1; echo "pylint exit=$?"; } &&
      { mypy --strict splitgpg2 > "$OUT/ci-$name-mypy.log" 2>&1; echo "mypy exit=$?"; } ) > "$OUT/ci-$name-exits.txt"
    echo "== ci $name: $(tr '\n' ' ' < "$OUT/ci-$name-exits.txt")| $(grep -E '^(Ran|OK|FAILED)' "$OUT/ci-$name-tests.log" | tr '\n' ' ')| $(grep -h 'rated' "$OUT/ci-$name-pylint.log") | $(tail -1 "$OUT/ci-$name-mypy.log")"
}

one() {  # tree, test id, log name
    ( cd "$ARMS/$1" && USER=${USER:-root} timeout 300 python3 -m unittest -v "$2" > "$OUT/$3.log" 2>&1; echo "exit=$?" >> "$OUT/$3.log" )
    echo "== $3: $(grep -E '^(AssertionError|OK|FAILED|exit=)' "$OUT/$3.log" | tr '\n' ' ')"
}

replace_once() {  # file, old, new
    python3 - "$@" <<'PY'
import sys
path, old, new = sys.argv[1:]
text = open(path).read()
assert text.count(old) == 1, (path, old, text.count(old))
open(path, 'w').write(text.replace(old, new))
PY
}

for t in main:$MAIN c1:$C1 c2:$C2 c3:$C3; do tree "${t%%:*}" "${t#*:}"; ci "${t%%:*}"; done

# Three arms of the wrong-usage test (added in c3)
tree arm-base "$MAIN"; git -C "$REPO" show "$C3:splitgpg2/test_server.py" > "$ARMS/arm-base/splitgpg2/test_server.py"
one arm-base splitgpg2.test_server.TC_Server.test_015_key_usage arm-base-test015
one c3 splitgpg2.test_server.TC_Server.test_015_key_usage arm-fix-test015
tree arm-revert "$C3"; git -C "$REPO" show "$MAIN:splitgpg2/__init__.py" > "$ARMS/arm-revert/splitgpg2/__init__.py"
one arm-revert splitgpg2.test_server.TC_Server.test_015_key_usage arm-revert-test015
one arm-revert splitgpg2.test_server.TC_Server.test_016_key_usage_restricted_encryption arm-revert-test016

# Mutation arms: each must make one of the new tests fail
tree mut-no-r "$C3"; replace_once "$ARMS/mut-no-r/splitgpg2/__init__.py" "refuse_wrong_key_usage(b'er')" "refuse_wrong_key_usage(b'e')"
one mut-no-r splitgpg2.test_server.TC_Server.test_016_key_usage_restricted_encryption mut-no-r-test016
tree mut-no-reset "$C3"; replace_once "$ARMS/mut-no-reset/splitgpg2/__init__.py" "        await self.send_agent_command(b'RESET', None)
        self.key_capabilities = None
" "        await self.send_agent_command(b'RESET', None)
"
one mut-no-reset splitgpg2.test_server.TC_Server.test_015_key_usage mut-no-reset-test015

# Scratch checks: hidden-recipient decryption (main, fix, and a variant that
# closes the connection instead of answering an error) and signing with an
# ed25519 signing subkey (main, fix)
tree scr-filtered "$C3"; replace_once "$ARMS/scr-filtered/splitgpg2/__init__.py" "        self.fake_respond(b'ERR %d Wrong key usage' % GPGErrorCode.WrongKeyUsage)
        return True" "        raise Filtered"
for t in main c3 scr-filtered; do
    cp "$LD/work/scratch_checks.py" "$ARMS/$t/splitgpg2/scratch_checks.py"
    one "$t" splitgpg2.scratch_checks.Scratch.test_hidden_recipient_rsa "scratch-hidden-$t"
done
for t in main c3; do
    one "$t" splitgpg2.scratch_checks.Scratch.test_ed25519_signing_subkey "scratch-ed25519-$t"
done
echo "VERIFY_DONE"
