#!/bin/bash
# Shows that utils/update-qubes-builder of qubes-builderv2-github never merges
# a commit that the maintainers' keyring does not trust, whatever the caller
# does with its exit status.
#
# github-command.py starts the script in the background and ignores how it
# ends. That is harmless only if the script checks the signature before it
# merges. It does: verify_git_obj runs on FETCH_HEAD, and the merge follows
# only when the check passes. The script runs here against a local origin and
# a keyring with one test key that is trusted ultimately, on a branch and on
# a detached HEAD.
#
# usage: update-qubes-builder.sh CHECKOUT
#   CHECKOUT is a checkout of qubes-builderv2-github. It is only read.
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT}"
checkout="$(cd "$checkout" && pwd)"
tmp="$(mktemp -d)" || exit 2
trap 'gpgconf --homedir "$tmp/home/.config/qubes-builder-github/builder-maintainers-keyring" --kill all 2> /dev/null; gpgconf --homedir "$tmp/other" --kill all 2> /dev/null; rm -rf "$tmp"' EXIT
export HOME="$tmp/home" LC_ALL=C GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
keyring="$HOME/.config/qubes-builder-github/builder-maintainers-keyring"
mkdir -p "$keyring" "$tmp/other"
chmod 700 "$keyring" "$tmp/other"

failures=0
check() {
    local name="$1" want="$2" got="$3"
    if [[ "$got" == "$want" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got \"$got\", want \"$want\""
        failures=$((failures + 1))
    fi
}

gen_key() { # HOMEDIR NAME: prints the fingerprint of a new key
    gpg --homedir "$1" --batch --quiet --passphrase '' --quick-generate-key "$2 <$2@example.invalid>" ed25519 sign never 2> /dev/null
    gpg --homedir "$1" --with-colons --list-keys "$2" 2> /dev/null | awk -F: '/^fpr/ { print $10; exit }'
}
fpr="$(gen_key "$keyring" maintainer)"
echo "$fpr:6:" | gpg --homedir "$keyring" --batch --import-ownertrust 2> /dev/null
other_fpr="$(gen_key "$tmp/other" stranger)"

git init -q --bare -b main "$tmp/origin.git"
git clone -q "$tmp/origin.git" "$tmp/seed" 2> /dev/null
git -C "$tmp/seed" config user.name seed
git -C "$tmp/seed" config user.email seed@example.invalid
git -C "$tmp/seed" checkout -q -b main
echo 1 > "$tmp/seed/file"
git -C "$tmp/seed" add file
# commit_to_origin KEYDIR FPR MESSAGE: a commit on main, signed with FPR from KEYDIR, or unsigned
commit_to_origin() {
    echo "$3" >> "$tmp/seed/file"
    if [[ -n "$2" ]]; then
        GNUPGHOME="$1" git -C "$tmp/seed" -c gpg.program=gpg commit -q -a -S"$2" -m "$3"
    else
        git -C "$tmp/seed" commit -q -a --no-gpg-sign -m "$3"
    fi
    git -C "$tmp/seed" push -q origin main
}
commit_to_origin "$keyring" "$fpr" "trusted start"
git clone -q "$tmp/origin.git" "$tmp/builder" 2> /dev/null
git -C "$tmp/builder" config user.name builder
git -C "$tmp/builder" config user.email builder@example.invalid
start="$(git -C "$tmp/builder" rev-parse HEAD)"

update() { # ARGS...: runs the script on the builder, status in $rc
    (cd "$tmp/builder" && bash "$checkout/utils/update-qubes-builder" "$tmp/builder" > "$tmp/update.out" 2>&1)
    rc=$?
}

commit_to_origin "" "" "unsigned"
update
check "an unsigned commit: the script fails" "1" "$rc"
check "an unsigned commit: nothing is merged" "$start" "$(git -C "$tmp/builder" rev-parse HEAD)"

commit_to_origin "$tmp/other" "$other_fpr" "signed by a stranger"
update
check "a commit signed by a key outside the keyring: the script fails" "1" "$rc"
check "a commit signed by a key outside the keyring: nothing is merged" "$start" "$(git -C "$tmp/builder" rev-parse HEAD)"

git -C "$tmp/builder" checkout -q --detach
update
check "a detached HEAD and an untrusted commit: nothing is merged" "$start" "$(git -C "$tmp/builder" rev-parse HEAD)"
git -C "$tmp/builder" checkout -q main

commit_to_origin "$keyring" "$fpr" "signed by the maintainer"
update
check "a commit signed by the maintainer: the script succeeds" "0" "$rc"
check "a commit signed by the maintainer: it is merged" "$(git -C "$tmp/origin.git" rev-parse main)" "$(git -C "$tmp/builder" rev-parse HEAD)"

[[ "$failures" -eq 0 ]]
