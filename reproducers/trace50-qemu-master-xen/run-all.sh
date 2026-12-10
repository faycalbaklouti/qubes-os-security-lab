#!/bin/bash
# Builds every harness against the pre-fix (master) and post-fix build trees
# and runs each scenario.  Writes one log per run to logs/ and a summary.
R=${QEMU_RUN_DIR:-/tmp/qemu-xen}
H=$R/harness
cd "$H"
declare -A BLD=([pre]=$R/qemu/build-pre [post]=$R/qemu-post/build-post)
mkdir -p logs
: > logs/summary.txt
for v in pre post; do
    B=${BLD[$v]}
    rm -f $v/libqom.a && ar rcs $v/libqom.a $B/libqom.a.p/*.o
    ./build-harness.sh $B test-xen-usb libsystem.a.p/hw_usb_xen-usb.c.o $H/$v
    EXTRA_LIBS="-Wl,--start-group $H/$v/libqom.a $B/libqemuutil.a -Wl,--end-group" \
        ./build-harness.sh $B test-xen-mapcache libsystem.a.p/hw_xen_xen-mapcache.c.o $H/$v
    ./build-harness.sh $B test-xen-hvm-dirty libqemu-x86_64-softmmu.a.p/hw_i386_xen_xen-hvm.c.o $H/$v
done
export ASAN_OPTIONS=detect_leaks=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1
run() {
    local v=$1 t=$2 s=$3 log=logs/$v-$2-$3.log
    { echo "\$ $v/$t $s"; ./$v/$t $s; echo "exit=$?"; } > $log 2>&1
    printf '%-5s %-20s %-10s %s\n' $v $t $s "$(tail -1 $log)" >> logs/summary.txt
}
for v in pre post; do
    for s in port0 addr128 addr0 addrN; do run $v test-xen-usb $s; done
    for s in grow offset; do run $v test-xen-hvm-dirty $s; done
    for s in lookup invalidate; do run $v test-xen-mapcache $s; done
done
cat logs/summary.txt
