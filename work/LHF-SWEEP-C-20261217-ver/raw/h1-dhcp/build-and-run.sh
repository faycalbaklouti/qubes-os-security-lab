#!/bin/bash
set -u
cd "$(dirname "$0")"
SRC=${SRC:-/srv/lanes/LHF-SWEEP-C-20261217-ver/src/qubes-vmm-xen-stubdom-legacy/stubdom-dhcp/dhcpserver.c}
INC="-Iinc -Ilwip/src/include -Ilwip/src/include/ipv4 -include lwip/inet.h -DINADDR_ANY=0x00000000UL"
COMMON="-g -Wno-format -Wno-int-conversion -Wno-incompatible-pointer-types -Wno-implicit-function-declaration"
echo "host: $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "compiler: $(gcc --version | head -1)"
echo "dhcpserver.c sha256: $(sha256sum "$SRC" | cut -d' ' -f1)"
echo "lwip-1.3.0.tar.gz sha256: $(sha256sum lwip-1.3.0.tar.gz | cut -d' ' -f1)"
gcc $COMMON -O1 -fsanitize=address -fno-omit-frame-pointer $INC -o dhcp-asan "$SRC" driver.c || exit 1
gcc $COMMON -O2 $INC -o dhcp-plain "$SRC" driver.c || exit 1
echo "== ASan build, control case"
./dhcp-asan control 2>&1; echo "exit=$?"
echo "== ASan build, crafted case"
ASAN_OPTIONS=detect_leaks=0 ./dhcp-asan attack 2>&1 | grep -v "^    #[4-9]\|^    #[1-9][0-9]" ; echo "exit=${PIPESTATUS[0]}"
echo "== plain -O2 build (stack painted with 0xa5 before each call)"
./dhcp-plain both 2>&1; echo "exit=$?"
