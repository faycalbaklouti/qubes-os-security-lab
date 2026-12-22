#!/usr/bin/env python3
import pathlib, sys

src_root = pathlib.Path(sys.argv[1])
p = src_root / "xen/drivers/passthrough/amd/iommu_cmd.c"
s = p.read_text()

if "XL015N_DIAG" in s:
    print("Already instrumented")
    sys.exit(0)

hdr_anchor = '#include "../ats.h"\n'
assert hdr_anchor in s, "hdr_anchor not found"

hdr_add = hdr_anchor + """#include <xen/keyhandler.h>
#include <xen/irq.h>
#include <xen/init.h>

static DEFINE_PER_CPU(unsigned int, xl015n_fc_depth);
static DEFINE_PER_CPU(uint64_t, xl015n_fc_outer_saddr);
static DEFINE_PER_CPU(unsigned int, xl015n_fc_outer_irq_en);
static DEFINE_PER_CPU(uint32_t, xl015n_fc_outer_tail);
static atomic_t xl015n_fc_total = ATOMIC_INIT(0);
static atomic_t xl015n_fc_in_irq = ATOMIC_INIT(0);
static atomic_t xl015n_fc_nested = ATOMIC_INIT(0);
static atomic_t xl015n_fc_pre_send_done = ATOMIC_INIT(0);
static atomic_t xl015n_fc_sync_done = ATOMIC_INIT(0);
static atomic_t xl015n_fc_async_pend = ATOMIC_INIT(0);
static atomic_t xl015n_fc_premature = ATOMIC_INIT(0);
static atomic_t xl015n_fc_spin_iters = ATOMIC_INIT(0);
static const char xl015n_diag_tag[] = "XL015N_DIAG";

static void cf_check xl015n_dump_fc_diag(unsigned char key)
{
    (void)xl015n_diag_tag;
    printk(XENLOG_WARNING
           "XL015N-0153-STATS: total=%d in_irq=%d nested=%d pre_send_done=%d sync_done=%d async_pend=%d premature=%d spin_iters=%d ivrs_bdf_entries=%u\\n",
           atomic_read(&xl015n_fc_total),
           atomic_read(&xl015n_fc_in_irq),
           atomic_read(&xl015n_fc_nested),
           atomic_read(&xl015n_fc_pre_send_done),
           atomic_read(&xl015n_fc_sync_done),
           atomic_read(&xl015n_fc_async_pend),
           atomic_read(&xl015n_fc_premature),
           atomic_read(&xl015n_fc_spin_iters),
           ivrs_bdf_entries);
}

static int __init xl015n_fc_diag_init(void)
{
    register_keyhandler('X', xl015n_dump_fc_diag, "dump XL-015N AMD-Vi flush diag", 0);
    return 0;
}
__initcall(xl015n_fc_diag_init);
"""

s = s.replace(hdr_anchor, hdr_add, 1)

start_sig = "static void flush_command_buffer(struct amd_iommu *iommu,\n                                 unsigned int timeout_base)\n{"
end_sig = "\n/* Build low level iommu command messages */"
i0 = s.index(start_sig)
i1 = s.index(end_sig, i0)
old_fn = s[i0:i1]
print_arg = "&iommu->sbdf" if "&iommu->sbdf" in old_fn else "&PCI_SBDF(iommu->seg, iommu->bdf)"

