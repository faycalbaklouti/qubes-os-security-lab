#!/bin/bash
## Shared by the shell harnesses: a private mount and network namespace, overlays
## on the folders that a script writes to, a "spy" that logs how a command is
## called, and the "ok" or "not ok" lines that verify.sh counts.
##
## A harness sources this file, then calls "enter_namespace" with its arguments.
## It needs root, or a user namespace that maps root.

CHECKS=0
FAILED=0

enter_namespace() {
   if [ "${HARNESS_IN_NS:-}" != 1 ]; then
      export HARNESS_IN_NS=1
      if [ "$(id -u)" = 0 ]; then
         exec unshare --mount --net -- bash "$0" "$@"
      fi
      exec unshare --map-root-user --mount --net -- bash "$0" "$@"
   fi
   mount --make-rprivate /
   WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/harnessXXXXXXXX")"
   export WORK
   trap 'rm -rf -- "${WORK}"' EXIT
   REAL_PATH="${PATH}"
   export REAL_PATH
   mkdir -p "${WORK}/bin" "${WORK}/tmp"
   export TMPDIR="${WORK}/tmp"
   export PATH="${WORK}/bin:${PATH}"
}

## overlay DIR...: DIR becomes writable, the changes stay in the scratch folder.
overlay() {
   local dir name
   for dir in "$@"; do
      name="$(printf '%s' "${dir}" | tr / _)"
      mkdir -p "${WORK}/overlay${name}/upper" "${WORK}/overlay${name}/work"
      mount -t overlay overlay \
         -o "lowerdir=${dir},upperdir=${WORK}/overlay${name}/upper,workdir=${WORK}/overlay${name}/work" \
         "${dir}"
   done
}

## stub NAME BODY: a command in the first folder of PATH.
stub() {
   printf '#!/bin/bash\n%s\n' "$2" > "${WORK}/bin/$1"
   chmod 0755 "${WORK}/bin/$1"
}

## spy NAME...: the command still runs, and every call is logged with the umask,
## and for chmod and chown with the mode of the last argument before the call.
spy() {
   local name
   SPY_LOG="${WORK}/spy.log"
   export SPY_LOG
   : > "${SPY_LOG}"
   for name in "$@"; do
      stub "${name}" '
name="$(basename "$0")"
real="$(PATH="${REAL_PATH}" command -v "${name}")"
mode=""
if [ "${name}" = chmod ] || [ "${name}" = chown ]; then
   mode=" mode_before=$(stat -c %a -- "${!#}" 2>/dev/null)"
fi
printf "%s umask=%s%s %s\n" "${name}" "$(umask)" "${mode}" "$*" >> "${SPY_LOG}"
exec "${real}" "$@"'
   done
}

check() {
   local description="$1"
   shift
   CHECKS=$((CHECKS + 1))
   if "$@"; then
      printf 'ok - %s\n' "${description}"
   else
      printf 'not ok - %s\n' "${description}"
      FAILED=$((FAILED + 1))
   fi
}

finish() {
   printf '%s checks, %s failed\n' "${CHECKS}" "${FAILED}"
   [ "${FAILED}" -eq 0 ]
}

mode_is() {
   [ "$(stat -c %a -- "$1")" = "$2" ]
}
