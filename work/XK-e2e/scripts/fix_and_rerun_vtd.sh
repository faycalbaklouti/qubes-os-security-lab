set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e

python3 - << 'PYFIX'
p = "/srv/qubes-lab/runs/completion-20261212/XK-e2e/builds/qemu-4frcd/src/hw/i386/intel_iommu.c"
with open(p) as f: t = f.read()

hook = """    if (addr >= DMAR_FRCD_REG_OFFSET &&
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

# Remove hook from vtd_mem_read
assert hook in t, "hook not found"
t = t.replace(hook, "    switch (addr) {", 1)

# Insert hook specifically into vtd_mem_write (right before Global Command Register)
target = """    switch (addr) {
    /* Global Command Register, 32-bit */"""
assert target in t, "vtd_mem_write switch not found"
t = t.replace(target, hook + "\n    /* Global Command Register, 32-bit */", 1)

# Also log DMAR_FSTS_REG write at the end of clear_fault_bits() so we see final FSTS & FRCD[0..3].F state!
fsts_target = """    case DMAR_FSTS_REG:
        assert(size == 4);
        vtd_set_long(s, addr, val);"""
fsts_rep = """    case DMAR_FSTS_REG:
        assert(size == 4);
        vtd_set_long(s, addr, val);
        if (getenv("XKE2E_TRACE_FRCD")) {
            fprintf(stderr, "[QEMU-VTD-FRCD] MMIO write DMAR_FSTS_REG val=0x%" PRIx64
                    " -> post-clear state: FRCD[0..3].F=[%d,%d,%d,%d] FSTS=0x%x (PPF=%d)\\n",
                    val, vtd_is_frcd_set(s, 0), vtd_is_frcd_set(s, 1),
                    vtd_is_frcd_set(s, 2), vtd_is_frcd_set(s, 3),
                    vtd_get_long_raw(s, DMAR_FSTS_REG),
                    !!(vtd_get_long_raw(s, DMAR_FSTS_REG) & VTD_FSTS_PPF));
            fflush(stderr);
        }"""
assert fsts_target in t
t = t.replace(fsts_target, fsts_rep, 1)

with open(p, "w") as f: f.write(t)
PYFIX

ninja -C "$LANE/builds/qemu-4frcd/build" -j6 qemu-system-x86_64 >/dev/null

# Update run_vtd_e2e.sh: drop caching-mode=on so boot takes 4s and use E820 reserved PFN 0x5ffdf for rmrr=
sed -i 's/intremap=on,caching-mode=on/intremap=on/g' "$LANE/scripts/run_vtd_e2e.sh"
sed -i 's/rmrr=0x100000=00:02.0/rmrr=0x5ffdf=00:02.0/g' "$LANE/scripts/run_vtd_e2e.sh"
bash "$LANE/scripts/run_vtd_e2e.sh"