new_fn = """static void flush_command_buffer(struct amd_iommu *iommu,
                                 unsigned int timeout_base)
{
    static DEFINE_PER_CPU(uint64_t, poll_slot);
    uint64_t *this_poll_slot = &this_cpu(poll_slot);
    paddr_t addr = virt_to_maddr(this_poll_slot);
    uint32_t cmd[4] = {
        addr | MASK_INSR(IOMMU_CONTROL_ENABLED,
                         IOMMU_COMP_WAIT_S_FLAG_MASK),
        (addr >> 32) | MASK_INSR(IOMMU_CMD_COMPLETION_WAIT,
                                 IOMMU_CMD_OPCODE_MASK),
        CMD_COMPLETION_DONE,
        0
    };
    s_time_t start, timeout;
    static unsigned int __read_mostly threshold = 1;
    bool xl_irqs_on = local_irq_is_enabled();
    uint64_t xl_pre_val = ACCESS_ONCE(*this_poll_slot);
    unsigned int xl_depth;
    uint32_t xl_my_tail;

    atomic_inc(&xl015n_fc_total);
    if ( in_irq() )
        atomic_inc(&xl015n_fc_in_irq);
    xl_depth = ++this_cpu(xl015n_fc_depth);
    if ( xl_depth == 1 )
    {
        this_cpu(xl015n_fc_outer_saddr) = addr;
        this_cpu(xl015n_fc_outer_irq_en) = xl_irqs_on;
        this_cpu(xl015n_fc_outer_tail) = iommu->cmd_buffer.tail;
    }
    else
    {
        int hit = atomic_inc_return(&xl015n_fc_nested);
        if ( hit <= 6 )
        {
            printk(XENLOG_WARNING
                   "XL015N-0153-NESTED: hit=%d cpu=%u depth=%u in_irq=%d irqs_on=%d outer_irq_en=%u saddr=%#"PRIx64" outer_saddr=%#"PRIx64" pre_slot=%"PRIu64" outer_tail=%#x head=%#x tail=%#x\\n",
                   hit, smp_processor_id(), xl_depth, !!in_irq(), xl_irqs_on,
                   this_cpu(xl015n_fc_outer_irq_en), (uint64_t)addr,
                   this_cpu(xl015n_fc_outer_saddr), xl_pre_val,
                   this_cpu(xl015n_fc_outer_tail),
                   readl(iommu->mmio_base + IOMMU_CMD_BUFFER_HEAD_OFFSET) & IOMMU_RING_BUFFER_PTR_MASK,
                   readl(iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET) & IOMMU_RING_BUFFER_PTR_MASK);
            if ( hit <= 2 )
                WARN();
        }
    }

    ACCESS_ONCE(*this_poll_slot) = CMD_COMPLETION_INIT;
    if ( ACCESS_ONCE(*this_poll_slot) == CMD_COMPLETION_DONE )
        atomic_inc(&xl015n_fc_pre_send_done);

    send_iommu_command(iommu, cmd);
    xl_my_tail = readl(iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET) & IOMMU_RING_BUFFER_PTR_MASK;
    if ( ACCESS_ONCE(*this_poll_slot) == CMD_COMPLETION_DONE )
        atomic_inc(&xl015n_fc_sync_done);
    else
        atomic_inc(&xl015n_fc_async_pend);

    start = NOW();
    timeout = start + (timeout_base ?: 100) * MILLISECS(threshold);
    while ( ACCESS_ONCE(*this_poll_slot) != CMD_COMPLETION_DONE )
    {
        atomic_inc(&xl015n_fc_spin_iters);
        if ( timeout && NOW() > timeout )
        {
            threshold |= threshold << 1;
            printk(XENLOG_WARNING
                   "AMD IOMMU %pp: %scompletion wait taking too long\\n",
                   PRINT_ARG,
                   timeout_base ? "iotlb " : "");
            timeout = 0;
        }
        cpu_relax();
    }

    {
        uint32_t sz = iommu->cmd_buffer.size;
        uint32_t mask = sz - 1;
        uint32_t my_slot = (xl_my_tail - sizeof(cmd_entry_t)) & mask;
        uint32_t head = readl(iommu->mmio_base + IOMMU_CMD_BUFFER_HEAD_OFFSET) & IOMMU_RING_BUFFER_PTR_MASK;
        uint32_t tail = readl(iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET) & IOMMU_RING_BUFFER_PTR_MASK;
        uint32_t dist_ht = (tail - head) & mask;
        uint32_t dist_hs = (my_slot - head) & mask;
        if ( dist_hs < dist_ht )
            atomic_inc(&xl015n_fc_premature);
    }

    if ( !timeout )
        printk(XENLOG_WARNING
               "AMD IOMMU %pp: %scompletion wait took %lums\\n",
               PRINT_ARG,
               timeout_base ? "iotlb " : "",
               (NOW() - start) / 10000000);

    --this_cpu(xl015n_fc_depth);
}
""".replace("PRINT_ARG", print_arg)

s = s[:i0] + new_fn + s[i1:]
p.write_text(s)
print("Instrumented", p)
