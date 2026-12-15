set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XEN_REPO=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc/xen

# 1. Extract clean qemu-9.0.2 and patch for 4 FRCD registers
mkdir -p "$LANE/builds/qemu-4frcd"
if [ ! -x "$LANE/builds/qemu-4frcd/build/qemu-system-x86_64" ]; then
  rm -rf "$LANE/builds/qemu-4frcd/src" "$LANE/builds/qemu-4frcd/build"
  mkdir -p "$LANE/builds/qemu-4frcd/src" "$LANE/builds/qemu-4frcd/build"
  tar -xf /srv/qubes-lab/tcb/dl/qemu-9.0.2.tar.xz --strip-components=1 -C "$LANE/builds/qemu-4frcd/src"
  cat << 'PYQEMU' > "$LANE/scripts/patch_qemu_4frcd.py"
import os

src = "/srv/qubes-lab/runs/completion-20261212/XK-e2e/builds/qemu-4frcd/src"

p1 = os.path.join(src, "include/hw/i386/intel_iommu.h")
with open(p1) as f: t = f.read()
assert "#define DMAR_REG_SIZE               0x230" in t
with open(p1, "w") as f: f.write(t.replace("#define DMAR_REG_SIZE               0x230", "#define DMAR_REG_SIZE               0x260", 1))

p2 = os.path.join(src, "hw/i386/intel_iommu_internal.h")
with open(p2) as f: t = f.read()
assert "#define DMAR_FRCD_REG_NR        1ULL" in t
with open(p2, "w") as f: f.write(t.replace("#define DMAR_FRCD_REG_NR        1ULL", "#define DMAR_FRCD_REG_NR        4ULL", 1))

p3 = os.path.join(src, "hw/i386/intel_iommu.c")
with open(p3) as f: t = f.read()

old_write = """    /* Fault Recording Registers, 128-bit */
    case DMAR_FRCD_REG_0_0:"""
hook_write = """    if (addr >= DMAR_FRCD_REG_OFFSET &&
        addr < DMAR_FRCD_REG_OFFSET + 16 * DMAR_FRCD_REG_NR) {
        uint32_t idx = (addr - DMAR_FRCD_REG_OFFSET) / 16;
        uint32_t off = (addr - DMAR_FRCD_REG_OFFSET) % 16;
        if (off == 0) {
            if (size == 4) { vtd_set_long(s, addr, val); }
            else { vtd_set_quad(s, addr, val); }
        } else if (off == 4) {
            assert(size == 4);
            vtd_set_long(s, addr, val);
        } else if (off == 8) {
            if (size == 4) { vtd_set_long(s, addr, val); }
            else { vtd_set_quad(s, addr, val); vtd_update_fsts_ppf(s); }
        } else if (off == 12) {
            assert(size == 4);
            vtd_set_long(s, addr, val);
            vtd_update_fsts_ppf(s);
        }
        if (getenv("XKE2E_TRACE_FRCD")) {
            fprintf(stderr, "[QEMU-VTD-FRCD] MMIO write FRCD[%u]+%u (size=%u) val=0x%" PRIx64
                    " -> FRCD[%u].F=%d FSTS=0x%x (PPF=%d)\\n",
                    idx, off, size, val, idx, vtd_is_frcd_set(s, idx),
                    vtd_get_long_raw(s, DMAR_FSTS_REG),
                    !!(vtd_get_long_raw(s, DMAR_FSTS_REG) & VTD_FSTS_PPF));
            fflush(stderr);
        }
        return;
    }

    switch (addr) {"""
assert "    switch (addr) {" in t
t = t.replace("    switch (addr) {", hook_write, 1)

old_init = """    /* Fault Recording Registers, 128-bit */
    vtd_define_quad(s, DMAR_FRCD_REG_0_0, 0, 0, 0);
    vtd_define_quad(s, DMAR_FRCD_REG_0_2, 0, 0, 0x8000000000000000ULL);"""
new_init = """    /* Fault Recording Registers, 128-bit */
    for (int i = 0; i < DMAR_FRCD_REG_NR; i++) {
        vtd_define_quad(s, DMAR_FRCD_REG_OFFSET + i * 16, 0, 0, 0);
        vtd_define_quad(s, DMAR_FRCD_REG_OFFSET + i * 16 + 8, 0, 0, 0x8000000000000000ULL);
    }
    if (getenv("XKE2E_SEED_FRCD")) {
        for (uint16_t i = 0; i < 3; i++) {
            vtd_record_frcd(s, i, 0x0000000000000100ULL + i, 0xdead0000ULL + (i << 12));
            vtd_set_frcd_and_update_ppf(s, i);
        }
        fprintf(stderr, "[QEMU-VTD-FRCD] reset seeded NFR=%llu: FRCD[0].F=%d FRCD[1].F=%d FRCD[2].F=%d FRCD[3].F=%d FSTS=0x%x (PPF=%d)\\n",
                (unsigned long long)DMAR_FRCD_REG_NR,
                vtd_is_frcd_set(s, 0), vtd_is_frcd_set(s, 1),
                vtd_is_frcd_set(s, 2), vtd_is_frcd_set(s, 3),
                vtd_get_long_raw(s, DMAR_FSTS_REG),
                !!(vtd_get_long_raw(s, DMAR_FSTS_REG) & VTD_FSTS_PPF));
        fflush(stderr);
    }"""
