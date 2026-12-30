#!/bin/bash
# Checks the %build commands and the hypervisor config of qubes-vmm-xen.
# usage: check_xen.sh REPO REV
#   REPO     checkout of qubes-vmm-xen
#   REV      commit to check (xen.spec.in and config are read from it)
# XEN_SRC may name a Xen 4.19.6 source tree. With it, the real ./configure and
# the real Kconfig run on a copy of the tree. Without it, only the command
# sequence is checked.
REPO="$1"
REV="$2"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILED=0
check() {
    if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; FAILED=1; fi
}

git -C "$REPO" show "$REV:xen.spec.in" |
    sed -e 's/@VERSION@/4.19.6/g' -e 's/@REL@/10/g' -e 's/@CHANGELOG@//' > "$TMP/xen.spec"
git -C "$REPO" show "$REV:config" > "$TMP/config"
rpmspec -P "$TMP/xen.spec" > "$TMP/parsed.spec" 2> /dev/null

# The %build script up to the end of the hypervisor build and autoreconf, with
# make, autoreconf and ./configure replaced by recorders.
{
    echo 'LOG="$1"'
    echo 'make() { echo "make $*" >> "$LOG"; }'
    echo 'autoreconf() { echo "autoreconf $*" >> "$LOG"; }'
    awk '/^cp -v .*xen\/\.config/{on=1; next} /^%install/{on=0} on' "$TMP/parsed.spec" |
        sed -e 's#/usr/bin/make#make#' |
        awk '/^make .* prefix=\/usr tools$/{exit} {print}'
} > "$TMP/build.sh"
mkdir -p "$TMP/work/xen"
cat > "$TMP/work/configure" << 'EOF'
#!/bin/sh
echo configure >> "$LOG"
: > "$ARGS"
for a in "$@"; do printf '%s\0' "$a" >> "$ARGS"; done
EOF
chmod +x "$TMP/work/configure"
(cd "$TMP/work" && LOG="$TMP/log" ARGS="$TMP/args" bash -e "$TMP/build.sh" "$TMP/log" > /dev/null)

echo "--- recorded commands"
cat "$TMP/log"
echo "--- configure arguments"
tr '\0' ' ' < "$TMP/args" | fold -s -w 100
echo

order() { grep -E "^(autoreconf|configure)" "$TMP/log" | cut -d' ' -f1 | tr '\n' ' '; }
check "autoreconf runs before ./configure" '[ "$(order)" = "autoreconf configure " ]'
check "./configure gets --disable-pvshim" 'tr "\0" "\n" < "$TMP/args" | grep -qx -- --disable-pvshim'
check "./configure gets --disable-rombios" 'tr "\0" "\n" < "$TMP/args" | grep -qx -- --disable-rombios'
check "last --with-system-qemu is qemu-system-x86_64" \
    '[ "$(tr "\0" "\n" < "$TMP/args" | grep -- --with-system-qemu= | tail -1)" = --with-system-qemu=/usr/bin/qemu-system-x86_64 ]'
# xen-shim is built only without --disable-pvshim, so the file list must agree
if tr '\0' '\n' < "$TMP/args" | grep -qx -- --disable-pvshim; then
    check "file list has no xen-shim when it is not built" '! grep -q "boot/xen-shim" "$TMP/parsed.spec"'
else
    check "file list has xen-shim when it is built" 'grep -q "boot/xen-shim" "$TMP/parsed.spec"'
fi

echo "--- hypervisor config"
check "release config does not set CONFIG_SCRUB_DEBUG=y" '! grep -q "^CONFIG_SCRUB_DEBUG=y" "$TMP/config"'
check "release config has CONFIG_DEBUG off" 'grep -q "^# CONFIG_DEBUG is not set" "$TMP/config"'

if [ -n "$XEN_SRC" ]; then
    echo "--- real configure and Kconfig on a copy of the Xen source"
    cp -a "$XEN_SRC" "$TMP/xen-src"
    (cd "$TMP/xen-src" && xargs -0 ./configure < "$TMP/args" > "$TMP/configure.out" 2>&1)
    check "real ./configure succeeded" '[ -f "$TMP/xen-src/config/Tools.mk" ]'
    check "Tools.mk has CONFIG_PV_SHIM := n" 'grep -q "^CONFIG_PV_SHIM *:= n" "$TMP/xen-src/config/Tools.mk"'
    check "Tools.mk has CONFIG_ROMBIOS := n" 'grep -q "^CONFIG_ROMBIOS *:= n" "$TMP/xen-src/config/Tools.mk"'
    check "QEMU_XEN_PATH is qemu-system-x86_64" 'grep -q "QEMU_XEN_PATH \"/usr/bin/qemu-system-x86_64\"" "$TMP/xen-src/tools/config.h"'
    cp "$TMP/config" "$TMP/xen-src/xen/.config"
    make -C "$TMP/xen-src/xen" olddefconfig > /dev/null 2>&1
    check "release hypervisor config resolves with CONFIG_SCRUB_DEBUG off" \
        '! grep -q "^CONFIG_SCRUB_DEBUG=y" "$TMP/xen-src/xen/.config"'
    cp "$TMP/config" "$TMP/xen-src/xen/.config"
    grep '^echo "CONFIG_.*>> xen/\.config' "$TMP/parsed.spec" | (cd "$TMP/xen-src" && sh)
    make -C "$TMP/xen-src/xen" olddefconfig > /dev/null 2>&1
    check "debug hypervisor config resolves with CONFIG_SCRUB_DEBUG on" \
        'grep -q "^CONFIG_SCRUB_DEBUG=y" "$TMP/xen-src/xen/.config"'
else
    echo "--- XEN_SRC not set: skipped the real configure and Kconfig runs"
fi
exit $FAILED
