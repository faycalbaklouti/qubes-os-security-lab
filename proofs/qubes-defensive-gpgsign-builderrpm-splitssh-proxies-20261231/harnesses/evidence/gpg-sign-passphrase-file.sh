#!/bin/bash
# Shows what ignoring gpg.conf costs: a key qube that unlocks a key with a
# passphrase through gpg.conf (pinentry-mode loopback and passphrase-file, the
# way qubes-app-linux-split-gpg2 suggests for a key with a passphrase) signs
# with the service before the fix and cannot after it, because gpg then asks
# a pinentry that has no screen.
#
# usage: gpg-sign-passphrase-file.sh CHECKOUT
#   CHECKOUT is a checkout of qubes-app-linux-gpg-sign. It is only read.
# Prints "works" or "fails" and exits 0, or exits 2 if it cannot run.

checkout="${1:?usage: $0 CHECKOUT}"
checkout="$(cd "$checkout" && pwd)"
tmp="$(mktemp -d)" || exit 2
export GNUPGHOME="$tmp/gh"
export LC_ALL=C
cleanup() {
    gpgconf --kill all 2> /dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT
mkdir -m 0700 "$GNUPGHOME"

make -C "$checkout" "BUILDDIR=$tmp/build" "CC=${CC:-gcc} -fsanitize=address,undefined" \
    'CFLAGS=-Werror -U_FORTIFY_SOURCE' all > "$tmp/build.log" 2>&1 || { cat "$tmp/build.log"; exit 2; }

printf 'secretpw\n' > "$tmp/passphrase"
gpg --batch --quiet --pinentry-mode loopback --passphrase secretpw \
    --quick-generate-key 'Key P <p@example.invalid>' ed25519 sign never 2> /dev/null || exit 2
fpr="$(gpg --with-colons --list-keys 'Key P' 2> /dev/null | awk -F: '/^fpr/ { print $10; exit }')"
printf 'pinentry-mode loopback\npassphrase-file %s\n' "$tmp/passphrase" > "$GNUPGHOME/gpg.conf"
gpgconf --kill gpg-agent

if printf 'hello\n' | ASAN_OPTIONS=detect_leaks=1 "$tmp/build/qubes.GpgArmorSign" "$fpr" > "$tmp/signature" 2> /dev/null &&
    [[ -s "$tmp/signature" ]]; then
    echo works
else
    echo fails
fi