assert old_init in t
t = t.replace(old_init, new_init, 1)
with open(p3, "w") as f: f.write(t)
print("Patched QEMU 9.0.2 for 4 FRCD registers")
PYQEMU
  python3 "$LANE/scripts/patch_qemu_4frcd.py"
  cd "$LANE/builds/qemu-4frcd/build"
  ../src/configure --target-list=x86_64-softmmu --enable-kvm --enable-slirp --disable-docs --disable-gtk --disable-sdl --disable-vnc --disable-spice --disable-opengl > "$LANE/logs/qemu-4frcd-configure.log" 2>&1 || \
  ../src/configure --target-list=x86_64-softmmu --enable-kvm --disable-docs --disable-gtk --disable-sdl --disable-vnc --disable-spice --disable-opengl > "$LANE/logs/qemu-4frcd-configure.log" 2>&1
  ninja -j6 qemu-system-x86_64 > "$LANE/logs/qemu-4frcd-build.log" 2>&1
  echo "Built 4-FRCD qemu-system-x86_64 OK"
fi

# 2. Build staging tools (fd1959f8f6f5) + patched libxenlight.so + patched vchan-socket-proxy
if [ ! -d "$LANE/wt-tools" ]; then
  git -C "$XEN_REPO" worktree add --detach "$LANE/wt-tools" fd1959f8f6f5
fi
cd "$LANE/wt-tools"
if [ ! -d "$LANE/wt-tools/tools/qemu-xen-dir" ]; then
  mkdir -p "$LANE/wt-tools/tools/qemu-xen-dir"
  tar -xf /srv/qubes-lab/tcb/dl/qemu-9.0.2.tar.xz --strip-components=1 -C "$LANE/wt-tools/tools/qemu-xen-dir"
fi
if [ ! -f "$LANE/builds/dest-tools-stock/usr/sbin/xl" ]; then
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var \
    --disable-stubdom --disable-docs --enable-systemd --disable-ocamltools \
    --with-system-seabios=/usr/share/seabios/bios-256k.bin \
    --disable-ipxe --disable-rombios --disable-golang > "$LANE/logs/tools-configure.log" 2>&1
  make -j6 dist-tools DESTDIR="$LANE/builds/dest-tools-stock" > "$LANE/logs/tools-build.log" 2>&1
  rm -rf "$LANE/builds/dest-tools-stock"
  make install-tools DESTDIR="$LANE/builds/dest-tools-stock" >> "$LANE/logs/tools-build.log" 2>&1
  echo "Built stock staging tools OK"
fi

mkdir -p "$LANE/builds/patched-tools"
# Build patched libxenlight.so (xk/qmp)
git -C "$LANE/wt-tools" checkout -- tools/libs/light/libxl_qmp.c tools/vchan/vchan-socket-proxy.c
git -C "$LANE/wt-xen" diff fd1959f8f6f5..xk/qmp | git -C "$LANE/wt-tools" apply
make -C "$LANE/wt-tools/tools/libs/light" -j6 > "$LANE/logs/build-patched-libxl.log" 2>&1
cp -a "$LANE/wt-tools/tools/libs/light"/libxenlight.so* "$LANE/builds/patched-tools/"
git -C "$LANE/wt-tools" checkout -- tools/libs/light/libxl_qmp.c

# Build patched vchan-socket-proxy (xk/vchan)
git -C "$LANE/wt-xen" diff fd1959f8f6f5..xk/vchan | git -C "$LANE/wt-tools" apply
make -C "$LANE/wt-tools/tools/vchan" -j6 > "$LANE/logs/build-patched-vchan.log" 2>&1
cp -a "$LANE/wt-tools/tools/vchan/vchan-socket-proxy" "$LANE/builds/patched-tools/vchan-socket-proxy"
git -C "$LANE/wt-tools" checkout -- tools/vchan/vchan-socket-proxy.c

echo "ALL TOOLS AND QEMU-4FRCD BUILDS SUCCEEDED"
