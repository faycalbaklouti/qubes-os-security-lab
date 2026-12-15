
set -u
W=/srv/lanes/EXP-U47/w; D=$W/dbg/trimdrain/fuzzfix; rm -rf $D; mkdir -p $D
export EXPU47_ROOT=$W
. /srv/lanes/EXP-U47/tmp/h/targets.sh
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=/srv/lanes/EXP-U47/tmp/h/ubsan.supp
for b in r43f2 r43f2trim; do
  export QEMU_FUZZ_ARGS="${ARGS[ide-hd]} -L $W/bin/$b/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[ide-hd]}"
  for s in 404 707 808; do
    mkdir -p $D/$b-c$s; cp -a $W/dbg/ide-seedfind/base/. $D/$b-c$s/
    nice -n 10 timeout 200 $W/bin/$b/qemu-fuzz-i386 --fuzz-target=generic-fuzz -seed=$s -reload=0 -max_total_time=180 -artifact_prefix=$D/$b-a$s- $D/$b-c$s > $D/$b-s$s.log 2>&1
    echo "$b seed=$s rc=$? $(grep -aoE 'Assertion .{0,70}failed|ERROR: AddressSanitizer: [a-z-]+|runtime error: .{0,60}|Done [0-9]+ runs' $D/$b-s$s.log | head -1)"
  done
done
