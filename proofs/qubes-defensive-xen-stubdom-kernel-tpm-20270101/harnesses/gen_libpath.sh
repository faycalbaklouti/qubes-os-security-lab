#!/bin/bash
# Runs the library-collecting block of rootfs/gen (from mkdir lib.new to the
# final mv) on a staged rootfs in a scratch directory, with LD_LIBRARY_PATH
# set to a list that has an empty entry or a good one.
#
# usage: gen_libpath.sh GEN_SCRIPT {with_empty_entry|without_empty_entry}
#
# The staged rootfs has /bin/busybox, /lib/libc.so, /usr/lib/libz.so and a
# library below the entry /opt/pa/lib. Exit status: 0 every file is in /lib
# or /bin after the run, 1 a file is missing, 2 setup error.
set -u
gen="$1"
scenario="$2"

run_dir="$(mktemp -d /tmp/gen-libpath.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

sed -n '/^mkdir "\$rootfs_dir"\/lib.new$/,/^mv "\$rootfs_dir"\/lib{.new,}$/p' "$gen" >"$run_dir/block.inc"
if ! grep -q 'lib.new' "$run_dir/block.inc" || ! grep -q 'unset IFS' "$run_dir/block.inc"; then
    echo "library block not found in $gen" >&2
    exit 2
fi

rootfs_dir="$run_dir/rootfs"
mkdir -p "$rootfs_dir"/bin "$rootfs_dir"/lib "$rootfs_dir"/usr/lib "$rootfs_dir"/opt/pa/lib
touch "$rootfs_dir"/bin/busybox "$rootfs_dir"/lib/libc.so "$rootfs_dir"/usr/lib/libz.so \
    "$rootfs_dir"/opt/pa/lib/libpulse.so

case "$scenario" in
    with_empty_entry) ld_path="/opt/pa/lib::/nonexistent" ;;
    without_empty_entry) ld_path="/opt/pa/lib:/nonexistent" ;;
    *) echo "unknown scenario '$scenario'" >&2; exit 2 ;;
esac

out="$(
    export rootfs_dir LD_LIBRARY_PATH="$ld_path"
    bash -e "$run_dir/block.inc" 2>&1
)"
rc=$?
missing=0
for f in bin/busybox lib/libc.so lib/libz.so lib/libpulse.so; do
    if [ ! -e "$rootfs_dir/$f" ]; then
        echo "missing after the run: $f"
        missing=1
    fi
done
if [ "$rc" -eq 0 ] && [ "$missing" -eq 0 ]; then
    echo "PASS $scenario"
    exit 0
fi
echo "FAIL $scenario (status $rc)"
[ -n "$out" ] && echo "$out" | head -n 5
exit 1
