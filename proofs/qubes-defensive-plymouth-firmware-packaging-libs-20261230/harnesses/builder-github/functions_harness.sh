#!/bin/bash
# Runs read_stdin_command_and_verify_signature() of lib/functions.sh and
# upload-release-status of REPO_DIR in a sandbox.
#
# The sandbox has its own GnuPG home with two throwaway keys, a gpgv2 that
# calls gpgv, and stubs for ssh, scp, make and hostname that only record how
# they were called. A command file is signed with gpg --clearsign and given to
# the function on standard input.
#
# REPO_DIR    checkout of qubes-builder-github
# VERIFY_TMP  scratch directory
SB="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/functionsXXXXXX")"
cleanup() {
    GNUPGHOME="$SB/gnupg" gpgconf --kill all > /dev/null 2>&1
    rm -rf "$SB"
}
trap cleanup EXIT
FAILED=0
result() {
    if [ "$1" = ok ]; then echo "    ok     $2"; else echo "    FAIL   $2"; [ -n "$3" ] && echo "         ${3//$SB/<sandbox>}"; FAILED=$((FAILED + 1)); fi
}

mkdir -p "$SB/gnupg" "$SB/bin" "$SB/home/.ssh" "$SB/home/.config/qubes-builder-github" "$SB/lib" "$SB/templates" "$SB/builder"
chmod 700 "$SB/gnupg"
export GNUPGHOME="$SB/gnupg"
GPG=(gpg --batch --quiet --pinentry-mode loopback --passphrase '')
for n in one two; do
    "${GPG[@]}" --quick-gen-key "Test $n <$n@example.invalid>" ed25519 sign never 2> /dev/null
done
FPR_ONE="$(gpg --with-colons --list-keys one@example.invalid 2> /dev/null | awk -F: '$1 == "fpr" { print $10; exit }')"
FPR_TWO="$(gpg --with-colons --list-keys two@example.invalid 2> /dev/null | awk -F: '$1 == "fpr" { print $10; exit }')"
gpg --batch --export one@example.invalid two@example.invalid > "$SB/keyring.gpg"

