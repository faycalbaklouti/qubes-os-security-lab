#!/bin/sh
# Source-bound test for handle_curl_error() and scurl_file() in mido.sh
# (qvm-create-windows-qube). The functions are cut out of the file at the base
# commit and at the patched commit; curl is a function that exits with the
# status of the case, and echo_err() and echo_info() collect the messages.
#
# Usage: h_mido.sh MIDO_SH CASE      (VARIANT names the build in the output)
set -u
MIDO=${1:?mido.sh}
CASE=${2:?case}
WORK=$(mktemp -d "${TMPDIR:-/tmp}/mido-test.XXXXXX") || exit 2
trap 'rm -rf "$WORK"' EXIT INT TERM

awk '/^handle_curl_error\(\) \{/,/^\}/' "$MIDO" > "$WORK/functions.sh"
awk '/^scurl_file\(\) \{/,/^\}/' "$MIDO" >> "$WORK/functions.sh"
grep -E '^(part_ext|unverified_ext)=' "$MIDO" >> "$WORK/functions.sh"

MESSAGES=$WORK/messages
: > "$MESSAGES"
echo_err() { printf '%s\n' "$*" >> "$MESSAGES"; }
echo_info() { printf '%s\n' "$*" >> "$MESSAGES"; }
curl() { return "$CURL_STATUS"; }
# shellcheck disable=SC1091
. "$WORK/functions.sh"

failures=0
check() {
    if eval "$2"; then
        printf '  %-66s %s\n' "$1" ok
    else
        printf '  %-66s %s\n' "$1" FAILED
        failures=$((failures + 1))
    fi
}
said() { grep -q "$1" "$MESSAGES"; }

# one case that cleans up after a failed download of x.iso, which was downloaded and verified before
download_fails() {
    cd "$WORK" || exit 2
    printf 'iso' > x.iso
    printf '%s' "$1" > x.iso.PART
    CURL_STATUS=$2
    scurl_file x.iso 1.3 https://example.invalid/x > /dev/null 2>&1
}

echo "[${VARIANT:-fix}] case $CASE"
case "$CASE" in
curl_status_28)
    CURL_STATUS=28; handle_curl_error 28; rc=$?
    check "a timeout (28) is reported as a network error" 'said "Miscellaneous server or network error"'
    check "a timeout is not fatal" '[ "$rc" -eq 1 ]'
    ;;
curl_status_11)
    handle_curl_error 11; rc=$?
    check "status 11 is not reported as a crash of curl" '! said "Curl crashed"'
    check "status 11 does not end the downloads" '[ "$rc" -eq 1 ]'
    ;;
curl_status_22_http)
    handle_curl_error 22; rc=$?
    check "status 22 is reported as a failing HTTP status" 'said "failing HTTP status"'
    check "status 22 is not fatal" '[ "$rc" -eq 1 ]'
    ;;
curl_status_6_is_fatal)
    handle_curl_error 6; rc=$?
    check "status 6 (no DNS) ends the downloads" '[ "$rc" -eq 2 ]'
    ;;
curl_status_127_is_fatal)
    handle_curl_error 127; rc=$?
    check "status 127 (no curl) ends the downloads" '[ "$rc" -eq 2 ]'
    ;;
part_file_bad_resume)
    download_fails bad 36
    check "the bad resume file is deleted" '[ ! -e x.iso.PART ]'
    check "the ISO of an earlier download is kept" '[ -f x.iso ]'
    ;;
part_file_http_error)
    download_fails bad 22
    check "the partial download of a failing HTTP status is deleted" '[ ! -e x.iso.PART ]'
    check "the ISO of an earlier download is kept" '[ -f x.iso ]'
    ;;
part_file_empty)
    download_fails '' 28
    check "an empty partial download is deleted" '[ ! -e x.iso.PART ]'
    check "the ISO of an earlier download is kept" '[ -f x.iso ]'
    ;;
part_file_kept_for_resume)
    download_fails bad 28
    check "a partial download is kept so that it can be resumed" '[ -f x.iso.PART ]'
    check "the ISO of an earlier download is kept" '[ -f x.iso ]'
    ;;
*)
    echo "unknown case: $CASE" >&2
    exit 2
    ;;
esac

if [ "$failures" -eq 0 ]; then echo "  => PASS"; else echo "  => FAIL"; fi
[ "$failures" -eq 0 ]
