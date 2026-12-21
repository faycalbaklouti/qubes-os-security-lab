#!/usr/bin/env python3
"""Apply read-only diagnostic instrumentation to /usr/src/xen-4.22.0 for XL-016 (V-016-01 & V-016-02).
Changes ZERO hypervisor logic or locking: only adds counters/printk/keyhandler 'X'."""
import pathlib

# 1. xen/drivers/passthrough/vtd/qinval.c
p_qi = pathlib.Path("/usr/src/xen-4.22.0/xen/drivers/passthrough/vtd/qinval.c")
s = p_qi.read_text()

assert "#include <xen/pci_regs.h>" in s
if "XL016_DIAG" not in s:
    s = s.replace(
        "#include <xen/pci_regs.h>\n",
        """#include <xen/pci_regs.h>
#include <xen/keyhandler.h>
#include <xen/irq.h>
#include <xen/init.h>
/* XL016_DIAG */
static DEFINE_PER_CPU(unsigned int, xl016_qi_depth);
static DEFINE_PER_CPU(uint64_t, xl016_qi_outer_saddr);
static DEFINE_PER_CPU(unsigned int, xl016_qi_outer_irq_en);
static DEFINE_PER_CPU(unsigned int, xl016_qi_outer_idx);
static atomic_t xl016_qi_total = ATOMIC_INIT(0);
static atomic_t xl016_qi_in_irq = ATOMIC_INIT(0);
static atomic_t xl016_qi_nested = ATOMIC_INIT(0);
static atomic_t xl016_qi_sync_done = ATOMIC_INIT(0);
static atomic_t xl016_qi_async_pend = ATOMIC_INIT(0);
static atomic_t xl016_qi_premature = ATOMIC_INIT(0);
static atomic_t xl016_qi_spin_iters = ATOMIC_INIT(0);

static void cf_check xl016_dump_qi_diag(unsigned char key)
{
    printk(XENLOG_WARNING
           "XL016-V01601-STATS: total=%d in_irq=%d nested=%d sync_done=%d async_pend=%d premature=%d spin_iters=%d\\n",
           atomic_read(&xl016_qi_total),
           atomic_read(&xl016_qi_in_irq),
           atomic_read(&xl016_qi_nested),
           atomic_read(&xl016_qi_sync_done),
           atomic_read(&xl016_qi_async_pend),
           atomic_read(&xl016_qi_premature),
           atomic_read(&xl016_qi_spin_iters));
}

static int __init xl016_qi_diag_init(void)
{
    register_keyhandler('X', xl016_dump_qi_diag, "dump XL-016 QI diag", 0);
    return 0;
}
__initcall(xl016_qi_diag_init);
""",
        1,
    )

    old_fn = """static int __must_check queue_invalidate_wait(struct vtd_iommu *iommu,
                                              u8 iflag, u8 sw, u8 fn,
                                              bool flush_dev_iotlb)
{
    static DEFINE_PER_CPU(uint32_t, poll_slot);
    unsigned int index;
    unsigned long flags;
    struct qinval_entry *qinval_entry;
    uint32_t *this_poll_slot = &this_cpu(poll_slot);

    spin_lock_irqsave(&iommu->register_lock, flags);
    ACCESS_ONCE(*this_poll_slot) = QINVAL_STAT_INIT;
    index = qinval_next_index(iommu);
    qinval_entry = qi_map_entry(iommu, index);

    qinval_entry->q.inv_wait_dsc.lo.type = TYPE_INVAL_WAIT;
    qinval_entry->q.inv_wait_dsc.lo.iflag = iflag;
    qinval_entry->q.inv_wait_dsc.lo.sw = sw;
    qinval_entry->q.inv_wait_dsc.lo.fn = fn;
    qinval_entry->q.inv_wait_dsc.lo.res_1 = 0;
    qinval_entry->q.inv_wait_dsc.lo.sdata = QINVAL_STAT_DONE;
    qinval_entry->q.inv_wait_dsc.hi.saddr = virt_to_maddr(this_poll_slot);

    qinval_update_qtail(iommu, index);
    spin_unlock_irqrestore(&iommu->register_lock, flags);

    unmap_vtd_domain_page(qinval_entry);

    /* Now we don't support interrupt method */
    if ( sw )
    {
        static unsigned int __read_mostly threshold = 1;
        s_time_t start = NOW();
        s_time_t timeout = start + (flush_dev_iotlb
                                    ? iommu_dev_iotlb_timeout
                                    : 100) * MILLISECS(threshold);

        while ( ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE )
        {
            if ( timeout && NOW() > timeout )
            {
                threshold |= threshold << 1;
                printk(XENLOG_WARNING VTDPREFIX
                       " IOMMU#%u: QI%s wait descriptor taking too long\\n",
                       iommu->index, flush_dev_iotlb ? " dev" : "");
                print_qi_regs(iommu);
                timeout = 0;
            }
            cpu_relax();
        }

        if ( !timeout )
            printk(XENLOG_WARNING VTDPREFIX
                   " IOMMU#%u: QI%s wait descriptor took %lums\\n",
                   iommu->index, flush_dev_iotlb ? " dev" : "",
                   (NOW() - start) / 10000000);

        return 0;
    }

    return -EOPNOTSUPP;
}"""

    new_fn = """static int __must_check queue_invalidate_wait(struct vtd_iommu *iommu,
                                              u8 iflag, u8 sw, u8 fn,
                                              bool flush_dev_iotlb)
{
    static DEFINE_PER_CPU(uint32_t, poll_slot);
    unsigned int index;
    unsigned long flags;
    struct qinval_entry *qinval_entry;
    uint32_t *this_poll_slot = &this_cpu(poll_slot);
    bool xl_irqs_on = local_irq_is_enabled();
    uint32_t xl_pre_val = ACCESS_ONCE(*this_poll_slot);
    unsigned int xl_depth;
    uint64_t xl_saddr = virt_to_maddr(this_poll_slot);

    atomic_inc(&xl016_qi_total);
    if ( in_irq() )
        atomic_inc(&xl016_qi_in_irq);
    xl_depth = ++this_cpu(xl016_qi_depth);
    if ( xl_depth == 1 )
    {
        this_cpu(xl016_qi_outer_saddr) = xl_saddr;
        this_cpu(xl016_qi_outer_irq_en) = xl_irqs_on;
    }
    else
    {
        int hit = atomic_inc_return(&xl016_qi_nested);
        if ( hit <= 5 )
        {
            printk(XENLOG_WARNING
                   "XL016-V01601-NESTED: hit=%d cpu=%u depth=%u in_irq=%d irqs_on=%d outer_irq_en=%u saddr=%#"PRIx64" outer_saddr=%#"PRIx64" pre_slot=%u outer_idx=%u iqh=%#x iqt=%#x\\n",
                   hit, smp_processor_id(), xl_depth, !!in_irq(), xl_irqs_on,
                   this_cpu(xl016_qi_outer_irq_en), xl_saddr,
                   this_cpu(xl016_qi_outer_saddr), xl_pre_val,
                   this_cpu(xl016_qi_outer_idx),
                   dmar_readl(iommu->reg, DMAR_IQH_REG),
                   dmar_readl(iommu->reg, DMAR_IQT_REG));
            if ( hit <= 2 )
                WARN();
        }
    }

    spin_lock_irqsave(&iommu->register_lock, flags);
    ACCESS_ONCE(*this_poll_slot) = QINVAL_STAT_INIT;
    index = qinval_next_index(iommu);
    if ( xl_depth == 1 )
        this_cpu(xl016_qi_outer_idx) = index;
    qinval_entry = qi_map_entry(iommu, index);

    qinval_entry->q.inv_wait_dsc.lo.type = TYPE_INVAL_WAIT;
    qinval_entry->q.inv_wait_dsc.lo.iflag = iflag;
    qinval_entry->q.inv_wait_dsc.lo.sw = sw;
    qinval_entry->q.inv_wait_dsc.lo.fn = fn;
    qinval_entry->q.inv_wait_dsc.lo.res_1 = 0;
    qinval_entry->q.inv_wait_dsc.lo.sdata = QINVAL_STAT_DONE;
    qinval_entry->q.inv_wait_dsc.hi.saddr = xl_saddr;

    qinval_update_qtail(iommu, index);
    if ( ACCESS_ONCE(*this_poll_slot) == QINVAL_STAT_DONE )
        atomic_inc(&xl016_qi_sync_done);
    else
        atomic_inc(&xl016_qi_async_pend);
    spin_unlock_irqrestore(&iommu->register_lock, flags);

    unmap_vtd_domain_page(qinval_entry);

    /* Now we don't support interrupt method */
    if ( sw )
    {
        static unsigned int __read_mostly threshold = 1;
        s_time_t start = NOW();
        s_time_t timeout = start + (flush_dev_iotlb
                                    ? iommu_dev_iotlb_timeout
                                    : 100) * MILLISECS(threshold);

        while ( ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE )
        {
            atomic_inc(&xl016_qi_spin_iters);
            if ( timeout && NOW() > timeout )
            {
                threshold |= threshold << 1;
                printk(XENLOG_WARNING VTDPREFIX
                       " IOMMU#%u: QI%s wait descriptor taking too long\\n",
                       iommu->index, flush_dev_iotlb ? " dev" : "");
                print_qi_regs(iommu);
                timeout = 0;
            }
            cpu_relax();
        }

        {
            unsigned int h = dmar_readl(iommu->reg, DMAR_IQH_REG) / sizeof(struct qinval_entry);
            unsigned int t = dmar_readl(iommu->reg, DMAR_IQT_REG) / sizeof(struct qinval_entry);
            unsigned int dist_ht = (t - h) & (qi_entry_nr - 1);
            unsigned int dist_hi = (index - h) & (qi_entry_nr - 1);
            if ( dist_hi < dist_ht )
                atomic_inc(&xl016_qi_premature);
        }

        if ( !timeout )
            printk(XENLOG_WARNING VTDPREFIX
                   " IOMMU#%u: QI%s wait descriptor took %lums\\n",
                   iommu->index, flush_dev_iotlb ? " dev" : "",
                   (NOW() - start) / 10000000);

        --this_cpu(xl016_qi_depth);
        return 0;
    }

    --this_cpu(xl016_qi_depth);
    return -EOPNOTSUPP;
}"""

    assert old_fn in s, "old_fn not found in qinval.c"
    s = s.replace(old_fn, new_fn, 1)
    p_qi.write_text(s)
    print("Patched qinval.c (read-only diagnostic)")

