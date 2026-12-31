#!/bin/bash
# Shows how the real gpg treats the special file name -&N, to compare it with
# gpg-client-wrapper. Needs gpg. It only uses a temporary GNUPGHOME.
#
# Expected, and checked here:
#   - gpg rejects "-&N" as an input file unless it comes after "--"
#   - gpg writes to file descriptor N for "-o -&N" and creates no file
# Exit status: 0 if gpg behaves as listed, 1 otherwise.

command -v gpg > /dev/null || { echo "SKIP: gpg is not installed"; exit 0; }
tmp="$(mktemp -d)" || exit 2
export GNUPGHOME="$tmp/home" LC_ALL=C
trap 'gpgconf --kill gpg-agent 2> /dev/null; rm -rf "$tmp"' EXIT
mkdir -m 700 "$GNUPGHOME" "$tmp/cwd"
cd "$tmp/cwd" || exit 2

gpg --batch --pinentry-mode loopback --passphrase '' \
    --quick-gen-key test@localhost rsa2048 sign never > /dev/null 2>&1
echo hello > data.txt
gpg --batch --detach-sign -o data.sig data.txt 2> /dev/null

failures=0
check() {
    if [[ "$2" == "$3" ]]; then echo "PASS $1"; else echo "FAIL $1: got $3, want $2"; failures=$((failures + 1)); fi
}

gpg --batch --enable-special-filenames --verify '-&3' '-&4' 3< data.sig 4< data.txt > /dev/null 2>&1
check "--verify -&3 -&4 without -- is rejected (exit status 2)" 2 "$?"

gpg --batch --enable-special-filenames --verify -- '-&3' '-&4' 3< data.sig 4< data.txt > /dev/null 2>&1
check "--verify -- -&3 -&4 works (exit status 0)" 0 "$?"

gpg --batch --enable-special-filenames -o '-&5' --export 5> out5 2> /dev/null
check "-o -&5 exits with 0" 0 "$?"
check "-o -&5 writes to descriptor 5" yes "$([[ -s out5 ]] && echo yes || echo no)"
check "-o -&5 creates no file named -&5" 0 "$(find . -maxdepth 1 -name '-&5' | wc -l)"

[[ "$failures" -eq 0 ]]
