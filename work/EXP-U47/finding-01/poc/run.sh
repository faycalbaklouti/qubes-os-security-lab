
set -u
D=/srv/lanes/EXP-U47/w/dbg/trimdrain
W=/srv/lanes/EXP-U47/w
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=/srv/lanes/EXP-U47/tmp/h/ubsan.supp
ARGS="-display none -machine accel=qtest -m 512M -machine pc -nodefaults -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for b in masterplain r43 main2q; do
  Q=$W/build-$b/build/qemu-system-i386
  [ -x $Q ] || { echo "$b: no binary"; continue; }
  for t in trim-control trim-srst; do
    timeout 120 python3 $D/qtest-batch.py $D/$t.qtest $Q $ARGS -L $W/build-$b/pc-bios > $D/$t.on-$b.txt 2>&1
    rc=$?
    echo "$b $t rc=$rc $(grep -aoE 'Assertion .{0,70}failed|ERROR: AddressSanitizer: [a-z-]+|runtime error: .{0,60}' $D/$t.on-$b.txt | head -1) | $(grep -aE '^  < OK 0x' $D/$t.on-$b.txt | tr -d '\n')"
  done
done
