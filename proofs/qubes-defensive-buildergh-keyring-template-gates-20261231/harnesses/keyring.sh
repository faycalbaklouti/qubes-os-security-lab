#!/bin/bash
# usage: keyring.sh TREE old|new
# Runs the three key management scenarios against the keyring refresh code of
# a qubes-builderv2-github tree and prints one result line per scenario.
set -u
tree=$(readlink -f "$1")
mode=$2
here=$(dirname "$(readlink -f "$0")")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/keys"
cp "$here/fake_sq.sh" "$work/bin/sq"
chmod +x "$work/bin/sq"
export PATH="$work/bin:$PATH" HOME="$work"
keyring="$work/config/trusted-keys-for-commands.gpg"
keys="$work/keys"
printf 'key maint1\n' > "$keys/maint1.asc"
printf 'key maint2\n' > "$keys/maint2.asc"

refresh() {
    if [ "$mode" = old ]; then
        # the block of rpc-services/qubesbuilder.ProcessGithubCommand before the change
        scripts_dir="$work" keyring_path="$keyring" bash -c "
            $(sed -n '/^# import new keys/,/^fi$/p' "$tree/rpc-services/qubesbuilder.ProcessGithubCommand")
        " >/dev/null 2>&1
    else
        bash -c '. "$1/lib/functions.sh" && refresh_trusted_keyring "$2" "$3"' \
            bash "$tree" "$keyring" "$keys" >/dev/null 2>&1
    fi
}

# The old code only merges when the keys directory is newer than the keyring.
age_keyring() { [ -e "$keyring" ] && touch -d '10 minutes ago' "$keyring"; return 0; }

# 1. first run, no keyring and no config directory yet
mkdir -p "$work/config"
refresh
if [ -s "$keyring" ]; then echo "first run: keyring created"; else echo "first run: NO KEYRING, commands cannot be verified"; fi

# 2. maintainer key file removed from the keys directory
cat "$keys"/*.asc | sort -u > "$keyring"
age_keyring
rm "$keys/maint2.asc"
refresh
if grep -q 'key maint2' "$keyring"; then echo "removed key: STILL TRUSTED"; else echo "removed key: no longer trusted"; fi

# 3. key file replaced by a revoked version, keys directory time unchanged
age_keyring
dir_time=$(stat -c %y "$keys")
printf 'key maint1 revoked\n' > "$keys/maint1.asc"
touch -d "$dir_time" "$keys"
touch -d '10 minutes ago' "$keys"
touch -d 'now' "$keyring"
refresh
if grep -q 'key maint1 revoked' "$keyring"; then echo "replaced key: update applied"; else echo "replaced key: UPDATE SKIPPED, old key stays trusted"; fi
