set -e
B=$(mktemp -d /tmp/guest-build2.XXXX)
cd $B
cp ./guest/*.c .
gcc -O2 -Wall -Wextra -Werror -mgeneral-regs-only -c rxloop.c -o rxloop.o
gcc -O2 -Wall -Wextra -Werror -c txloop.c -o txloop.o
gcc -O2 -Wall -Wextra -Werror -static -o init init.c rxloop.o txloop.o
echo "rx_measure vector instructions: $(objdump -d --no-show-raw-insn init | awk '/<rx_measure>:/,/^$/' | grep -c -E '%[xyz]mm|vzero|fxsave|xsave|fxrstor|xrstor' || true)"
objdump -d --no-show-raw-insn init | awk '/<rx_measure>:/,/^$/' | grep -E 'xgetbv|rdtsc' | head -3
mkdir -p root/dev root/proc
cp init root/init
(cd root && find . | cpio -o -H newc --quiet | gzip -9 > ../probe-initrd.cpio.gz)
ls -la probe-initrd.cpio.gz
sha256sum probe-initrd.cpio.gz init
cp probe-initrd.cpio.gz ./probe-initrd.cpio.gz
echo BUILD_DIR=$B
