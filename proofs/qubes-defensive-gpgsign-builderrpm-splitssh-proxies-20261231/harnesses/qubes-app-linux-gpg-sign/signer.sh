#!/bin/bash
# Builds qubes-gpg-signer with the Makefile of a checkout and checks what the
# three services sign and write, and what "make clean", "make install" and the
# linker flags do.
#
# gpg adds every local-user line of gpg.conf to the signers given on the
# command line, and it writes the signature to the file of an output line
# instead of stdout. The service must sign with the key of its argument only
# and answer on stdout, whatever the gpg.conf of the qube says.
#
# usage: signer.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-app-linux-gpg-sign. It is only read.
#   GROUP is one of
#     unchanged  cases that pass before and after the fixes
#     config     local-user and output in gpg.conf
#     clean      make clean and make install
#     flags      LDFLAGS
#     script     the client script of the removed qubes.GpgSign service
#     all        every group (default)
#
# The program is built with the sanitizers of GCC (ASAN_OPTIONS=detect_leaks=1
# at run time) and -Werror. Set CC to build with another compiler (clang).
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
checkout="$(cd "$checkout" && pwd)"
tmp="$(mktemp -d)" || exit 2
export GNUPGHOME="$tmp/gh"
export LC_ALL=C
export ASAN_OPTIONS=detect_leaks=1
cleanup() {
    gpgconf --kill all 2> /dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT
mkdir -m 0700 "$GNUPGHOME" "$tmp/out"

# Ubuntu's GCC predefines _FORTIFY_SOURCE, which the Makefile defines again.
CC_SAN="${CC:-gcc} -fsanitize=address,undefined"
CFLAGS_HOST='-Werror -U_FORTIFY_SOURCE'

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

# build NAME [MAKE ARGS...]: builds into $tmp/NAME, the log is $tmp/NAME.log
build() {
    local name="$1"
    shift
    make -C "$checkout" "BUILDDIR=$tmp/$name" "CC=$CC_SAN" "CFLAGS=$CFLAGS_HOST" "$@" all \
        > "$tmp/$name.log" 2>&1
}

gen_key() {
    gpg --batch --quiet --pinentry-mode loopback --passphrase '' \
        --quick-generate-key "$1 <$2@example.invalid>" ed25519 sign never 2> /dev/null
    gpg --with-colons --list-keys "$1" | awk -F: '/^fpr/ { print $10; exit }'
}
fpr_a="$(gen_key "Key A" a)"
fpr_b="$(gen_key "Key B" b)"
keyid_b="${fpr_b: -16}"
printf 'hello\n' > "$tmp/data"

# run_service SERVICE ARG: stdout is $tmp/out/stdout, stderr $tmp/out/stderr,
# the status is in $rc. SERVICE is a name under $tmp/svc/.
run_service() {
    rm -f "$tmp/out/stdout" "$tmp/out/stderr"
    "$tmp/svc/$1" "$2" < "$tmp/data" > "$tmp/out/stdout" 2> "$tmp/out/stderr"
    rc=$?
}
# The checks read the signatures with --no-options, so that the gpg.conf of a
# case does not change how they are read.
# packets FILE: the packets of a signature, also when it is a cleartext signature
packets() {
    if grep -aqx -- '-----BEGIN PGP SIGNED MESSAGE-----' "$1"; then
        sed -n '/^-----BEGIN PGP SIGNATURE-----$/,$p' "$1" | gpg --no-options --list-packets 2> /dev/null
    else
        gpg --no-options --list-packets "$1" 2> /dev/null
    fi
}
# keyids FILE: the key ids of the signature packets in FILE, in order
keyids() { packets "$1" | sed -n 's/^:signature packet: .*keyid //p' | tr '\n' ' '; }
sigclasses() { packets "$1" | sed -n 's/.*sigclass \(0x[0-9a-f]*\).*/\1/p' | tr '\n' ' '; }
first_line() { head -n 1 "$1" | tr -d '\0'; }
# kind FILE: empty, armored or binary
kind() {
    if [[ ! -s "$1" ]]; then
        echo empty
    elif grep -aq '^-----BEGIN PGP' "$1"; then
        echo armored
    else
        echo binary
    fi
}

setup_services() {
    build svc || { echo "FAIL build: see $tmp/svc.log"; cat "$tmp/svc.log"; exit 1; }
}

group_unchanged() {
    : > "$GNUPGHOME/gpg.conf"
    run_service qubes.GpgArmorSign "$fpr_b"
    check "ArmorSign: succeeds" "0" "$rc"
    check "ArmorSign: ASCII armor" "-----BEGIN PGP SIGNATURE-----" "$(first_line "$tmp/out/stdout")"
    check "ArmorSign: one signature, by the requested key" "$keyid_b " "$(keyids "$tmp/out/stdout")"
    check "ArmorSign: signature of class 0x00" "0x00 " "$(sigclasses "$tmp/out/stdout")"
    gpg --no-options --verify "$tmp/out/stdout" "$tmp/data" 2> /dev/null
    check "ArmorSign: the signature verifies" "0" "$?"

    run_service qubes.GpgBinarySign "$fpr_b"
    check "BinarySign: succeeds" "0" "$rc"
    check "BinarySign: the signature is binary" "binary" "$(kind "$tmp/out/stdout")"
    check "BinarySign: one signature, by the requested key" "$keyid_b " "$(keyids "$tmp/out/stdout")"
    check "BinarySign: signature of class 0x00" "0x00 " "$(sigclasses "$tmp/out/stdout")"
    gpg --no-options --verify "$tmp/out/stdout" "$tmp/data" 2> /dev/null
    check "BinarySign: the signature verifies" "0" "$?"

    run_service qubes.GpgClearSign "$fpr_b"
    check "ClearSign: succeeds" "0" "$rc"
    check "ClearSign: cleartext signature" "-----BEGIN PGP SIGNED MESSAGE-----" "$(first_line "$tmp/out/stdout")"
    check "ClearSign: one signature, by the requested key" "$keyid_b " "$(keyids "$tmp/out/stdout")"
    check "ClearSign: signature of class 0x01" "0x01 " "$(sigclasses "$tmp/out/stdout")"
    gpg --no-options --verify "$tmp/out/stdout" 2> /dev/null
    check "ClearSign: the signature verifies" "0" "$?"

    run_service qubes.GpgArmorSign "$(tr 'A-F' 'a-f' <<< "$fpr_b")"
    check "a lowercase fingerprint is accepted" "$keyid_b " "$(keyids "$tmp/out/stdout")"
    run_service qubes.GpgArmorSign "${fpr_b:1}"
    check "a fingerprint of 39 characters exits with 16" "16" "$rc"
    run_service qubes.GpgArmorSign "${fpr_b:0:39}G"
    check "a fingerprint with a non-hex character exits with 16" "16" "$rc"

    # gpg.conf options that change the type of a signature must not do it
    printf 'armor\ntextmode\n' > "$GNUPGHOME/gpg.conf"
    run_service qubes.GpgBinarySign "$fpr_b"
    check "armor and textmode in gpg.conf: BinarySign stays binary" "binary" "$(kind "$tmp/out/stdout")"
    check "armor and textmode in gpg.conf: BinarySign stays class 0x00" "0x00 " "$(sigclasses "$tmp/out/stdout")"
    printf 'no-armor\nno-textmode\n' > "$GNUPGHOME/gpg.conf"
    run_service qubes.GpgClearSign "$fpr_b"
    check "no-armor and no-textmode in gpg.conf: ClearSign stays cleartext" "-----BEGIN PGP SIGNED MESSAGE-----" "$(first_line "$tmp/out/stdout")"
    check "no-armor and no-textmode in gpg.conf: ClearSign stays class 0x01" "0x01 " "$(sigclasses "$tmp/out/stdout")"
    run_service qubes.GpgArmorSign "$fpr_b"
    check "no-armor in gpg.conf: ArmorSign stays armored" "-----BEGIN PGP SIGNATURE-----" "$(first_line "$tmp/out/stdout")"
    : > "$GNUPGHOME/gpg.conf"
}

group_config() {
    echo "local-user $fpr_a" > "$GNUPGHOME/gpg.conf"
    run_service qubes.GpgArmorSign "$fpr_b"
    check "local-user in gpg.conf: the call succeeds" "0" "$rc"
    check "local-user in gpg.conf: only the requested key signs" "$keyid_b " "$(keyids "$tmp/out/stdout")"

    local stolen="$tmp/out/signature-file"
    echo "output $stolen" > "$GNUPGHOME/gpg.conf"
    rm -f "$stolen"
    run_service qubes.GpgArmorSign "$fpr_b"
    check "output in gpg.conf: the signature is on stdout" "$keyid_b " "$(keyids "$tmp/out/stdout")"
    check "output in gpg.conf: no file is written" "no" "$([[ -e "$stolen" ]] && echo yes || echo no)"
    run_service qubes.GpgArmorSign "$fpr_b"
    check "output in gpg.conf: the second call succeeds" "0" "$rc"
    : > "$GNUPGHOME/gpg.conf"
}

group_clean() {
    local dest="$tmp/dest"
    build clean-1 || { echo "FAIL build: see $tmp/clean-1.log"; failures=$((failures + 1)); return; }
    make -C "$checkout" "BUILDDIR=$tmp/clean-1" clean > "$tmp/clean-1.clean.log" 2>&1
    check "make clean removes every file that make all builds" "" "$(cd "$tmp/clean-1" && printf '%s ' * 2> /dev/null | sed 's/^\* $//')"
    make -C "$checkout" "BUILDDIR=$tmp/clean-1" install "DESTDIR=$dest" > "$tmp/clean-1.install.log" 2>&1
    check "make install after make clean installs no binary" "no" "$([[ -e "$dest/etc/qubes-rpc/qubes.GpgBinarySign" ]] && echo yes || echo no)"
    rm -rf "$dest"

    build clean-2 || { echo "FAIL build: see $tmp/clean-2.log"; failures=$((failures + 1)); return; }
    make -C "$checkout" "BUILDDIR=$tmp/clean-2" install "DESTDIR=$dest" > "$tmp/clean-2.install.log" 2>&1
    check "make install after make all installs the binary" "yes" "$([[ -f "$dest/etc/qubes-rpc/qubes.GpgBinarySign" && ! -L "$dest/etc/qubes-rpc/qubes.GpgBinarySign" ]] && echo yes || echo no)"
    check "make install links the other two names" "qubes.GpgBinarySign qubes.GpgBinarySign " \
        "$(readlink "$dest/etc/qubes-rpc/qubes.GpgArmorSign" "$dest/etc/qubes-rpc/qubes.GpgClearSign" | tr '\n' ' ')"
    rm -rf "$dest"
}

group_flags() {
    # the linker writes a map file when LDFLAGS reach it
    build flags "LDFLAGS=-Wl,-Map=$tmp/flags.map"
    check "LDFLAGS reach the linker" "yes" "$([[ -s "$tmp/flags.map" ]] && echo yes || echo no)"
}

group_script() {
    local hits
    hits="$(cd "$checkout" && grep -rIl --exclude-dir=.git -e 'qubes\.GpgSign\b' . | sort | tr '\n' ' ')"
    check "no file calls the removed qubes.GpgSign service" "" "$hits"
}

case "$group" in
    unchanged | config) setup_services; "group_$group" ;;
    clean | flags | script) "group_$group" ;;
    all) setup_services; group_unchanged; group_config; group_clean; group_flags; group_script ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac

[[ "$failures" -eq 0 ]]
