#!/bin/bash
## Usage: run.sh REPO_CHECKOUT
## Runs the real pam-namespace-init as root the way pam_namespace does: with the
## instance directory of the user bind mounted on /tmp, in a mount namespace of
## its own. The instance directory belongs to an unprivileged account, as it does
## for a real user. Needs root and unshare. Exit status 0 when every check passes.
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$1" && pwd)"
SCRIPT="${REPO}/usr/libexec/security-misc/pam-namespace-init#security-misc-shared"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/smXXXXXXXX")"
## The victim lives outside /tmp, which the test overmounts, so it is never hidden.
VICTIM="$(mktemp -d /dev/shm/sec-misc-victim.XXXXXX)"
trap 'rm -rf "${WORK}" "${VICTIM}"' EXIT
chmod 755 "${WORK}"
failed=0
check() { if [ "$2" -eq 0 ]; then echo "ok: $1"; else echo "FAIL: $1"; failed=1; fi; }
## run_init INSTANCE NEWDIR: pam_namespace runs the script with the polydir, the
## instance directory, 1 for a new instance directory or 0 for an old one, and the user
run_init() {
    ## The script is opened before the mount, because /tmp can hide it.
    unshare --mount bash -c '
        exec 3< "$2" &&
        mount --bind "$1" /tmp &&
        bash /dev/fd/3 /tmp "$1" "$3" user' _ "$1" "${SCRIPT}" "$2"
}

echo "== an instance directory that the user changed before the next session"
mkdir "${WORK}/old"
chmod 0755 "${VICTIM}"
chown nobody "${WORK}/old"
## The user owns its instance directory, so it can replace a directory in it.
ln -s "${VICTIM}" "${WORK}/old/.X11-unix"
run_init "${WORK}/old" 0 > /dev/null 2>&1
mode="$(stat -c %a "${VICTIM}")"
[ "${mode}" = 755 ]
check "the folder that a symlink in the instance points to keeps mode 755 (now ${mode})" "$?"

echo "== a new instance directory"
mkdir "${WORK}/new"
chown nobody "${WORK}/new"
run_init "${WORK}/new" 1 > "${WORK}/out" 2>&1
rc=0
for d in .X11-unix .ICE-unix .XIM-unix .font-unix; do
    mode="$(stat -c %a "${WORK}/new/${d}" 2>/dev/null)"
    [ "${mode}" = 1777 ] || rc=1
    echo "    ${d}: mode '${mode}'"
done
check "the X11 folders are created with mode 1777" "${rc}"

if [ "${failed}" -eq 0 ]; then echo "all checks passed"; else echo "some checks failed"; fi
exit "${failed}"