# 2. xen/arch/x86/msi.c (read-only attribution print for V-016-02)
p_msi = pathlib.Path("/usr/src/xen-4.22.0/xen/arch/x86/msi.c")
sm = p_msi.read_text()
if "XL016-V01602" not in sm:
    old1 = """        pdev->msix->host_maskall = maskall;
        if ( maskall || pdev->msix->guest_maskall )"""
    new1 = """        if ( maskall && memory_decoded(pdev) )
            printk(XENLOG_WARNING "XL016-V01602: msi_set_mask_bit wrote leaked host_maskall=1 on %pp irq=%d ctrl=%#x\\n",
                   &pdev->sbdf, desc->irq, control);
        pdev->msix->host_maskall = maskall;
        if ( maskall || pdev->msix->guest_maskall )"""
    assert old1 in sm, "old1 not found in msi.c"
    sm = sm.replace(old1, new1, 1)

    old2 = """    dev->msix->host_maskall = maskall;
    if ( maskall || dev->msix->guest_maskall )"""
    new2 = """    if ( maskall && memory_decoded(dev) )
        printk(XENLOG_WARNING "XL016-V01602: __pci_disable_msix wrote leaked host_maskall=1 on %pp irq=%d ctrl=%#x\\n",
               &dev->sbdf, entry->irq, control);
    dev->msix->host_maskall = maskall;
    if ( maskall || dev->msix->guest_maskall )"""
    assert old2 in sm, "old2 not found in msi.c"
    sm = sm.replace(old2, new2, 1)

    p_msi.write_text(sm)
    print("Patched msi.c (read-only attribution)")

