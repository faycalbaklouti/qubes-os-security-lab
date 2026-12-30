#!/bin/bash
## Usage: run.sh REPO_CHECKOUT
## Runs the real wipe-ram.sh of the dracut module with stand-ins for the dracut
## library and for sync, sleep and dmsetup, and with a scratch file for
## /proc/sys/vm/drop_caches. The kernel command line is a variable of the stand-in
## getarg. Exit status 0 when every check passes.
REPO="$(cd "$1" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/rwXXXXXXXX")"
trap 'rm -rf "${WORK}"' EXIT
mkdir "${WORK}/bin"
for stub in sync sleep; do printf '#!/bin/sh\nexit 0\n' > "${WORK}/bin/${stub}"; done
printf '#!/bin/sh\necho "No devices found"\n' > "${WORK}/bin/dmsetup"
chmod +x "${WORK}/bin/"*
cat > "${WORK}/lib.sh" <<'EOF'
force_echo() { echo "INFO: $*"; }
## getarg NAME: the last value of NAME=value in $CMDLINE, as the dracut function does
getarg() {
    for arg in $CMDLINE; do
        case "$arg" in "$1"=*) value="${arg#*=}" ;; esac
    done
    echo "$value"
}
EOF
sed -e "s#/lib/ram-wipe-lib.sh#${WORK}/lib.sh#" \
    -e "s#/proc/sys/vm/drop_caches#${WORK}/drop_caches#" \
    "${REPO}/usr/lib/dracut/modules.d/40ram-wipe/wipe-ram.sh" > "${WORK}/wipe-ram.sh"
failed=0
check() { if [ "$2" -eq 0 ]; then echo "ok: $1"; else echo "FAIL: $1"; failed=1; fi; }
run() { CMDLINE="$1" PATH="${WORK}/bin:${PATH}" sh "${WORK}/wipe-ram.sh" 2>&1 | sed "s#${WORK}#<scratch>#g"; }

out="$(run 'quiet init_on_alloc=1 init_on_free=1')"
echo "${out}" | sed 's/^/    /'
case "${out}" in *'RAM wipe pass completed, OK.'*) rc=0 ;; *) rc=1 ;; esac
check "with init_on_free=1 the pass is reported as completed" "${rc}"

for cmdline in 'quiet' 'quiet init_on_free=0'; do
    out="$(run "${cmdline}")"
    echo "${out}" | sed 's/^/    /'
    case "${out}" in *'RAM wipe pass completed, OK.'*) rc=1 ;; *) rc=0 ;; esac
    check "with '${cmdline}' the pass is not reported as completed" "${rc}"
    case "${out}" in *'init_on_free=1'*) rc=0 ;; *) rc=1 ;; esac
    check "with '${cmdline}' the message names init_on_free=1" "${rc}"
done

if [ "${failed}" -eq 0 ]; then echo "all checks passed"; else echo "some checks failed"; fi
exit "${failed}"
