#!/bin/bash
# EXP-U20 fuzz build of the stubdom QEMU: upstream tarball + the branch's Qubes patch
# queue (same order as series), built with libFuzzer + ASan + UBSan, at most 8 cores.
# usage: build.sh release4.3|main
set -euo pipefail
B=$1
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
S=$D/src
V=$(sed -n 's/^QEMU_VERSION := //p' "$S/stubdom-$B/Makefile.vars")
W=$D/build-$B
echo "== build $B qemu=$V stubdom=$(git -C "$S/stubdom-$B" rev-parse HEAD) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rm -rf "$W"; mkdir -p "$W"; cd "$W"
tar -xf "$S/qemu-$V.tar.xz" --strip-components=1
while read -r p; do
  case "$p" in ''|\#*) continue;; esac
  if patch -p1 --forward --batch < "$S/stubdom-$B/qemu/patches/$p" > "$D/logs/patch-$B-$p.log" 2>&1; then
    echo "applied $p"
  else
    echo "FAILED $p"; cat "$D/logs/patch-$B-$p.log"; exit 1
  fi
done < "$S/stubdom-$B/qemu/patches/series"

# qemu/gui-agent is a git submodule holding the Qubes GUI display backend; this test
# build has no display backend, so patch 0004's subdir('gui-agent') gets an empty stub.
mkdir -p ui/gui-agent/include
echo "# EXP-U20 fuzz build: Qubes GUI display backend not built" > ui/gui-agent/meson.build
cp "$S/gui-agent-$B/include/qubes-gui-qemu.h" ui/gui-agent/include/
# Test-only stand-in for qubesgui_alloc_surface_data() (and the main branch's
# qubesgui_free_image_data()) from gui-agent-qemu/qubes-gui.c at the pinned submodule
# commit: identical size arithmetic, plain page-aligned memory instead of grant pages.
cat > ui/gui-agent/expu20-surface-stub.c <<'STUB'
#include "qemu/osdep.h"
#include "ui/console.h"
#include "qubes-gui-qemu.h"

#define XC_PAGE_SHIFT 12
#define XC_PAGE_SIZE (1UL << XC_PAGE_SHIFT)

uint32_t qubesgui_domid;

uint8_t *qubesgui_alloc_surface_data(int width, int height, uint32_t **refs)
{
    size_t pages;
    void *data;

    pages = ((width * height * 4) + XC_PAGE_SIZE - 1) >> XC_PAGE_SHIFT;
    *refs = calloc(pages, sizeof(uint32_t));
    if (*refs == NULL || pages == 0) {
        return NULL;
    }
    if (posix_memalign(&data, XC_PAGE_SIZE, pages << XC_PAGE_SHIFT)) {
        return NULL;
    }
    memset(data, 0, pages << XC_PAGE_SHIFT);
    return data;
}
STUB
if grep -q qubesgui_free_image_data ui/gui-agent/include/qubes-gui-qemu.h; then
  cat >> ui/gui-agent/expu20-surface-stub.c <<'STUB'

void qubesgui_free_image_data(pixman_image_t *image, void *opaque)
{
    free(pixman_image_get_data(image));
}
STUB
fi
if grep -q "'display-surface.c'," ui/meson.build; then CALLER=display-surface.c; else CALLER=console.c; fi
sed -i "0,/'$CALLER',/s//'$CALLER',\n  'gui-agent\/expu20-surface-stub.c',/" ui/meson.build
grep -q "gui-agent/expu20-surface-stub.c" ui/meson.build || { echo "stub not added to ui/meson.build"; exit 1; }
echo "gui-agent stub next to $CALLER"
sed -i "s/dependency('vchan-xen', required: true/dependency('vchan-xen', required: false/" meson.build
grep -c "dependency('vchan-xen', required: false" meson.build | grep -qx 1 || { echo "vchan-xen line not found"; exit 1; }

python3 - <<'PY'
import re
f = "tests/qtest/fuzz/generic_fuzz.c"
s = open(f).read()
hook = '''
/*
 * EXP-U20 test-only hook (not part of any shipped build): when EXPU20_GFX_UPDATE
 * is set, refresh every console after each clock step and at the end of each
 * input, the way the Qubes stubdom GUI backend refreshes the display all the time.
 * This lets the fuzzer reach the VGA/cirrus draw code that a display-less
 * qtest run never calls.
 */
static void expu20_gfx_update(void)
{
    static int enabled = -1;
    int i;

    if (enabled < 0) {
        enabled = getenv("EXPU20_GFX_UPDATE") != NULL;
    }
    if (!enabled) {
        return;
    }
    for (i = 0; ; i++) {
        QemuConsole *con = qemu_console_lookup_by_index(i);
        if (!con) {
            break;
        }
        graphic_hw_update(con);
    }
}
'''
anchors = [
    ('#include "generic_fuzz_configs.h"\n', '#include "generic_fuzz_configs.h"\n#include "ui/console.h"\n'),
    ('static void op_clock_step(QTestState *s, const unsigned char *data, size_t len)\n{\n    qtest_clock_step_next(s);\n}\n',
     hook + '\nstatic void op_clock_step(QTestState *s, const unsigned char *data, size_t len)\n{\n    qtest_clock_step_next(s);\n    expu20_gfx_update();\n}\n'),
    ('        g_array_set_size(dma_regions, 0);\n    }\n    fuzz_reset(s);\n',
     '        g_array_set_size(dma_regions, 0);\n    }\n    expu20_gfx_update();\n    fuzz_reset(s);\n'),
]
for old, new in anchors:
    assert s.count(old) == 1, ("anchor not found exactly once", old[:60])
    s = s.replace(old, new)
open(f, "w").write(s)
print("harness hook inserted")
PY

if grep -q "option('sanitizers'" meson_options.txt; then SAN="--enable-sanitizers"; else SAN="--enable-asan --enable-ubsan"; fi
mkdir build && cd build
CC=clang CXX=clang++ ../configure --target-list=i386-softmmu --enable-fuzzing $SAN \
  --disable-werror --disable-docs --disable-tools --disable-guest-agent --enable-slirp --disable-xen \
  > "$D/logs/configure-$B.log" 2>&1 || { tail -40 "$D/logs/configure-$B.log"; exit 1; }
echo "configured ($SAN)"
taskset -c 0-7 nice -n 5 ninja -j8 qemu-fuzz-i386 > "$D/logs/ninja-$B.log" 2>&1 || { tail -60 "$D/logs/ninja-$B.log"; exit 1; }
ls -la qemu-fuzz-i386
./qemu-fuzz-i386 2>&1 | grep -c "generic-fuzz-" || true
echo "== built $B $(date -u +%FT%TZ)"
