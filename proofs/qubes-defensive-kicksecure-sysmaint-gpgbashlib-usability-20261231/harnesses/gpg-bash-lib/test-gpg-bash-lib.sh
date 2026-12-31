#!/bin/bash
# Checks gpg-bash-lib in the tree TREE with real gpg. The keys and the
# signatures are generated in a temporary directory.
#
# Usage: test-gpg-bash-lib.sh TREE

TREE=$(cd "$1" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"
WORK=$(mktemp -d /tmp/test-gpg-bash-lib.XXXXXX)
trap 'rm -rf -- "$WORK"' EXIT
export TREE WORK
mkdir "$WORK/bin"
if ! command -v safe-rm > /dev/null; then
    printf '%s\n' '#!/bin/sh' 'exec rm "$@"' > "$WORK/bin/safe-rm"
    chmod +x "$WORK/bin/safe-rm"
fi
export PATH="$WORK/bin:$PATH"
export GNUPGHOME=$WORK/gen
mkdir -m 700 "$GNUPGHOME"

MODULES=$TREE/usr/libexec/gpg-bash-lib/modules.d
SOURCE_ALL=$TREE/usr/libexec/gpg-bash-lib/source_all

# --- keys: all created 1000 days ago, so that signatures can be dated before now

KEY_TS=$(( $(date +%s) - 1000 * 86400 ))
gen() { gpg --batch --passphrase '' --faked-system-time "$KEY_TS!" "$@" > /dev/null 2>&1; }
fpr_of() { gpg --batch --with-colons --list-keys "$1" | awk -F: '$1 == "fpr" { print $10; exit }'; }
subkeys_of() {
    gpg --batch --with-colons --list-keys "$1" \
        | awk -F: '$1 == "sub" { want = 1; next } want && $1 == "fpr" { print $10; want = 0 }'
}

gen --quick-generate-key "Maintainer One <one@example.org>" ed25519 cert 20y
FPR1=$(fpr_of one@example.org)
gen --quick-add-key "$FPR1" ed25519 sign 20y
gen --quick-add-key "$FPR1" ed25519 sign 20y
mapfile -t SUBKEYS < <(subkeys_of "$FPR1")
SUB1A=${SUBKEYS[0]}
SUB1B=${SUBKEYS[1]}
gen --quick-generate-key "Maintainer Two <two@example.org>" ed25519 sign 20y
FPR2=$(fpr_of two@example.org)
gen --quick-generate-key "Alice Error-Handler Dev <alice@example.org>" ed25519 sign 20y
FPR3=$(fpr_of alice@example.org)

# sign KEY OUTPUT DATA [TIME-OFFSET-IN-SECONDS [GPG-OPTION]...]
sign() {
    local key=$1 out=$2 data=$3 offset=${4:-0}
    shift 3
    [ "$#" -gt 0 ] && shift
    gpg --batch --yes --passphrase '' --faked-system-time "$(( $(date +%s) + offset ))!" \
        --detach-sign --armor --local-user "$key" "$@" --output "$out" "$data" > /dev/null 2>&1
}
printf '%s\n' "release payload" > "$WORK/data.txt"
sign "$SUB1A!" "$WORK/sub1a.asc" "$WORK/data.txt"
sign "$SUB1B!" "$WORK/sub1b.asc" "$WORK/data.txt"
sign "$FPR2!" "$WORK/key2.asc" "$WORK/data.txt"
sign "$FPR3!" "$WORK/key3.asc" "$WORK/data.txt"
mkdir "$WORK/keys1" "$WORK/keys2" "$WORK/keys3" "$WORK/keys-bundle"
gpg --batch --export "$FPR1" > "$WORK/keys1/key.gpg"
gpg --batch --export "$FPR2" > "$WORK/keys2/key.gpg"
gpg --batch --export "$FPR3" > "$WORK/keys3/key.gpg"
gpg --batch --export "$FPR1" "$FPR2" > "$WORK/keys-bundle/bundle.gpg"

# Runs the script in $1 in a shell that has loaded the library, and prints its
# output.
lib() {
    bash -c 'gpg_bash_lib_input_script_source_dir=$TREE/usr/libexec/gpg-bash-lib/modules.d
source "$TREE/usr/libexec/gpg-bash-lib/source_all"
'"$1" 2>&1
}
# The variables that every verification sets, and the lines that print a result.
verify_inputs='gpg_bash_lib_input_data_file=$WORK/data.txt
gpg_bash_lib_input_cleanup=true
'
summary='printf "%s|%s|%s\n" "$gpg_bash_lib_output_fingerprint_in_hex" "${gpg_bash_lib_output_subkey_fingerprint_in_hex:-unset}" "$gpg_bash_lib_output_alright_status"'
alright='printf "%s\n" "$gpg_bash_lib_output_alright_status"'
fingerprint_and_alright='printf "%s|%s\n" "$gpg_bash_lib_output_fingerprint_in_hex" "$gpg_bash_lib_output_alright_status"'
last_line() { printf '%s\n' "${1##*$'\n'}"; }
contains() { [[ $1 == *"$2"* ]]; }

# --- the fingerprint of a signature made by a subkey

for pair in "sub1a:$SUB1A" "sub1b:$SUB1B"; do
    name=${pair%%:*}
    sub=${pair#*:}
    out=$(lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys1
gpg_bash_lib_input_sig_file=\$WORK/$name.asc
gpg_bash_lib_function_main_verify
$summary")
    check "$name: the fingerprint is the one of the primary key" test "$(last_line "$out")" = "$FPR1|$sub|true"
done

# --- source_all

out=$(bash -u -c 'source "$1"' _ "$SOURCE_ALL" 2>&1)
check "source_all: no unbound variable error with nounset" bash -c '[[ $1 != *"unbound variable"* ]]' _ "$out"
mkdir -p "$WORK/cwd/usr/libexec/gpg-bash-lib/modules.d"
printf '%s\n' 'CWD_MODULE_SOURCED=yes' > "$WORK/cwd/usr/libexec/gpg-bash-lib/modules.d/00_probe"
chmod +x "$WORK/cwd/usr/libexec/gpg-bash-lib/modules.d/00_probe"
out=$(cd "$WORK/cwd" && bash -c 'source "$1"; echo "sourced=${CWD_MODULE_SOURCED:-no}"' _ "$SOURCE_ALL" 2>&1)
check "source_all: a module in ./usr/libexec of the working directory is not sourced" \
    contains "$out" "sourced=no"

# --- the temporary folder

out=$(lib "mkdir() { printf 'mkdir %s\n' \"\$*\" >> \$WORK/mkdir.log; command mkdir \"\$@\"; }
$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys1
gpg_bash_lib_input_sig_file=\$WORK/sub1a.asc
gpg_bash_lib_function_main_verify
first=\$(dirname \"\$gpg_bash_lib_internal_gpg_verify_status_fd_file\")
gpg_bash_lib_function_main_verify
second=\$(dirname \"\$gpg_bash_lib_internal_gpg_verify_status_fd_file\")
printf 'first=%s\nsecond=%s\nfirst_exists=%s\nsecond_exists=%s\n' \"\$first\" \"\$second\" \
    \"\$(test -e \"\$first\" && echo yes || echo no)\" \"\$(test -e \"\$second\" && echo yes || echo no)\"")
first=$(sed -n 's/^first=//p' <<< "$out")
second=$(sed -n 's/^second=//p' <<< "$out")
check "two verifications in one shell: the second one does not reuse the deleted folder" \
    test -n "$first" -a -n "$second" -a "$first" != "$second"
check "two verifications in one shell: the library does not create the folder with mkdir" \
    test ! -e "$WORK/mkdir.log"
check "two verifications in one shell: both folders are deleted afterwards" \
    contains "$(tr '\n' ' ' <<< "$out")" "first_exists=no second_exists=no"

mkdir "$WORK/caller-tmp"
touch "$WORK/caller-tmp/stale-keyring-file"
out=$(lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys1
gpg_bash_lib_input_sig_file=\$WORK/sub1a.asc
gpg_bash_lib_input_cleanup=false
gpg_bash_lib_input_temp_folder=\$WORK/caller-tmp
gpg_bash_lib_function_main_verify
$alright")
check "a folder of the caller is cleaned before usage" test ! -e "$WORK/caller-tmp/stale-keyring-file"
check "a folder of the caller is used for the keyring" test -e "$WORK/caller-tmp/pubring.kbx"
check "a folder of the caller: the signature is verified" test "$(last_line "$out")" = true

# --- a key file with two keys

out=$(lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys-bundle
gpg_bash_lib_input_sig_file=\$WORK/key2.asc
gpg_bash_lib_function_main_verify
$alright")
check "key file with two keys: the signature of the second key is accepted" \
    test "$(last_line "$out")" = true
out=$(lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys-bundle
gpg_bash_lib_input_sig_file=\$WORK/sub1a.asc
gpg_bash_lib_function_main_verify
$alright")
check "key file with two keys: the signature of the first key is accepted" \
    test "$(last_line "$out")" = true

# --- a user ID with the word Error

out=$(lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys3
gpg_bash_lib_input_sig_file=\$WORK/key3.asc
gpg_bash_lib_function_main_verify
$alright")
check "user ID with Error: a valid signature is accepted" test "$(last_line "$out")" = true

# --- sanity checks of the status file, with a fake gpg that writes the status file

mkdir "$WORK/fakegpg" "$WORK/keys-empty"
cat > "$WORK/fakegpg/gpg" <<'EOF'
#!/bin/sh
status=
while [ $# -gt 0 ]; do
    [ "$1" = --status-file ] && status=$2
    shift
done
[ -n "$status" ] && cat -- "$STATUS_CONTENT" > "$status"
exit 0
EOF
chmod +x "$WORK/fakegpg/gpg"
VALIDSIG="[GNUPG:] VALIDSIG ${FPR1} 2026-12-01 1764547200 0 4 0 22 10 00 ${FPR1}"
fake_verify() {   # STATUS-FILE
    STATUS_CONTENT=$1 PATH="$WORK/fakegpg:$PATH" lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys-empty
gpg_bash_lib_input_sig_file=\$WORK/key2.asc
gpg_bash_lib_input_maximum_age_in_seconds=\$(( 20 * 365 * 86400 ))
gpg_bash_lib_function_main_verify
$fingerprint_and_alright"
}
printf '%s\n' "[GNUPG:] GOODSIG 0000000000000000 Test" "$VALIDSIG" > "$WORK/status-no-trust"
out=$(fake_verify "$WORK/status-no-trust")
check "missing ultimate trust: the error names the check" contains "$out" "trust_ultimate not set"
check "missing ultimate trust: there is no 'command not found'" bash -c '[[ $1 != *"command not found"* ]]' _ "$out"
printf '%s\n' "[GNUPG:] GOODSIG 0000000000000000 Test" "$VALIDSIG" "[GNUPG:] TRUST_ULTIMATE" > "$WORK/status-good"
out=$(fake_verify "$WORK/status-good")
check "status file of a good signature: accepted" test "$(last_line "$out")" = "$FPR1|true"
printf '%s\n' "[GNUPG:] ERROR check_hole_ret 33554437" "[GNUPG:] GOODSIG 0000000000000000 Test" "$VALIDSIG" \
    "[GNUPG:] TRUST_ULTIMATE" > "$WORK/status-error"
out=$(fake_verify "$WORK/status-error")
check "status keyword ERROR: the signature is rejected" test "$(last_line "$out")" = "|false"
printf '%s\n' "[GNUPG:] NOTATION_NAME file@name" "[GNUPG:] NOTATION_DATA data.txt%00evil" \
    "[GNUPG:] GOODSIG 0000000000000000 Test" "$VALIDSIG" "[GNUPG:] TRUST_ULTIMATE" > "$WORK/status-nul"
out=$(STATUS_CONTENT=$WORK/status-nul PATH="$WORK/fakegpg:$PATH" lib "$verify_inputs gpg_bash_lib_input_key_import_dir=\$WORK/keys-empty
gpg_bash_lib_input_sig_file=\$WORK/key2.asc
gpg_bash_lib_input_file_name_enforce=true
gpg_bash_lib_input_maximum_age_in_seconds=\$(( 20 * 365 * 86400 ))
gpg_bash_lib_function_main_verify
$alright")
check "file@name with %00: the name does not match the file" test "$(last_line "$out")" = false

# --- the file name notation

printf '%s\n' "spaced file name" > "$WORK/my report.txt"
sign "$SUB1A!" "$WORK/my report.txt.asc" "$WORK/my report.txt" 0 --sig-notation "file@name=my report.txt"
out=$(lib "gpg_bash_lib_input_data_file=\$WORK/'my report.txt'
gpg_bash_lib_input_sig_file=\$WORK/'my report.txt.asc'
gpg_bash_lib_input_key_import_dir=\$WORK/keys1
gpg_bash_lib_input_file_name_enforce=true
gpg_bash_lib_input_cleanup=true
gpg_bash_lib_function_main_verify
printf '%s|%s|%s\n' \"\${gpg_bash_lib_output_notation[file@name]}\" \"\$gpg_bash_lib_output_file_name_tampering\" \"\$gpg_bash_lib_output_alright_status\"")
check "file@name with a space: the notation is decoded, no tampering" \
    test "$(last_line "$out")" = "my report.txt|false|true"

# --- the ERR trap

out=$(lib 'gpg_bash_lib_function_init; gpg_bash_lib_function_deinit; trap -p ERR; echo end')
check "deinit: no ERR trap before, none after" test "$out" = end
out=$(lib "trap 'echo previous' ERR; gpg_bash_lib_function_init; gpg_bash_lib_function_deinit; trap -p ERR")
check "deinit: an earlier ERR trap is restored" test "$out" = "trap -- 'echo previous' ERR"

# --- verify_bitcoind

EXAMPLE=$TREE/usr/share/doc/gpg-bash-lib/examples/verify_bitcoind
ARCHIVE=bitcoin-22.0-x86_64-linux-gnu.tar.gz

# bitcoind_case NAME LISTED(yes|no|wrong) TRUSTED-HASHES MIN-CONFIRM SIGNER...
# A signer is KEY:TIME-OFFSET-IN-SECONDS. Prints the exit status of the example.
bitcoind_case() {
    local name=$1 listed=$2 trusted=$3 min=$4 dir signer n=0
    shift 4
    dir=$WORK/btc-$name
    mkdir -p "$dir/keys"
    printf '%s\n' "archive bytes" > "$dir/$ARCHIVE"
    case $listed in
        yes) (cd "$dir" && sha256sum "$ARCHIVE" > SHA256SUMS) ;;
        no) printf '%s\n' "$(printf 'other' | sha256sum | cut -d' ' -f1)  README.txt" > "$dir/SHA256SUMS" ;;
        wrong) printf '%s\n' "$(printf 'other' | sha256sum | cut -d' ' -f1)  $ARCHIVE" > "$dir/SHA256SUMS" ;;
    esac
    cp "$WORK/keys1/key.gpg" "$dir/keys/one.gpg"
    cp "$WORK/keys2/key.gpg" "$dir/keys/two.gpg"
    : > "$dir/SHA256SUMS.asc"
    for signer in "$@"; do
        n=$((n + 1))
        sign "${signer%%:*}!" "$dir/sig$n.asc" "$dir/SHA256SUMS" "${signer##*:}"
        cat "$dir/sig$n.asc" >> "$dir/SHA256SUMS.asc"
    done
    sed -e "s|^bitcoind_folder=.*|bitcoind_folder=\"$dir\"|" \
        -e "s|^bitcoind_keys_folder=.*|bitcoind_keys_folder='$dir/keys'|" \
        -e "s|^bitcoind_trusted_key_hashes=.*|bitcoind_trusted_key_hashes=($trusted)|" \
        -e "s|^bitcoind_untrusted_key_hashes=.*|bitcoind_untrusted_key_hashes=()|" \
        -e "s|^bitcoind_min_confirm=.*|bitcoind_min_confirm=$min|" \
        -e "s|source \"/usr/libexec/gpg-bash-lib/source_all\"|gpg_bash_lib_input_script_source_dir=\"$MODULES\"; source \"$SOURCE_ALL\"|" \
        "$EXAMPLE" > "$dir/verify_bitcoind"
    bash "$dir/verify_bitcoind" > "$dir/out.log" 2>&1
    echo $?
}
primary_keys=$(for key in "$TREE"/usr/share/gpg-bash-lib/misc/bitcoind-pub-keys.d/*.gpg; do
    gpg --batch --no-options --with-colons --import-options show-only,import-minimal --import "$key" 2> /dev/null \
        | awk -F: '$1 == "pub" { want = 1; next } want && $1 == "fpr" { print $10; want = 0 }'
done)
unknown_trusted=$(sed -n "s/^bitcoind_trusted_key_hashes=(\(.*\))$/\1/p" "$EXAMPLE" | tr -d "'" | tr ' ' '\n' \
    | grep -vxF -f <(printf '%s\n' "$primary_keys"))
check "verify_bitcoind: every trusted hash is the primary key of a shipped key (unknown: $unknown_trusted)" \
    test -z "$unknown_trusted"
TRUSTED1="'$FPR1'"
TRUSTED2="'$FPR2'"
check "verify_bitcoind: valid signature and a listed archive pass" \
    test "$(bitcoind_case good yes "$TRUSTED2" 0 "$FPR2:0")" = 0
check "verify_bitcoind: a SHA256SUMS without a line for the archive fails" \
    test "$(bitcoind_case unlisted no "$TRUSTED2" 0 "$FPR2:0")" != 0
check "verify_bitcoind: a wrong checksum fails" \
    test "$(bitcoind_case wrong wrong "$TRUSTED2" 0 "$FPR2:0")" != 0
check "verify_bitcoind: a signature that is dated ten days ahead does not count" \
    test "$(bitcoind_case future yes "$TRUSTED2" 0 "$FPR2:$((10 * 86400))")" != 0
check "verify_bitcoind: a signature that is 400 days old still counts" \
    test "$(bitcoind_case old yes "$TRUSTED2" 0 "$FPR2:$((-400 * 86400))")" = 0
check "verify_bitcoind: a trusted primary key counts when its subkey signed" \
    test "$(bitcoind_case subkey yes "$TRUSTED1" 0 "$SUB1A:0")" = 0
check "verify_bitcoind: two subkeys of one primary key count once" \
    test "$(bitcoind_case twice yes "" 2 "$SUB1A:0" "$SUB1B:0")" != 0

finish
