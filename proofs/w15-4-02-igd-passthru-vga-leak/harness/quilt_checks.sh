#!/bin/bash
# Run the real quilt push -a (scripts/quilt-wrapper, as Makefile.stubdom does) with the
# whole QEMU patch series, 0022 included, on fresh copies of the QEMU 9.0.2
# (release4.3) and 11.1.3 (main) sources, and record the exit codes.
. <workdir>/env.sh
cd $W/work/qemu-src
rm -rf q902-quilt q1113-quilt
cp -al qemu-9.0.2 q902-quilt
cp -al qemu-11.1.3 q1113-quilt
: > $W/logs/quilt-exit.txt
run_quilt() {
    repo=$1; tree=$2; label=$3
    rm -rf $tree/.patches $tree/.pc
    cp -aL $repo/qemu/patches $tree/.patches
    cd $repo
    scripts/quilt-wrapper -C $tree -. push -a > $W/logs/quilt-$label.log 2>&1
    rc=$?
    echo "$label exit=$rc applied=$(grep -c '^Applying patch' $W/logs/quilt-$label.log)" | tee -a $W/logs/quilt-exit.txt
    awk '/^Applying patch .*0022-/{p=1;print;next} /^Applying patch/{p=0} p' $W/logs/quilt-$label.log | sed 's/^/    0022 block: /' | tee -a $W/logs/quilt-exit.txt
}
run_quilt $W/work/stubdom-r43 $W/work/qemu-src/q902-quilt "release4.3-qemu9.0.2"
run_quilt $W/work/qubes-vmm-xen-stubdom-linux $W/work/qemu-src/q1113-quilt "main-qemu11.1.3"
