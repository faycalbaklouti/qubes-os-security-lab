#!/bin/bash
# usage: aem_unseal_traps.sh TREE   (a qubes-antievilmaid checkout)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
TREE=$(cd "$1" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/bin" "$WORK/sbin" "$WORK/sys"
for f in anti-evil-maid-lib anti-evil-maid-lib-tpm1 anti-evil-maid-lib-tpm2; do
    sed "s|/sbin/anti-evil-maid-lib-tpm|$WORK/sbin/anti-evil-maid-lib-tpm|; s|^SYSFS_TPM_DIR=.*|SYSFS_TPM_DIR=$WORK/sys|" \
        "$TREE/sbin/$f" > "$WORK/sbin/$f"
done

for cmd in mount umount modprobe ip cp tcsd tpm2_flushcontext trousers_changer_identify; do
    cat > "$WORK/bin/$cmd" <<'EOF'
#!/bin/sh
echo "${0##*/}" >> "$AEM_LOG"
[ "${0##*/}" = trousers_changer_identify ] && [ -n "${AEM_IDENTIFY_FAILS:-}" ] && exit 1
[ "${0##*/}" = umount ] && [ -n "${AEM_UMOUNT_FAILS:-}" ] && exit 32
exit 0
EOF
    chmod +x "$WORK/bin/$cmd"
done

awk '/^# mount AEM device/ {p=1} /^if \[ "\$\(blockdev --getro/ {p=0} p' \
    "$TREE/90anti-evil-maid/anti-evil-maid-unseal" > "$WORK/region.sh"

# run_unseal TPM_VERSION FAIL_PLACE: runs the real mount/TPM/unmount part of
# anti-evil-maid-unseal and then fails (FAIL_PLACE: before or after the unmount,
# or umount-fails when the unmount itself fails); logs the commands it ran.
run_unseal() {
    echo "$1" > "$WORK/sys/tpm_version_major"
    : > "$WORK/log"
    {
        echo 'set -euo pipefail; shopt -s expand_aliases'
        echo ". $WORK/sbin/anti-evil-maid-lib"
        echo "MNT=$WORK/mnt DEV=/dev/null LABEL=aemtest"
        cat "$WORK/region.sh"
        [ "$2" = after ] && echo 'false'
    } > "$WORK/driver.sh"
    AEM_LOG=$WORK/log AEM_IDENTIFY_FAILS=$([ "$2" = before ] && echo 1) \
        AEM_UMOUNT_FAILS=$([ "$2" = umount-fails ] && echo 1) \
        PATH=$WORK/bin:$PATH bash "$WORK/driver.sh" 2> "$WORK/stderr"
    echo $? > "$WORK/rc.$1.$2"
    cp "$WORK/log" "$WORK/log.$1.$2"
    cp "$WORK/stderr" "$WORK/stderr.$1.$2"
}

run_unseal 2 before
check aem-trap "TPM 2.0, failure before unmount: device is still unmounted" \
    bash -c '[ "$(grep -cx umount "$1")" -ge 1 ]' _ "$WORK/log.2.before"
check aem-trap "TPM 2.0, failure before unmount: TPM state is flushed" \
    bash -c '[ "$(grep -cx tpm2_flushcontext "$1")" -eq 1 ]' _ "$WORK/log.2.before"

run_unseal 2 after
check aem-trap "TPM 2.0, failure after unmount: device is unmounted once" \
    bash -c '[ "$(grep -cx umount "$1")" -eq 1 ]' _ "$WORK/log.2.after"
check aem-trap "TPM 2.0, failure after unmount: TPM state is still flushed" \
    bash -c '[ "$(grep -cx tpm2_flushcontext "$1")" -eq 1 ]' _ "$WORK/log.2.after"

run_unseal 2 umount-fails
check aem-trap "TPM 2.0, failing unmount: TPM state is still flushed" \
    bash -c '[ "$(grep -cx tpm2_flushcontext "$1")" -eq 1 ]' _ "$WORK/log.2.umount-fails"
check aem-trap "TPM 2.0, failing unmount: the script still fails" \
    bash -c '[ "$(cat "$1")" -ne 0 ]' _ "$WORK/rc.2.umount-fails"

run_unseal 1 before
check aem-trap "TPM 1.2, failure before unmount: device is still unmounted" \
    bash -c '[ "$(grep -cx umount "$1")" -ge 1 ]' _ "$WORK/log.1.before"
run_unseal 1 after
check aem-trap "TPM 1.2, failure after unmount: exit handler runs without errors" \
    bash -c '! grep -q "command not found" "$1"' _ "$WORK/stderr.1.after"

finish
