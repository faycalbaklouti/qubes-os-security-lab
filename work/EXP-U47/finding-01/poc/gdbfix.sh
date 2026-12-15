
set -u
W=/srv/lanes/EXP-U47/w; D=$W/dbg/trimdrain/gdbfix; rm -rf $D; mkdir -p $D/c
cp -a $W/dbg/ide-seedfind/base/. $D/c/
export EXPU47_ROOT=$W
. /srv/lanes/EXP-U47/tmp/h/targets.sh
export QEMU_FUZZ_ARGS="${ARGS[ide-hd]} -L $W/bin/r43f2trim/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[ide-hd]}"
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=0:abort_on_error=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=/srv/lanes/EXP-U47/tmp/h/ubsan.supp
cat > $D/cmds.gdb <<GDB
set pagination off
handle SIGALRM nostop noprint pass
handle SIGUSR1 nostop noprint pass
run --fuzz-target=generic-fuzz -seed=404 -reload=0 -max_total_time=200 -artifact_prefix=$D/ $D/c
frame 5
p s->unit
p s->dma_cmd
p s->bus->bus_id
p *(DMAAIOCB *)(s->bus->dma->aiocb)
p ((DMAAIOCB *)(s->bus->dma->aiocb))->sg->nsg
p bounce
p s->bus->ifs[0].sg.nsg
p s->bus->ifs[1].sg.nsg
p *s->bus->ifs[0].blk
quit
GDB
timeout 300 gdb -batch -x $D/cmds.gdb $W/bin/r43f2trim/qemu-fuzz-i386 > $D/gdb.log 2>&1
grep -aE '^\$[0-9]+ = ' $D/gdb.log | cut -c1-900
