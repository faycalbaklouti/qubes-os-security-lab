#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PAGE_SIZE_4K 4096U
#define MMIO_RO_SUBPAGE_GRAN 8U
#define BITMAP_WORDS ((PAGE_SIZE_4K / MMIO_RO_SUBPAGE_GRAN) / 64U)

struct mock_subpage_ro {
    uint8_t mmio_page[PAGE_SIZE_4K];
    uint64_t ro_elems[BITMAP_WORDS];
};

static void ro_set_range(struct mock_subpage_ro *e, unsigned int start, unsigned int size)
{
    assert((start % MMIO_RO_SUBPAGE_GRAN) == 0);
    assert((size % MMIO_RO_SUBPAGE_GRAN) == 0);
    assert(start + size <= PAGE_SIZE_4K);
    for (unsigned int off = start; off < start + size; off += MMIO_RO_SUBPAGE_GRAN) {
        unsigned int bit = off / MMIO_RO_SUBPAGE_GRAN;
        e->ro_elems[bit / 64U] |= (1ULL << (bit % 64U));
    }
}

static bool ro_test_bit(const struct mock_subpage_ro *e, unsigned int off)
{
    unsigned int bit = off / MMIO_RO_SUBPAGE_GRAN;
    return (e->ro_elems[bit / 64U] & (1ULL << (bit % 64U))) != 0;
}

enum write_res {
    WRES_WRITTEN = 0,
    WRES_IGNORED_RO = 1,
    WRES_UNHANDLEABLE = 2,
    WRES_ASSERT_UNREACHABLE = 3,
    WRES_IGNORED_UNSUPPORTED_LEN = 4
};

static enum write_res unpatched_0301_emulated_write(
    struct mock_subpage_ro *e, unsigned long offset,
    const void *p_data, unsigned int bytes, unsigned long cr2)
{
    if (((bytes | offset) & (bytes - 1U)) || !bytes || offset != cr2)
        return WRES_UNHANDLEABLE;

    unsigned int page_off = (unsigned int)(offset & (PAGE_SIZE_4K - 1U));
    if (ro_test_bit(e, page_off))
        return WRES_IGNORED_RO;

    uint8_t *addr = e->mmio_page;
    switch (bytes) {
    case 1:
        memcpy(addr, p_data, 1);
        return WRES_WRITTEN;
    case 2:
        memcpy(addr, p_data, 2);
        return WRES_WRITTEN;
    case 4:
        memcpy(addr, p_data, 4);
        return WRES_WRITTEN;
    case 8:
        memcpy(addr, p_data, 8);
        return WRES_WRITTEN;
    default:
        return WRES_ASSERT_UNREACHABLE;
    }
}

static enum write_res fixed_subpage_emulated_write(
    struct mock_subpage_ro *e, unsigned long offset,
    const void *p_data, unsigned int bytes, unsigned long cr2)
{
    if (((bytes | offset) & (bytes - 1U)) || !bytes || offset != cr2)
        return WRES_UNHANDLEABLE;

    if (bytes > sizeof(uint64_t))
        return WRES_IGNORED_UNSUPPORTED_LEN;

    unsigned int page_off = (unsigned int)(offset & (PAGE_SIZE_4K - 1U));
    if (ro_test_bit(e, page_off))
        return WRES_IGNORED_RO;

    uint8_t *addr = e->mmio_page + page_off;
    switch (bytes) {
    case 1:
    case 2:
    case 4:
    case 8:
        memcpy(addr, p_data, bytes);
        return WRES_WRITTEN;
    default:
        return WRES_IGNORED_UNSUPPORTED_LEN;
    }
}

