#!/bin/sh
# How GnuPG reports a Literal Data packet (gpg --store) passed to --decrypt.
set -u
H=$(mktemp -d); export GNUPGHOME="$H"; chmod 700 "$H"
gpg --batch --list-keys >/dev/null 2>&1   # create keybox first so later stderr is clean
printf 'literal-check' | gpg --batch --store > "$H/lit.gpg"
od -An -tx1 -N2 "$H/lit.gpg" | sed 's/^/first bytes:/'
gpg --batch --no-tty --status-fd 3 --decrypt "$H/lit.gpg" 3>"$H/status" 2>"$H/stderr" >"$H/out"; echo "gpg --decrypt rc=$?"
printf 'stdout=%s\n' "$(cat "$H/out")"
printf 'stderr_bytes=%s\n' "$(wc -c < "$H/stderr")"; cat "$H/stderr"
echo '--- status-fd:'; cat "$H/status"
grep -c 'DECRYPTION_KEY\|DECRYPTION_OKAY' "$H/status" | sed 's/^/DECRYPTION_KEY_or_OKAY_records=/'
rm -rf "$H"
