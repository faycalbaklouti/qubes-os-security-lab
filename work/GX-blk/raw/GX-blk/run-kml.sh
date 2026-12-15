cd /root/e2e/GX-blk
./reattach-exp.sh kmemleak-patched-5-4-6 5 4 6 > /dev/null 2>&1
qvm-run -u root -p --no-gui e2e-gx-blkf "uname -r; mount -t debugfs none /sys/kernel/debug 2>/dev/null; echo scan > /sys/kernel/debug/kmemleak; sleep 6; echo scan > /sys/kernel/debug/kmemleak; echo unreferenced: \$(grep -c ^unreferenced /sys/kernel/debug/kmemleak); grep -A14 ^unreferenced /sys/kernel/debug/kmemleak | grep -c blkfront" | tee logs/reattach-kmemleak-patched-5-4-6/kmemleak-e2e-gx-blkf.txt
grep -E "rc=|read-ok" logs/reattach-kmemleak-patched-5-4-6/transcript.txt
