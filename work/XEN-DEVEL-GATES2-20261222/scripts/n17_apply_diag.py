#!/usr/bin/env python3
"""Read-only diagnostic counters and printks for N17 in xen/arch/x86/hvm/mtrr.c (zero logic changes)."""
import pathlib, sys

path = pathlib.Path("/usr/src/xen-4.22.0/xen/arch/x86/hvm/mtrr.c")
src = path.read_text()

if "N17_DIAG" in src:
    print("N17_DIAG already present")
    sys.exit(0)

# 1. Add read-only counters right before hvm_set_mem_pinned_cacheattr
target1 = "int hvm_set_mem_pinned_cacheattr(struct domain *d, uint64_t gfn_start,"
insert1 = """static unsigned long n17_diag_finish_total;
static unsigned long n17_diag_finish_fail;
static unsigned long n17_diag_mtc_total;
static unsigned long n17_diag_wbinvd_total;
static int n17_diag_in_pin_rc;
static bool n17_diag_in_pin;

""" + target1
assert src.count(target1) == 1, "target1 not unique"
src = src.replace(target1, insert1, 1)

# 2. Instrument finish: in hvm_set_mem_pinned_cacheattr (read-only printk + counters)
target2 = """ finish:
    if ( flush )
        memory_type_changed(d);
    else if ( d->vcpu && d->vcpu[0] )
        p2m_memory_type_changed(d);

    return rc;"""

replace2 = """ finish:
    n17_diag_finish_total++;
    if ( rc < 0 )
        n17_diag_finish_fail++;
    printk(XENLOG_INFO "N17_DIAG: finish dom=d%d range=[0x%"PRIx64",0x%"PRIx64"] type=%u rc=%d flush=%d selfsnoop=%d finish_total=%lu finish_fail=%lu\\n",
           d->domain_id, gfn_start, gfn_end, type, rc, flush,
           boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP),
           n17_diag_finish_total, n17_diag_finish_fail);
    n17_diag_in_pin = true;
    n17_diag_in_pin_rc = rc;
    if ( flush )
        memory_type_changed(d);
    else if ( d->vcpu && d->vcpu[0] )
    {
        bool p2m_ret = p2m_memory_type_changed(d);
        printk(XENLOG_INFO "N17_DIAG: p2m_memory_type_changed(d%d) direct (flush=0) rc=%d ret=%d\\n",
               d->domain_id, rc, p2m_ret);
    }
    n17_diag_in_pin = false;

    return rc;"""
assert src.count(target2) == 1, "target2 not unique"
src = src.replace(target2, replace2, 1)

# 3. Instrument memory_type_changed() (read-only printk + counters, exact same condition & behavior)
target3 = """void memory_type_changed(struct domain *d)
{
    if ( cache_flush_permitted(d) &&
         d->vcpu && d->vcpu[0] && p2m_memory_type_changed(d) &&
         /*
          * Do the p2m type-change, but skip the cache flush if the domain is
          * not yet running.  The check for creation_finished must strictly be
          * done after the call to p2m_memory_type_changed().
          */
         d->creation_finished &&
         /*
          * The cache flush should be done if either: CPU doesn't have
          * self-snoop in which case there could be aliases left in the cache,
          * or (some) IOMMUs cannot force all DMA device accesses to be
          * snooped.
          */
         (!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP) ||
          (is_iommu_enabled(d) && !iommu_snoop)) )
    {
        flush_all(FLUSH_CACHE_EVICT);
    }
}"""

replace3 = """void memory_type_changed(struct domain *d)
{
    if ( n17_diag_in_pin )
    {
        n17_diag_mtc_total++;
        printk(XENLOG_INFO "N17_DIAG: memory_type_changed(d%d) entered rc=%d mtc_total=%lu cfp=%d cf=%d selfsnoop=%d\\n",
               d->domain_id, n17_diag_in_pin_rc, n17_diag_mtc_total,
               cache_flush_permitted(d), d->creation_finished,
               boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP));
    }
    if ( cache_flush_permitted(d) &&
         d->vcpu && d->vcpu[0] && p2m_memory_type_changed(d) &&
         /*
          * Do the p2m type-change, but skip the cache flush if the domain is
          * not yet running.  The check for creation_finished must strictly be
          * done after the call to p2m_memory_type_changed().
          */
         d->creation_finished &&
         /*
          * The cache flush should be done if either: CPU doesn't have
          * self-snoop in which case there could be aliases left in the cache,
          * or (some) IOMMUs cannot force all DMA device accesses to be
          * snooped.
          */
         (!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP) ||
          (is_iommu_enabled(d) && !iommu_snoop)) )
    {
        if ( n17_diag_in_pin )
        {
            n17_diag_wbinvd_total++;
            printk(XENLOG_INFO "N17_DIAG: flush_all(FLUSH_CACHE_EVICT) EXECUTING dom=d%d rc=%d wbinvd_total=%lu\\n",
                   d->domain_id, n17_diag_in_pin_rc, n17_diag_wbinvd_total);
        }
        flush_all(FLUSH_CACHE_EVICT);
    }
}"""
assert src.count(target3) == 1, "target3 not unique"
src = src.replace(target3, replace3, 1)

path.write_text(src)
print("Successfully applied read-only N17_DIAG instrumentation to", path)
