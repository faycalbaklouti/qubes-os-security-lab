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
