#!/bin/bash
# usage: derivative_key.sh TREE SCRIPT VARPREFIX KEYFILE
# Runs the key check of a Whonix or Kicksecure 04_install_qubes_post.sh with
# a derivative.asc that holds the pinned key, the pinned key plus an extra
# key, and only a wrong key.
# shellcheck disable=SC2034
set -u
tree=$(readlink -f "$1")
script=$2
prefix=$3
keyfile=$tree/$4
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pinned=916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA

# throwaway key made in its own GnuPG home, so that the checks start clean
mkdir -m 700 "$work/keygen"
GNUPGHOME="$work/keygen" gpg --batch --quiet --passphrase '' --quick-generate-key 'Extra Key <extra@example.invalid>' ed25519 sign never 2>/dev/null
GNUPGHOME="$work/keygen" gpg --batch --armor --export 'extra@example.invalid' > "$work/extra.asc"
mkdir -m 700 "$work/gnupg"
export GNUPGHOME="$work/gnupg"

# the block of the script that checks the key file
sed -n '/^   ## Sanity test/,/^fi$/p' "$tree/$script" | sed '$d' > "$work/block.sh"

check() {
    local keyfile_under_test=$1
    (
        set -e
        chroot_cmd() { "$@"; }
        error() { echo "ERROR: $*" >&2; }
        apt_target_key=$keyfile_under_test
        eval "${prefix}_signing_key_fingerprint=$pinned"
        # shellcheck disable=SC1090
        . "$work/block.sh"
    ) >"$work/out.log" 2>&1
}

report() {
    # not in an if condition, so that set -e works as in the build script
    check "$2"
    rc=$?
    if [ "$rc" -eq 0 ]; then echo "$1: accepted"; else echo "$1: REJECTED"; fi
}

cp "$keyfile" "$work/pinned.asc"
cat "$keyfile" "$work/extra.asc" > "$work/pinned-and-extra.asc"
report "key file with only the pinned key" "$work/pinned.asc"
report "key file with the pinned key and an extra key" "$work/pinned-and-extra.asc"
report "key file with only an unpinned key" "$work/extra.asc"
