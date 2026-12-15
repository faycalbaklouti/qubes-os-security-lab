
set -u
D=/srv/lanes/EXP-U47/w/dbg/trimdrain; W=/srv/lanes/EXP-U47/w
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=/srv/lanes/EXP-U47/tmp/h/ubsan.supp
ARGS="-display none -machine accel=qtest -m 512M -machine pc -nodefaults -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
mkdir -p $D/out
for b in masterplain mastertrim; do
  Q=$W/build-$b/build/qemu-system-i386
  echo "$b sha256=$(sha256sum $Q | cut -c1-16)"
  for t in trim-control trim-srst; do for n in 1 2 3; do
    timeout 120 python3 $D/qtest-batch.py $D/$t.qtest $Q $ARGS -L $W/build-masterplain/pc-bios > $D/out/$t.$b.run$n.txt 2>&1
    rc=$?
    echo "$b $t run$n rc=$rc $(grep -aoE 'Assertion .{0,70}failed|ERROR: AddressSanitizer: [a-z-]+|runtime error: .{0,60}' $D/out/$t.$b.run$n.txt | head -1) | $(grep -aE '^  < OK 0x' $D/out/$t.$b.run$n.txt | tr -d '\n')"
  done; done
done
for b in masterplain mastertrim; do
  cd $W/build-$b/build
  QTEST_QEMU_BINARY=./qemu-system-i386 QTEST_QEMU_STORAGE_DAEMON_BINARY=/bin/false timeout 900 ./tests/qtest/ide-test --tap -k > $D/out/ide-test.$b.txt 2>&1
  echo "ide-test $b rc=$? $(grep -c '^ok ' $D/out/ide-test.$b.txt) ok, $(grep -c '^not ok' $D/out/ide-test.$b.txt) not ok, $(grep -c '# SKIP' $D/out/ide-test.$b.txt) skip; trim cases: $(grep -E 'trim' $D/out/ide-test.$b.txt | tr '\n' ' ')"
done