static void test_w20_1_01_subpage_mmio(void)
{
    struct mock_subpage_ro m_unpatched;
    struct mock_subpage_ro m_fixed;
    memset(&m_unpatched, 0, sizeof(m_unpatched));
    memset(&m_fixed, 0, sizeof(m_fixed));

    ro_set_range(&m_unpatched, 0x000, 64);
    ro_set_range(&m_fixed, 0x000, 64);

    uint64_t init_dbc = 0x1122334455667788ULL;
    memcpy(&m_unpatched.mmio_page[0], &init_dbc, sizeof(init_dbc));
    memcpy(&m_fixed.mmio_page[0], &init_dbc, sizeof(init_dbc));

    uint64_t val = 0xAABBCCDDEEFF0011ULL;
    unsigned long gla = 0xFFFF000000008040UL;

    enum write_res r1 = unpatched_0301_emulated_write(&m_unpatched, gla, &val, 8, gla);
    enum write_res r2 = fixed_subpage_emulated_write(&m_fixed, gla, &val, 8, gla);
    assert(r1 == WRES_WRITTEN);
    assert(r2 == WRES_WRITTEN);

    uint64_t got_ro_unpatched = 0, got_rw_unpatched = 0;
    memcpy(&got_ro_unpatched, &m_unpatched.mmio_page[0x000], 8);
    memcpy(&got_rw_unpatched, &m_unpatched.mmio_page[0x040], 8);
    assert(got_ro_unpatched == val);
    assert(got_rw_unpatched == 0ULL);

    uint64_t got_ro_fixed = 0, got_rw_fixed = 0;
    memcpy(&got_ro_fixed, &m_fixed.mmio_page[0x000], 8);
    memcpy(&got_rw_fixed, &m_fixed.mmio_page[0x040], 8);
    assert(got_ro_fixed == init_dbc);
    assert(got_rw_fixed == val);

    uint8_t xmm_buf[16];
    memset(xmm_buf, 0x5A, sizeof(xmm_buf));
    enum write_res r3 = unpatched_0301_emulated_write(&m_unpatched, gla, xmm_buf, 16, gla);
    enum write_res r4 = fixed_subpage_emulated_write(&m_fixed, gla, xmm_buf, 16, gla);
    assert(r3 == WRES_ASSERT_UNREACHABLE);
    assert(r4 == WRES_IGNORED_UNSUPPORTED_LEN);

    printf("PASS W20-1-01: 0301 subpage_mmio_write_emulate omits +offset (overwrote R/O offset 0) and reaches ASSERT_UNREACHABLE on 16-byte store; fixed version isolates both.\n");
}

struct mock_pci_xs {
    bool bound_to_pciback;
    bool iommu_assigned;
    uint32_t iommu_owner;
    bool has_domid_key;
    uint32_t xs_domid;
    int reset_count;
    uint32_t iomem_granted_mask;
};

static bool mock_pci_assignable(const struct mock_pci_xs *xs)
{
    if (!xs->bound_to_pciback)
        return false;
    if (xs->has_domid_key)
        return false;
    return true;
}

static int mock_libxl_device_pci_add(
    struct mock_pci_xs *xs, uint32_t domid, bool is_hvm, bool guard_fix)
{
    bool domid_written = false;
    int rc = 0;

    if (is_hvm) {
        if (xs->iommu_assigned && xs->iommu_owner != domid) {
            rc = -1;
            goto done;
        }
    }

    if (!mock_pci_assignable(xs)) {
        rc = -2;
        goto done;
    }

    xs->has_domid_key = true;
    xs->xs_domid = domid;
    domid_written = true;
    xs->reset_count++;
    xs->iomem_granted_mask |= (1U << domid);

done:
    if (rc) {
        if (!guard_fix || domid_written) {
            xs->has_domid_key = false;
            xs->xs_domid = 0;
        }
    }
    return rc;
}

