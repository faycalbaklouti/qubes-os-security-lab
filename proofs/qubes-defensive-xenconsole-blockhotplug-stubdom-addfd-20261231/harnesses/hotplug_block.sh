#!/bin/bash
# Run tools/hotplug/Linux/block of the base and of the patched Xen tree in a
# sandbox. xenstore, losetup, udevadm, logger and the stat call on a loop
# device (and /dev/stdin) are stubs; the paths under /run and /var/run point into the sandbox.
# The script itself is the real one.
set -euo pipefail

make_sandbox() {  # tree name
    local tree="$RUN/xen-$1" sb="$RUN/hotplug-$1"
    local src="$tree/tools/hotplug/Linux"
    mkdir -p "$sb/bin" "$sb/store" "$sb/run" "$sb/lock" "$sb/xs"
    for f in block block-common.sh locking.sh logging.sh xen-script-common.sh; do
        cp "$src/$f" "$sb/$f"
    done
    sed -e "s#@XEN_LOG_DIR@#$sb#" -e "s#@XEN_SCRIPT_DIR@#$sb#" \
        "$src/xen-hotplug-common.sh.in" > "$sb/xen-hotplug-common.sh"
    printf 'bindir=%s\nsbindir=%s\nLIBEXEC_BIN=%s\nlibdir=/usr/lib\n' "$sb/bin" "$sb/bin" "$sb/bin" > "$sb/hotplugpath.sh"
    for pair in "block:/run/xen-hotplug/" "locking.sh:/var/run/xen-hotplug"; do
        f="${pair%%:*}"; lit="${pair#*:}"
        [ "$(grep -c -F "$lit" "$sb/$f")" -ge 1 ] || { echo "FAIL: $lit not found in $f"; exit 1; }
        sed -i "s#$lit#$sb/${f/block/run}/#" "$sb/$f"
    done
    sed -i "s#$sb/locking.sh/#$sb/lock#; s#$sb/run/#$sb/run/#" "$sb/locking.sh" "$sb/block"
    cat > "$sb/bin/xenstore-read" <<'EOF'
#!/bin/bash
for k in "$@"; do [ -f "$SB/xs/$k" ] && cat "$SB/xs/$k" || exit 1; done
EOF
    cat > "$sb/bin/xenstore-write" <<'EOF'
#!/bin/bash
while [ $# -ge 2 ]; do mkdir -p "$(dirname "$SB/xs/$1")"; printf '%s\n' "$2" > "$SB/xs/$1"; shift 2; done
EOF
    printf '#!/bin/bash\nexit 0\n' > "$sb/bin/xenstore-list"
    printf '#!/bin/bash\nprintf "%%s\\n" "$0:" "$@" >> "$SB/logger.log"\n' > "$sb/bin/logger"
    cat > "$sb/bin/losetup" <<'EOF'
#!/bin/bash
case "$1" in
  -f) echo /dev/loop99 ;;
  -a) ;;
  -h) echo "  -r, --read-only" ;;
  *) echo "losetup $*" >> "$SB/losetup.log" ;;
esac
EOF
    cat > "$sb/bin/udevadm" <<'EOF'
#!/bin/bash
{ echo "udevadm"; for a in "$@"; do echo "  arg: $a"; done; } >> "$SB/udevadm.log"
EOF
    cat > "$sb/bin/stat" <<'EOF'
#!/bin/bash
args=()
for a in "$@"; do
    case "$a" in
        /dev/loop99) echo 7:63; exit 0 ;;
        /dev/stdin) a=/proc/self/fd/0 ;;  # the lock code uses it; not every /dev has it
    esac
    args+=("$a")
done
exec /usr/bin/stat "${args[@]}"
EOF
    chmod +x "$sb"/bin/*
}

reset_state() {  # sandbox
    rm -rf "$1/xs" "$1/run" "$1/lock" "$1/losetup.log" "$1/udevadm.log"
    mkdir -p "$1/xs" "$1/run" "$1/lock"
}

# backend entry as libxl writes it before it runs the script
xs_entry() {  # sandbox params
    local d="$1/xs/backend/vbd/5/51712"
    mkdir -p "$d" "$1/xs/local/domain/5"
    printf '%s\n' "$2" > "$d/params"
    echo w > "$d/mode"
    echo 5 > "$d/frontend-id"
    echo 2 > "$d/state"
    echo uuid5 > "$1/xs/local/domain/5/vm"
}

run_block() {  # sandbox command
    SB="$1" PATH="$1/bin:$PATH" XENBUS_PATH=backend/vbd/5/51712 \
        XENBUS_BASE_PATH=backend XENBUS_TYPE=vbd bash "$1/block" "$2"
}

fail=0
expect() {  # description actual expected
    if [ "$2" = "$3" ]; then echo "ok   $1: $2"; else echo "FAIL $1: got $2, want $3"; fail=1; fi
}

for t in base fixed; do
    make_sandbox "$t"
    sb="$RUN/hotplug-$t"
    echo "-- $t tree: file-backed disk, remove runs twice"
    reset_state "$sb"
    img="$sb/disk.img"
    : > "$img"
    xs_entry "$sb" "$img"
    run_block "$sb" add
    expect "$t add records the loop device" "$(cat "$sb"/run/*-node)" /dev/loop99
    run_block "$sb" remove
    run_block "$sb" remove
    calls="$(grep -c '^losetup -d /dev/loop99$' "$sb/losetup.log")"
    left="$(find "$sb/run" -type f | wc -l)"
    if [ "$t" = fixed ]; then
        expect "$t losetup -d calls after two removes" "$calls" 1
        expect "$t stored files left after remove" "$left" 0
    else
        expect "$t losetup -d calls after two removes (the defect)" "$calls" 2
        expect "$t stored files left after remove (the defect)" "$left" 4
    fi
done

if [ "$(id -u)" = 0 ] && mknod "$RUN/blk probe" b 7 98 2>/dev/null; then
    rm -f "$RUN/blk probe"
    for t in base fixed; do
        sb="$RUN/hotplug-$t"
        echo "-- $t tree: block device, remove runs twice"
        reset_state "$sb"
        dev="$sb/blkdisk"
        mknod "$dev" b 7 98
        xs_entry "$sb" "$dev"
        run_block "$sb" add
        run_block "$sb" remove
        run_block "$sb" remove
        # the udev trigger of patch 1005 still runs on every remove and add
        expect "$t udevadm calls" "$(grep -c '^udevadm$' "$sb/udevadm.log")" 3
        expect "$t udevadm target" "$(sort -u "$sb/udevadm.log" | grep -c -x '  arg: --parent-match=/sys/class/block/blkdisk')" 1
        left="$(find "$sb/run" -type f | wc -l)"
        if [ "$t" = fixed ]; then
            expect "$t stored files left after remove" "$left" 0
        else
            expect "$t stored files left after remove (the defect)" "$left" 3
        fi
        rm -f "$dev"
    done
else
    echo "SKIP block device case: needs root to create a block device node"
fi
[ "$fail" = 0 ]
echo "hotplug block: the patched script forgets its state on remove and ignores a replayed remove"
