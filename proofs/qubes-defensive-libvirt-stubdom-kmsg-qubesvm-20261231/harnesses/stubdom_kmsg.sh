#!/bin/bash
# qubes-vmm-xen-stubdom-linux: init clears the ring buffer with dmesg -c.
set -euo pipefail
cd "$RUN/qubes-vmm-xen-stubdom-linux"
base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["qubes-vmm-xen-stubdom-linux"]["base"])' "$OUT/trees.json")"
sh -n rootfs/init
bash -n rootfs/gen
echo "syntax: rootfs/init and rootfs/gen parse"
git show "$base:rootfs/init" | grep -q '/proc/kmsg'
echo "base: rootfs/init drains /proc/kmsg"
if grep -q '/proc/kmsg' rootfs/init; then echo "FAIL: /proc/kmsg still read"; exit 1; fi
grep -qx 'dmesg -c >/dev/null' rootfs/init
grep -qx '    dmesg \\' rootfs/gen
grep -qx 'CONFIG_DMESG=y' busybox/busybox.config
echo "patched: dmesg -c in init, dmesg applet linked in gen, CONFIG_DMESG=y"
# dmesg must run before the emulator starts
dm_line="$(grep -n '^dmesg -c' rootfs/init | cut -d: -f1)"
qemu_line="$(grep -n '^qemu -sandbox' rootfs/init | cut -d: -f1)"
[ "$dm_line" -lt "$qemu_line" ]
echo "patched: dmesg -c runs before qemu (line $dm_line < $qemu_line)"
gcc -Wall -Wextra -Werror -o "$RUN/kmsg_model" "$OUT/harnesses/kmsg_model.c"
"$RUN/kmsg_model"
