#!/bin/bash
## Usage: run.sh REPO_CHECKOUT
## Runs the real scripts of helper-scripts that the patches change. The absolute
## system paths in a script are rewritten to a scratch root, nothing else is
## changed. Exit status 0 when every check passes.
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$1" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/hsXXXXXXXX")"
cleanup() {
    [ -n "${bystander:-}" ] && kill "${bystander}" 2>/dev/null
    [ -n "${worker:-}" ] && kill "${worker}" 2>/dev/null
    rm -rf "${WORK}"
}
trap cleanup EXIT
export HELPER_SCRIPTS_PATH="${REPO}"
failed=0
check() {
    ## check NAME STATUS: STATUS 0 is a pass
    if [ "$2" -eq 0 ]; then echo "ok: $1"; else echo "FAIL: $1"; failed=1; fi
}
## scrub FILE: the file on one line, without the scratch folder
scrub() { tr '\n' ' ' < "$1" | sed "s#${WORK}#<scratch>#g"; }
## retarget SRC DST PREFIX: copy a script and put PREFIX before /etc, /usr/local/etc and /run paths
retarget() {
    sed -E "s#(^|[ \"'=])/(etc|usr/local/etc|run)/#\1${3}/\2/#g" "$1" > "$2"
    chmod +x "$2"
}

echo "== apt-get-update-kill-helper"
mkdir -p "${WORK}/run/helper-scripts"
retarget "${REPO}/usr/libexec/helper-scripts/apt-get-update-kill-helper" "${WORK}/kill-helper" "${WORK}"
pidfile="${WORK}/run/helper-scripts/apt-get-update-pid"
## A process of another program that now has the pid from a stale pidfile.
sleep 300 &
bystander=$!
printf '%s\n' "${bystander}" > "${pidfile}"
"${WORK}/kill-helper" > "${WORK}/kill-helper.out" 2>&1
sleep 0.5
kill -0 "${bystander}" 2>/dev/null
check "a process of another program with the pid in the pidfile is not killed" "$?"
kill "${bystander}" 2>/dev/null; wait "${bystander}" 2>/dev/null; bystander=''
## The real thing: apt-get-update starts timeout like this.
rm -f "${pidfile}"
start-stop-daemon --make-pidfile --pidfile "${pidfile}" --exec /usr/bin/timeout --start -- 300 sleep 300 &
worker=$!
for _ in $(seq 100); do [ -s "${pidfile}" ] && break; sleep 0.05; done
"${WORK}/kill-helper" > "${WORK}/kill-helper.out" 2>&1
sleep 0.5
! kill -0 "${worker}" 2>/dev/null
check "the timeout process of apt-get-update is still stopped" "$?"
wait "${worker}" 2>/dev/null; worker=''

echo "== minimum-unixtime-show"
mkdir -p "${WORK}/etc" "${WORK}/usr/local/etc"
retarget "${REPO}/usr/bin/minimum-unixtime-show" "${WORK}/minimum-unixtime-show" "${WORK}"
printf '%s\n' 1700000000 > "${WORK}/etc/minimum-unixtime.override"
out="$("${WORK}/minimum-unixtime-show" 2>"${WORK}/err")"
[ "${out}" = 1700000000 ]
rc=$?
check "the value of /etc/minimum-unixtime.override is shown (got '${out}', stderr: $(scrub "${WORK}/err"))" "${rc}"
rm -f "${WORK}/etc/minimum-unixtime.override"
printf '%s\n' 1800000000 > "${WORK}/usr/local/etc/minimum-unixtime.override"
out="$("${WORK}/minimum-unixtime-show" 2>"${WORK}/err")"
[ "${out}" = 1800000000 ]
rc=$?
check "the value of /usr/local/etc/minimum-unixtime.override is shown (got '${out}', stderr: $(scrub "${WORK}/err"))" "${rc}"
rm -f "${WORK}/usr/local/etc/minimum-unixtime.override"

echo "== persistent-boot.sh"
mkdir -p "${WORK}/etc/default/grub.d"
printf '%s\n' 'GRUB_CMDLINE_LINUX_DEFAULT="quiet"' > "${WORK}/etc/default/grub"
printf '%s\n' 'GRUB_CMDLINE_LINUX="slab_nomerge init_on_free=1"' > "${WORK}/etc/default/grub.d/40_hardening.cfg"
printf '%s\n' 'BOOT_IMAGE=/vmlinuz root=live:CDLABEL=Kicksecure-ISO rd.live.image' > "${WORK}/cmdline"
retarget "${REPO}/usr/libexec/helper-scripts/persistent-boot.sh" "${WORK}/persistent-boot.sh" "${WORK}"
for strict in 'set -o nounset' 'true'; do
    out="$(PERSISTENT_BOOT_CMDLINE_FILE="${WORK}/cmdline" bash -c "${strict}; source '${WORK}/persistent-boot.sh'; persistent_boot_cmdline overlay" 2>"${WORK}/err")"
    case "${out}" in
        *'root=live:CDLABEL=Kicksecure-ISO'*) rc=0 ;;
        *) rc=1 ;;
    esac
    check "the volume label of the boot command line is found (${strict}): '${out}' $(scrub "${WORK}/err")" "${rc}"
done
case "${out}" in *'slab_nomerge init_on_free=1'*) rc=0 ;; *) rc=1 ;; esac
check "the options of /etc/default/grub.d/*.cfg are in the command line" "${rc}"

echo "== syntax of the changed scripts"
for f in usr/libexec/helper-scripts/apt-get-update-kill-helper usr/bin/minimum-unixtime-show usr/libexec/helper-scripts/persistent-boot.sh; do
    bash -n "${REPO}/${f}"
    check "bash -n ${f}" "$?"
done

if [ "${failed}" -eq 0 ]; then echo "all checks passed"; else echo "some checks failed"; fi
exit "${failed}"
