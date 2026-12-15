#!/bin/sh
# usage: fuzz-build.sh <version>   (tree in /srv/qubes-lab/runs/EXP-U56/fuzz/xen-<version>)
set -eu
v=$1
top=/srv/qubes-lab/runs/EXP-U56/fuzz
src=$top/xen-$v
log=$top/build-$v.log
exec >"$log" 2>&1
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
echo "clang: $(clang --version | head -1)"
cd "$src"
./configure --disable-stubdom --disable-pvshim --disable-docs --disable-xen \
    --with-system-qemu --disable-ocamltools --disable-golang --disable-seabios \
    --disable-rombios --disable-ipxe --disable-qemu-traditional >configure.log 2>&1 ||
    { tail -30 configure.log; exit 1; }
nice -n 19 make clang=y -C tools/include -j8
san="-fsanitize=address,fuzzer-no-link -fno-omit-frame-pointer -g"
cd tools/fuzz/x86_instruction_emulator
# 4.19.6 predates upstream's libfuzzer-harness rule (b518013ca1); add the same rule.
cat >lf.mk <<'EOF'
libfuzzer-harness: $(OBJS) cpuid.o wrappers.o
	$(CC) $(CFLAGS) $(LIB_FUZZING_ENGINE) -fsanitize=fuzzer $(addprefix -Wl$(comma)--wrap=,$(WRAPPED)) $^ -o $@
EOF
mkf="-f Makefile"
grep -q '^libfuzzer-harness:' Makefile || mkf="-f Makefile -f lf.mk"
nice -n 19 make $mkf clang=y -j8 libfuzzer-harness \
    EXTRA_CFLAGS_XEN_TOOLS="$san" LIB_FUZZING_ENGINE="$san"
ls -la libfuzzer-harness
cd ../cpu-policy
# afl-policy-fuzzer.c only has an AFL main(); reuse its check_policy() under libFuzzer.
cat >lf-policy-fuzzer.c <<'EOF'
#define main afl_main
#include "afl-policy-fuzzer.c"
#undef main
#include <stddef.h>
#include <stdint.h>
#include <string.h>
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    struct cpu_policy *cp;

    if ( size > sizeof(*cp) )
        return 0;
    cp = calloc(1, sizeof(*cp));
    if ( !cp )
        return 0;
    memcpy(cp, data, size);
    /* check_policy() zeroes trailing padding only; the gap before arch_caps never round-trips. */
    memset((char *)cp + offsetof(struct cpu_policy, platform_info) +
           sizeof(cp->platform_info), 0,
           offsetof(struct cpu_policy, arch_caps) -
           offsetof(struct cpu_policy, platform_info) - sizeof(cp->platform_info));
    check_policy(cp);
    free(cp);
    return 0;
}
EOF
lib=$(make -s -f - print-lib <<'EOF'
XEN_ROOT = $(CURDIR)/../../..
lib-y :=
include $(XEN_ROOT)/xen/arch/x86/lib/cpu-policy/Makefile.common
print-lib:
	@echo $(lib-y)
EOF
) || lib="msr.o cpuid.o"
echo "policy lib objs: $lib"
nice -n 19 make clang=y $lib lf-policy-fuzzer.o \
    EXTRA_CFLAGS_XEN_TOOLS="$san" || true
if [ -f lf-policy-fuzzer.o ]; then
    clang $san -fsanitize=fuzzer lf-policy-fuzzer.o $lib -o lf-policy-fuzzer
    ls -la lf-policy-fuzzer
fi
echo BUILD-DONE