static void test_w20_1_03_pci_domid_lock_wipe(void)
{
    struct mock_pci_xs xs = {
        .bound_to_pciback = true,
        .iommu_assigned = true,
        .iommu_owner = 1,
        .has_domid_key = true,
        .xs_domid = 2,
        .reset_count = 0,
        .iomem_granted_mask = (1U << 1) | (1U << 2),
    };

    int rc1 = mock_libxl_device_pci_add(&xs, 4, false, false);
    assert(rc1 == -2);
    assert(xs.has_domid_key == false);
    assert(mock_pci_assignable(&xs) == true);

    int rc2 = mock_libxl_device_pci_add(&xs, 4, false, false);
    assert(rc2 == 0);
    assert(xs.reset_count == 1);
    assert((xs.iomem_granted_mask & (1U << 4)) != 0);

    struct mock_pci_xs xs_fix = {
        .bound_to_pciback = true,
        .iommu_assigned = true,
        .iommu_owner = 1,
        .has_domid_key = true,
        .xs_domid = 2,
        .reset_count = 0,
        .iomem_granted_mask = (1U << 1) | (1U << 2),
    };
    assert(mock_libxl_device_pci_add(&xs_fix, 4, false, true) == -2);
    assert(xs_fix.has_domid_key == true);
    assert(xs_fix.xs_domid == 2);
    assert(mock_libxl_device_pci_add(&xs_fix, 4, false, true) == -2);
    assert(xs_fix.reset_count == 0);
    assert((xs_fix.iomem_granted_mask & (1U << 4)) == 0);

    printf("PASS W20-1-03: Unpatched device_pci_add_done() wipes existing owner's /libxl/pci/<bdf>/domid on failed attach, letting 0607 PV stubdom reset/grant live PCI device on retry; domid_written guard prevents it.\n");
}

struct mock_page {
    uint64_t content;
    bool need_scrub;
    bool pv_stale_tlb_writable;
};

static bool run_page_scrub_sequence(bool apply_xsa511_fix, bool scrub_debug_active,
                                    bool *out_check_one_page_bugon,
                                    uint64_t *out_new_dom_content)
{
    struct mock_page pg = {
        .content = 0xDEADBEEFCAFEBABEULL,
        .need_scrub = true,
        .pv_stale_tlb_writable = true,
    };
    *out_check_one_page_bugon = false;

    if (apply_xsa511_fix) {
        pg.pv_stale_tlb_writable = false;
    }
    if (pg.need_scrub) {
        pg.content = 0ULL;
        pg.need_scrub = false;
    }

    if (pg.pv_stale_tlb_writable) {
        pg.content = 0x4141414141414141ULL;
    }

    if (apply_xsa511_fix) {
        pg.pv_stale_tlb_writable = false;
    }
    if (!pg.need_scrub && scrub_debug_active) {
        if (pg.content != 0ULL) {
            *out_check_one_page_bugon = true;
            return false;
        }
    }
    pg.pv_stale_tlb_writable = false;
    *out_new_dom_content = pg.content;
    return true;
}

static void test_w20_1_04_xsa511_scrub_order(void)
{
    bool bugon = false;
    uint64_t seen = 0;

    assert(run_page_scrub_sequence(false, false, &bugon, &seen) == true);
    assert(bugon == false);
    assert(seen == 0x4141414141414141ULL);

    assert(run_page_scrub_sequence(false, true, &bugon, &seen) == false);
    assert(bugon == true);

    assert(run_page_scrub_sequence(true, true, &bugon, &seen) == true);
    assert(bugon == false);
    assert(seen == 0ULL);

    printf("PASS W20-1-04: XSA-511 scrub-before-TLB-flush permits post-scrub writes (and triggers check_one_page BUG_ON under CONFIG_SCRUB_DEBUG=y + bootscrub=on); XSA-511 ordering upholds invariant.\n");
}

int main(void)
{
    test_w20_1_01_subpage_mmio();
    test_w20_1_03_pci_domid_lock_wipe();
    test_w20_1_04_xsa511_scrub_order();
    printf("ALL W20-1 C DEFENSIVE INVARIANT CHECKS PASSED\n");
    return 0;
}
