#include <xtf.h>

const char test_title[] = "C10 two-guest stale msixtbl_entry probe";

#define E1000_BAR0_ADDR 0xf1080000U
#define E1000_BAR3_ADDR 0xf10c0000U

static uint32_t pci_cfg_read32(uint8_t dev, uint8_t reg)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    return inl(0xcfc);
}

static uint16_t pci_cfg_read16(uint8_t dev, uint8_t reg)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    return inw(0xcfc + (reg & 2U));
}

static void pci_cfg_write32(uint8_t dev, uint8_t reg, uint32_t val)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    outl(val, 0xcfc);
}

static void pci_cfg_write16(uint8_t dev, uint8_t reg, uint16_t val)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    outw(val, 0xcfc + (reg & 2U));
}

void test_main(void)
{
    int pt_dev = -1;

    if ( xenstore_init() )
        return xtf_error("xenstore_init failed\n");

    for ( uint8_t d = 0; d < 32; d++ )
    {
        if ( pci_cfg_read32(d, 0x00) == 0x10d38086U )
        {
            pt_dev = d;
            break;
        }
    }
    if ( pt_dev < 0 )
        return xtf_error("No e1000e found\n");

    uint8_t pos = (uint8_t)(pci_cfg_read32(pt_dev, 0x34) & 0xffU);
    uint8_t msix_cap = 0;
    while ( pos >= 0x40 && pos < 0xfc )
    {
        uint16_t hdr = pci_cfg_read16(pt_dev, pos);
        if ( (hdr & 0xffU) == 0x11U )
        {
            msix_cap = pos;
            break;
        }
        pos = (uint8_t)(hdr >> 8);
    }
    if ( !msix_cap )
        return xtf_error("No MSI-X cap\n");

    pci_cfg_write16(pt_dev, 0x04, 0x0000);
    pci_cfg_write32(pt_dev, 0x10, E1000_BAR0_ADDR);
    pci_cfg_write32(pt_dev, 0x1c, E1000_BAR3_ADDR);
    pci_cfg_write16(pt_dev, 0x04, 0x0006);

    uint32_t tbl_off = pci_cfg_read32(pt_dev, msix_cap + 4) & ~7U;
    volatile uint32_t *msix_tbl = (volatile uint32_t *)((uintptr_t)(E1000_BAR3_ADDR + tbl_off));

    /*
     * Optional data/setup_vec lets Guest A bind only entry 4 (leaving entries 0..3
     * unbound in A) or "all" (0..4) so we can verify both detached-with-live-A-pirq
     * and detached-with-unmapped-pirq cases against Guest B's entries 0..2.
     */
    const char *sv = xenstore_read("data/setup_vec");
    bool only_vec4 = (sv && sv[0] == '4');
    if ( only_vec4 )
    {
        msix_tbl[4 * 4 + 0] = 0xfee00000U;
        msix_tbl[4 * 4 + 1] = 0U;
        msix_tbl[4 * 4 + 2] = 0x54U;
        msix_tbl[4 * 4 + 3] = 0U;
        for ( unsigned int k = 0; k < 4; k++ )
            msix_tbl[k * 4 + 3] = 1U;
    }
    else
    {
        for ( unsigned int k = 0; k < 5; k++ )
        {
            msix_tbl[k * 4 + 0] = 0xfee00000U;
            msix_tbl[k * 4 + 1] = 0U;
            msix_tbl[k * 4 + 2] = 0x50U + k;
            msix_tbl[k * 4 + 3] = 0U;
        }
    }

    uint16_t ctrl = pci_cfg_read16(pt_dev, msix_cap + 2);
    pci_cfg_write16(pt_dev, msix_cap + 2, (ctrl & ~0x4000U) | 0x8000U);

    printk("MSIX_STALE_READY dev=00:%02x.0 gtable=0x%x only_vec4=%u vctrl=[0x%x,0x%x,0x%x,0x%x,0x%x]\n",
           pt_dev, E1000_BAR3_ADDR + tbl_off, only_vec4 ? 1U : 0U,
           msix_tbl[3], msix_tbl[7], msix_tbl[11], msix_tbl[15], msix_tbl[19]);

    unsigned int last_seq = 0;
    for ( ;; )
    {
        const char *seq_s = xenstore_read("data/seq");
        unsigned int seq = 0;
        if ( seq_s )
        {
            while ( *seq_s >= '0' && *seq_s <= '9' )
                seq = seq * 10U + (unsigned int)(*seq_s++ - '0');
        }
        if ( seq > last_seq )
        {
            last_seq = seq;
            const char *cmd = xenstore_read("data/cmd");
            if ( !cmd || cmd[0] == 'q' )
                break;
            if ( cmd[0] == 'r' )
            {
                printk("MSIX_STALE_OP seq=%u op=read vctrl=[0x%x,0x%x,0x%x,0x%x,0x%x]\n",
                       seq, msix_tbl[3], msix_tbl[7], msix_tbl[11], msix_tbl[15], msix_tbl[19]);
            }
            else if ( cmd[0] == 'm' )
            {
                uint32_t b0 = msix_tbl[3], b1 = msix_tbl[7], b2 = msix_tbl[11];
                msix_tbl[3] = 1U;
                msix_tbl[7] = 1U;
                msix_tbl[11] = 1U;
                uint32_t a0 = msix_tbl[3], a1 = msix_tbl[7], a2 = msix_tbl[11];
                printk("MSIX_STALE_OP seq=%u op=mask012 before=[0x%x,0x%x,0x%x] after=[0x%x,0x%x,0x%x]\n",
                       seq, b0, b1, b2, a0, a1, a2);
            }
            else if ( cmd[0] == 'u' )
            {
                uint32_t b0 = msix_tbl[3], b1 = msix_tbl[7], b2 = msix_tbl[11];
                msix_tbl[3] = 0U;
                msix_tbl[7] = 0U;
                msix_tbl[11] = 0U;
                uint32_t a0 = msix_tbl[3], a1 = msix_tbl[7], a2 = msix_tbl[11];
                printk("MSIX_STALE_OP seq=%u op=unmask012 before=[0x%x,0x%x,0x%x] after=[0x%x,0x%x,0x%x]\n",
                       seq, b0, b1, b2, a0, a1, a2);
            }
            else if ( cmd[0] == 'x' )
            {
                /* Read & mask entry 0 only */
                uint32_t b0 = msix_tbl[3];
                msix_tbl[3] = 1U;
                uint32_t a0 = msix_tbl[3];
                printk("MSIX_STALE_OP seq=%u op=mask0 before=0x%x after=0x%x\n", seq, b0, a0);
            }
        }
        for ( volatile unsigned int spin = 0; spin < 20000000U; spin++ )
            asm volatile ("" ::: "memory");
        hypercall_sched_op(SCHEDOP_yield, NULL);
    }

    printk("MSIX_STALE_DONE seq=%u\n", last_seq);
    xtf_success("C10 probe finished\n");
}
