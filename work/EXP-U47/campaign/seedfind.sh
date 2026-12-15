
set -u
B=$1
D=/srv/lanes/EXP-U47/w/dbg/ide-seedfind/xb-$B
rm -rf $D; mkdir -p $D
export EXPU47_ROOT=/srv/lanes/EXP-U47/w
. /srv/lanes/EXP-U47/tmp/h/targets.sh
export QEMU_FUZZ_ARGS="${ARGS[ide-hd]} -L /srv/lanes/EXP-U47/w/bin/$B/pc-bios"
export QEMU_FUZZ_OBJECTS="${OBJS[ide-hd]}"
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=/srv/lanes/EXP-U47/tmp/h/ubsan.supp
for s in 404 505 606; do
  mkdir -p $D/c$s; cp -a /srv/lanes/EXP-U47/w/dbg/ide-seedfind/base/. $D/c$s/
  nice -n 10 timeout 100 /srv/lanes/EXP-U47/w/bin/$B/qemu-fuzz-i386 --fuzz-target=generic-fuzz -seed=$s -reload=0 -max_total_time=90 -artifact_prefix=$D/a$s- $D/c$s > $D/s$s.log 2>&1
  echo "$B seed=$s rc=$? $(grep -aoE 'Assertion .{0,70}failed|ERROR: AddressSanitizer: [a-z-]+|runtime error: .{0,50}' $D/s$s.log | head -1)"
done
