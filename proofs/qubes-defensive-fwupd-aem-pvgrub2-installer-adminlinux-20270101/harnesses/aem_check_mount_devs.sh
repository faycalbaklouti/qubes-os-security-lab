#!/bin/bash
# Runs 90anti-evil-maid/anti-evil-maid-check-mount-devs from $TREE against a
# fake dracut library and a fake sysfs, with two rd.lvm.lv options.
# Exit 0 only if the script rejects an unencrypted volume that is not the last
# rd.lvm.lv option, and accepts the same command line when all volumes are
# encrypted. Nothing on the host is touched: every device, sysfs entry and
# command is a stub below $T.
set -u
TREE=${TREE:?}
T=$(mktemp -d) || exit 2
export T
trap 'rm -rf "$T"' EXIT

mkdir -p "$T/bin" "$T/dev/qubes_dom0" "$T/sys/dev/block" || exit 2

# dracut-lib.sh: getarg prints the value of the last occurrence, getargs prints
# the values of all occurrences separated by spaces.
cat > "$T/dracut-lib.sh" <<'EOF'
getarg() {
    local v= a
    for a in $CMDLINE; do
        case $a in "$1="*) v=${a#*=} ;; esac
    done
    [ -n "$v" ] && echo "$v"
}
getargs() {
    local v= a
    for a in $CMDLINE; do
        case $a in "$1="*) v="$v ${a#*=}" ;; esac
    done
    echo ${v# }
}
die() { echo "die: $*" >&2; exit 1; }
EOF

# one device mapper node per volume; its table target tells whether it sits on
# dm-crypt
mkvol() { # path majmin dmname target
    : > "$1"
    mkdir -p "$T/sys/dev/block/$2/dm" "$T/sys/dev/block/$2/slaves"
    echo "$3" > "$T/sys/dev/block/$2/dm/name"
    echo "$4" > "$T/table-$3"
}
mkvol "$T/dev/mapper-root" 253:0 cryptroot crypt
mkvol "$T/dev/qubes_dom0/root" 253:1 lvroot linear
mkvol "$T/dev/qubes_dom0/swap" 253:2 lvswap crypt

cat > "$T/bin/lsblk" <<'EOF'
#!/bin/bash
case ${@: -1} in
    */mapper-root) echo 253:0 ;;
    */qubes_dom0/root) echo 253:1 ;;
    */qubes_dom0/swap) echo 253:2 ;;
    *) exit 1 ;;
esac
EOF
cat > "$T/bin/dmsetup" <<'EOF'
#!/bin/bash
echo "0 1000 $(cat "$T/table-$2")"
EOF
chmod +x "$T/bin/lsblk" "$T/bin/dmsetup"

# the script under test, with its absolute paths moved below $T
sed -e "s#/lib/dracut-lib.sh#$T/dracut-lib.sh#" \
    -e "s#/sys/dev/block#$T/sys/dev/block#g" \
    -e "s#/dev/\"\$lv\"#$T/dev/\"\$lv\"#g" \
    "$TREE/90anti-evil-maid/anti-evil-maid-check-mount-devs" > "$T/check.sh" || exit 2

run() { PATH="$T/bin:$PATH" CMDLINE="$1" bash "$T/check.sh" > "$T/out" 2>&1; }

fail=0
# 1. the unencrypted volume comes first, the encrypted one is the last option
if run "root=$T/dev/mapper-root rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap"; then
    echo "not ok: unencrypted qubes_dom0/root was not rejected"; fail=1
else
    echo "ok: unencrypted qubes_dom0/root was rejected"
fi
# 2. the same command line after the volume is encrypted
mkvol "$T/dev/qubes_dom0/root" 253:1 lvroot crypt
if run "root=$T/dev/mapper-root rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap"; then
    echo "ok: all volumes encrypted, accepted"
else
    cat "$T/out"; echo "not ok: encrypted volumes were rejected"; fail=1
fi
exit $fail
