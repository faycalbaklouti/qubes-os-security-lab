set -e
B=$(mktemp -d /srv/scratch-XEN-CPU-SIDECHAN-EVAL-20261217-ver/guest-build2.XXXX)
cd $B
cp /srv/lanes/XEN-CPU-SIDECHAN-EVAL-20261217-ver/work/lab/guest/*.c .
gcc -O2 -Wall -Wextra -Werror -mgeneral-regs-only -c rxloop.c -o rxloop.o
gcc -O2 -Wall -Wextra -Werror -c txloop.c -o txloop.o
gcc -O2 -Wall -Wextra -Werror -static -o init init.c rxloop.o txloop.o
echo "rx_measure vector instructions: $(objdump -d --no-show-raw-insn init | awk '/<rx_measure>:/,/^$/' | grep -c -E '%[xyz]mm|vzero|fxsave|xsave|fxrstor|xrstor' || true)"
objdump -d --no-show-raw-insn init | awk '/<rx_measure>:/,/^$/' | grep -E 'xgetbv|rdtsc' | head -3
mkdir -p root/dev root/proc
cp init root/init
(cd root && find . | cpio -o -H newc --quiet | gzip -9 > ../xcs-initrd.cpio.gz)
ls -la xcs-initrd.cpio.gz
sha256sum xcs-initrd.cpio.gz init
cp xcs-initrd.cpio.gz /srv/lanes/XEN-CPU-SIDECHAN-EVAL-20261217-ver/work/lab/xcs-initrd.cpio.gz
echo BUILD_DIR=$B