printf '#!/bin/sh\nexec gpgv "$@"\n' > "$SB/bin/gpgv2"
printf '#!/bin/sh\nexit 0\n' > "$SB/bin/ssh"
printf '#!/bin/sh\necho builder-host\n' > "$SB/bin/hostname"
printf '#!/bin/sh\necho report\n' > "$SB/bin/make"
# scp records its first argument and removes a report that it was given
cat > "$SB/bin/scp" <<EOF
#!/bin/sh
echo "\$1" >> "$SB/scp-calls"
case "\$1" in *-status.html) rm -f "\$1" ;; esac
EOF
chmod +x "$SB"/bin/*
export PATH="$SB/bin:$PATH"

# read INPUT [TMPDIR]: runs the function on the file INPUT, with the temporary directory
# below TMPDIR. The status goes to $SB/status, the output file and the signer to $SB/command and $SB/signer.
read_command() {
    rm -f "$SB/command" "$SB/signer" "$SB/status"
    mkdir -p "${2:-$SB/tmp}"
    HOME="$SB/home" TMPDIR="${2:-$SB/tmp}" sh -c '
        . "$1/lib/functions.sh"
        read_stdin_command_and_verify_signature "$2" "$3" signer < "$4"
        echo $? > "$5"
        echo "$signer" > "$6"' sh "$REPO_DIR" "$SB/keyring.gpg" "$SB/command" "$1" "$SB/status" "$SB/signer" > /dev/null 2>&1
    echo $? > "$SB/exit"
}
# sign TEXT KEY...: clear-signs TEXT with the keys into $SB/signed
sign() {
    local text="$1" args=() k
    shift
    for k in "$@"; do args+=(-u "$k"); done
    printf '%s\n' "$text" | "${GPG[@]}" "${args[@]}" --clearsign > "$SB/signed" 2> /dev/null
}
verified() {
    [ "$(cat "$SB/exit")" = 0 ] && [ "$(cat "$SB/status" 2> /dev/null)" = 0 ]
}

sign "Upload core-admin abc r4.3 current repo" "$FPR_ONE"
read_command "$SB/signed"
if verified && [ "$(cat "$SB/command")" = "Upload core-admin abc r4.3 current repo" ] && [ "$(cat "$SB/signer")" = "$FPR_ONE" ]; then
    result ok "a command with one signature is read and its signer is set"
else
    result fail "a command with one signature is read and its signer is set" "exit $(cat "$SB/exit"), status $(cat "$SB/status" 2> /dev/null), signer $(cat "$SB/signer" 2> /dev/null)"
fi

sign "Upload core-admin abc r4.3 current repo" "$FPR_ONE"
sed -i '/^Hash:/a Comment: second header' "$SB/signed"
read_command "$SB/signed"
if verified && [ "$(cat "$SB/command")" = "Upload core-admin abc r4.3 current repo" ]; then
    result ok "a signed message with a second armor header is accepted"
else
    result fail "a signed message with a second armor header is accepted" "exit $(cat "$SB/exit"), file $(cat "$SB/command" 2> /dev/null)"
fi

sign "-dash first line" "$FPR_ONE"
read_command "$SB/signed"
if verified && [ "$(cat "$SB/command")" = "-dash first line" ]; then
    result ok "a line that gpg escaped with a dash is read as it was signed"
else
    result fail "a line that gpg escaped with a dash is read as it was signed" "exit $(cat "$SB/exit"), file $(cat "$SB/command" 2> /dev/null)"
fi

sign "Upload core-admin abc r4.3 current repo" "$FPR_ONE" "$FPR_TWO"
read_command "$SB/signed"
if [ "$(cat "$SB/exit")" != 0 ] && [ ! -s "$SB/command" ] && [ ! -s "$SB/signer" ]; then
    result ok "a command that two keys signed is refused"
else
    result fail "a command that two keys signed is refused" "exit $(cat "$SB/exit"), signer $(tr '\n' ' ' < "$SB/signer" 2> /dev/null)"
fi

# the temporary directory has a space in its path
printf 'not a signed message\n' > "$SB/unsigned"
read_command "$SB/unsigned" "$SB/a b"
left="$(ls -A "$SB/a b")"
if [ -z "$left" ]; then
    result ok "the temporary directory is removed when its path has a space"
else
    result fail "the temporary directory is removed when its path has a space" "left: $left"
fi

# upload-release-status
sed -e "s|/usr/local/lib/qubes-builder-github|$SB/lib|" "$REPO_DIR/upload-release-status" > "$SB/lib/upload-release-status"
cp "$REPO_DIR/lib/functions.sh" "$SB/lib/functions.sh"
echo "r4.3=$SB/builder" > "$SB/home/.config/qubes-builder-github/builders.list"
echo "Host yum.qubes-os.org" > "$SB/home/.ssh/config"
echo page > "$SB/templates/status-1.html"
echo combine > "$SB/lib/combine-status"
mkdir -p "$SB/tmp"
HOME="$SB/home" TMPDIR="$SB/tmp" sh "$SB/lib/upload-release-status" > /dev/null 2>&1
report="$(grep -- '-status.html$' "$SB/scp-calls" 2> /dev/null | head -n 1)"
case "$report" in
    "$SB/tmp/"*) result ok "the status report is written below the temporary directory" ;;
    *) result fail "the status report is written below the temporary directory" "report: ${report:-none}" ;;
esac
# the base commit leaves the report in /tmp, so remove it
[ -n "$report" ] && rm -f "$report"

if [ "$FAILED" -eq 0 ]; then echo "    all checks passed"; else echo "    $FAILED checks failed"; fi
[ "$FAILED" -eq 0 ]
