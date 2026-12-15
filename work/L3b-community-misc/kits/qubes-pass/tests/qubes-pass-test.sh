#!/bin/bash
# Runs ruddo.PassRead "get" with real pass + gpg (Debian 12 container).
# Usage: bash qubes-pass-test.sh /path/to/ruddo.PassRead
# Store: "good" decrypts; "broken" is encrypted to a key whose secret part is not in the keyring,
# so gpg fails exactly like a missing/unplugged key or a cancelled pinentry.
set -u
SVC=$1
export GNUPGHOME=$(mktemp -d) PASSWORD_STORE_DIR=$(mktemp -d)
gen() { gpg --batch --quiet --passphrase '' --quick-gen-key "$1" default default never 2>/dev/null; gpg --list-keys --with-colons "$1" | awk -F: '/^fpr/{print $10; exit}'; }
K1=$(gen "Store Key <store@example.org>")
K2=$(gen "Gone Key <gone@example.org>")
pass init "$K1" >/dev/null
echo "hunter2" | pass insert -e good >/dev/null
PASSWORD_STORE_KEY=$K2 sh -c 'echo "s3cret" | gpg --batch --yes -e -r "$PASSWORD_STORE_KEY" -o "$PASSWORD_STORE_DIR/broken.gpg"' 2>/dev/null
gpg --batch --yes --delete-secret-keys "$K2" 2>/dev/null

b64() { printf %s "$1" | base64; }
run() { { b64 get; b64 "$1"; } | bash "$SVC" >/tmp/out 2>/tmp/err; echo $?; }
fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS $1 (exit $2)"; else echo "FAIL $1 (exit $2, want $3)"; fail=1; fi; }

rc=$(run good); check "get good: prints password, exit 0" "$rc/$(cat /tmp/out)" "0/hunter2"
rc=$(run missing); check "get missing: exit 8 (not in store)" "$rc" "8"
rc=$(run broken); echo "  exit=$rc stderr: $(head -c 160 /tmp/err | tr '\n' ' ')"
check "get broken (gpg cannot decrypt): non-zero exit, no output" "$( [ "$rc" != 0 ] && echo nonzero || echo 0)/$(cat /tmp/out)" "nonzero/"
echo "RESULT: $([ $fail = 0 ] && echo ALL PASS || echo SOME FAIL)"
