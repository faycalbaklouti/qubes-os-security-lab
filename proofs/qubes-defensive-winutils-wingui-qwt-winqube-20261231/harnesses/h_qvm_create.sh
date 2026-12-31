#!/bin/sh
# Source-bound test for the dom0 script qvm-create-windows-qube. The script runs as it is at the base commit and at
# the patched commit, in a sandbox where every Qubes tool is a small stub and the three absolute paths of the script
# (/etc/qubes-release, /usr/lib/qubes/qubes-windows-tools.iso and /etc/qubes/policy.d/) point into the sandbox. This
# is the only change to the script. The stubs keep a little state, so that the script gets through its whole run:
# a qube exists after qvm-create and runs after qvm-start, qvm-features reports Windows, and sleep returns at once
# and stops a loop that waits for ever.
#
# Knobs for the stubs: RESOURCES_RUNNING=0 and START_FAIL=1 make the resources qube fail to start, COPY_FAIL=1 makes
# the copy of the post install scripts fail, and SIGNAL=TERM sends that signal to the script at the same step.
#
# Usage: h_qvm_create.sh SCRIPT CASE      (VARIANT names the build in the output)
# The stubs are written as single quoted text on purpose, and the checks are strings for eval, which reads rc.
# shellcheck disable=SC2016,SC2034,SC2012
set -u
SCRIPT=${1:?script}
CASE=${2:?case}
WORK=$(mktemp -d "${TMPDIR:-/tmp}/qvm-test.XXXXXX") || exit 2
trap 'rm -rf "$WORK"' EXIT INT TERM
STATE=$WORK/state
mkdir -p "$WORK/bin" "$STATE" "$WORK/etc" "$WORK/usr/lib/qubes" "$WORK/policy.d"
echo "Qubes release 4.3 (R4.3)" > "$WORK/etc/qubes-release"
: > "$WORK/usr/lib/qubes/qubes-windows-tools.iso"

sed -e "s|/etc/qubes-release|$WORK/etc/qubes-release|g" \
    -e "s|/usr/lib/qubes/qubes-windows-tools.iso|$WORK/usr/lib/qubes/qubes-windows-tools.iso|g" \
    -e "s|/etc/qubes/policy.d/|$WORK/policy.d/|g" "$SCRIPT" > "$WORK/script"

stub() {
    printf '#!/bin/sh\n%s\n' "$2" > "$WORK/bin/$1"
    chmod +x "$WORK/bin/$1"
}
stub hostname 'echo dom0'
stub tput 'echo 8'
stub sudo 'exec "$@"'
stub sleep 'n=$(cat "$STATE/sleeps" 2> /dev/null || echo 0); n=$((n + 1)); echo "$n" > "$STATE/sleeps"
[ "$n" -gt 100 ] && kill -KILL "$PPID"
exit 0'
stub pgrep 'n=$(cat "$STATE/pgrep" 2> /dev/null || echo 0); n=$((n + 1)); echo "$n" > "$STATE/pgrep"
[ $((n % 2)) -eq 1 ]'
stub qvm-check 'if [ "$1" = --running ]; then
    [ "$2" = windows-mgmt ] && [ "${RESOURCES_RUNNING:-1}" = 1 ] && exit 0
    [ -e "$STATE/started-$2" ]; exit
fi
[ -e "$STATE/exists-$1" ]'
stub qvm-start 'for last; do :; done
[ "$last" = windows-mgmt ] && [ "${START_FAIL:-0}" = 1 ] && exit 1
touch "$STATE/started-$last"'
stub qvm-create 'while [ $# -gt 0 ]; do
    case "$1" in --class | --label | -P) shift 2 ;; *) name=$1; shift ;; esac
done
touch "$STATE/exists-$name"'
stub qvm-features '[ "${1:-}" = --unset ] && exit 0
[ "${2:-}" = os ] && echo Windows
exit 0'
stub qvm-run 'for cmd; do :; done
case "$cmd" in
*qvm-copy-to-vm*)
    ls "$POLICY_DIR" | wc -l > "$STATE/policies-at-copy"
    [ -n "${SIGNAL:-}" ] && kill -"$SIGNAL" "$PPID"
    [ "${COPY_FAIL:-0}" = 1 ] && exit 1 ;;
esac
exit 0'
for tool in qvm-prefs qvm-volume qvm-firewall qvm-tags qvm-appmenus qvm-sync-appmenus qvm-shutdown; do
    stub "$tool" 'exit 0'
done

export STATE POLICY_DIR="$WORK/policy.d"
PATH="$WORK/bin:$PATH"
export PATH

failures=0
check() {
    if eval "$2"; then
        printf '  %-66s %s\n' "$1" ok
    else
        printf '  %-66s %s\n' "$1" FAILED
        failures=$((failures + 1))
    fi
}
run() {
    bash "$WORK/script" "$@" > "$WORK/stdout" 2> "$WORK/stderr"
    rc=$?
}
policies() { ls "$WORK/policy.d" | wc -l; }

echo "[${VARIANT:-fix}] case $CASE"
case "$CASE" in
help_exit_status)
    run --help
    check "--help in dom0 exits with 0" '[ "$rc" -eq 0 ]'
    check "it prints the usage and the lists of ISOs and answer files" 'grep -q "Available answer files" "$WORK/stderr"'
    ;;
resources_start_message)
    RESOURCES_RUNNING=0 START_FAIL=1 run -i win10.iso -a answer.xml testwin
    check "the script stops with an error" '[ "$rc" -eq 1 ]'
    check "the message names the resources qube" 'grep -q "Failed to start windows-mgmt! Not enough memory" "$WORK/stderr"'
    ;;
policy_exists_while_copying)
    run -i win10.iso -a answer.xml testwin
    check "the run completes" '[ "$rc" -eq 0 ]'
    check "the temporary policy is in place while the post scripts are copied" '[ "$(cat "$STATE/policies-at-copy")" -eq 1 ]'
    ;;
policy_removed_on_success)
    run -i win10.iso -a answer.xml testwin
    check "the run completes" '[ "$rc" -eq 0 ]'
    check "the temporary policy is removed at the end" '[ "$(policies)" -eq 0 ]'
    ;;
policy_removed_after_failed_copy)
    COPY_FAIL=1 run -i win10.iso -a answer.xml testwin
    check "the script stops with an error" '[ "$rc" -ne 0 ]'
    check "the temporary policy was in place during the copy" '[ "$(cat "$STATE/policies-at-copy")" -eq 1 ]'
    check "the temporary policy is removed" '[ "$(policies)" -eq 0 ]'
    ;;
policy_removed_when_terminated)
    SIGNAL=TERM run -i win10.iso -a answer.xml testwin
    check "the script is terminated" '[ "$rc" -eq 143 ]'
    check "the temporary policy was in place during the copy" '[ "$(cat "$STATE/policies-at-copy")" -eq 1 ]'
    check "the temporary policy is removed" '[ "$(policies)" -eq 0 ]'
    ;;
*)
    echo "unknown case: $CASE" >&2
    exit 2
    ;;
esac

if [ "$failures" -eq 0 ]; then echo "  => PASS"; else echo "  => FAIL"; fi
[ "$failures" -eq 0 ]
