#!/usr/bin/env python3
import sys

import numpy as np

sys.path.insert(0, "/srv/lanes/xenwave")
import xenidx  # noqa: E402

K = 10
RUNS = [
    ("X44-0002-01", "similar", "r44:xen/arch/x86/domain.c:arch_domain_soft_reset"),
    ("X44-0002-01", "query", "takes domain_lock while holding the p2m gfn lock of the same domain"),
    ("X44-0002-01", "query", "early return skips the teardown of a guest-registered per-vCPU mapping"),
    ("X44-0002-02", "similar", "r44:xen/arch/x86/domain.c:arch_domain_soft_reset"),
    ("X44-0002-02", "query", "result of page_get_owner_and_reference checked only by ASSERT and then put_page"),
    ("X44-0002-02", "query", "drop a page reference that may never have been taken on an error path"),
    ("X44-0003-01", "similar", "r44:xen/arch/x86/domain.c:arch_set_info_guest"),
    ("X44-0003-01", "query", "reuse a page table parked in old_guest_table without checking whether it is partially devalidated"),
    ("X44-0003-01", "query", "preemptible page type drop leaves PGT_partial and the caller treats the page as a validated full type reference"),
    ("X44-0003-02", "similar", "r44:xen/arch/x86/mm.c:vcpu_destroy_pagetables"),
    ("X44-0003-02", "query", "error path returns without releasing a page table reference already stored in the vcpu structure"),
    ("X44-0003-02", "query", "overwrite a stored page table pointer without dropping the reference it held"),
    ("X44-0003-03", "similar", "r44:xen/arch/x86/domain.c:do_vcpu_op"),
    ("X44-0003-03", "query", "register a guest memory area for another vCPU of the same domain without pausing that vCPU"),
    ("X44-0003-03", "query", "write to a remote vCPU's guest-visible mapped area while another call may unmap it"),
    ("X44-0004-01", "similar", "r44:xen/arch/x86/domain.c:vcpu_mark_events_pending"),
    ("X44-0004-01", "query", "write through a vcpu_info pointer that may point at the shared dummy_vcpu_info"),
    ("X44-0004-01", "query", "global fallback structure shared by all domains modified on behalf of one vCPU"),
    ("X44-0005-01", "similar", "r44:xen/arch/x86/hvm/io.c:g2m_portio_read"),
    ("X44-0005-01", "query", "revoke I/O port or MMIO permission of a domain while a guest-to-machine mapping to that range remains"),
    ("X44-0005-01", "query", "access handler performs host port or MMIO access without checking the domain's current permission rangeset"),
    ("X44-0005-02", "similar", "r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_create_bind"),
    ("X44-0005-02", "query", "allocate per-domain state for a domain that may already be dying without checking is_dying"),
    ("X44-0005-02", "query", "device model hypercall binds or maps a resource after the domain released its resources"),
    ("X44-0005-03", "similar", "r44:xen/drivers/passthrough/x86/hvm.c:pt_pirq_softirq_active"),
    ("X44-0005-03", "query", "busy-wait loop with cpu_relax waiting for a softirq to complete while holding a lock"),
    ("X44-0005-03", "query", "retry loop waiting for per-CPU state that only the same CPU's softirq or interrupt can clear"),
    ("X44-0005-04", "similar", "r44:xen/arch/x86/mpparse.c:mp_find_ioapic"),
    ("X44-0005-04", "query", "host-level printk without rate limiting reachable from an unprivileged guest hypercall argument"),
    ("X44-0005-04", "query", "lookup of host hardware state with a guest-supplied index before the permission check"),
    ("X44-0005-05", "similar", "r44:xen/common/domctl.c:do_domctl"),
    ("X44-0005-05", "query", "check of the target domain type returns a distinct error before the XSM permission check"),
    ("X44-0005-05", "query", "error codes tell an unprivileged caller whether a domain id exists or what type it is"),
    ("X44-0007-01", "similar", "r44:xen/arch/x86/hvm/hypercall.c:hvm_memory_op"),
    ("X44-0007-01", "query", "hypercall returns host machine frame numbers to a translated HVM or PVH guest"),
    ("X44-0007-01", "query", "denylist of hypercall subcommands for HVM guests misses a PV-only subcommand"),
    ("X44-0008-01", "similar", "r44:xen/arch/x86/hypercall.c:hypercall_create_continuation"),
    ("X44-0008-01", "query", "continuation created inside a multicall keeps the original hypercall number instead of the requested one"),
    ("X44-0008-01", "query", "resumable operation state left set when a preempted call is re-issued as a new call"),
    ("X44-0010-01", "similar", "r44:xen/arch/x86/lib/copy-guest.c:copy_from_guest_ll"),
    ("X44-0010-01", "query", "inline assembly fixup code modifies a register that is not declared as output or clobber"),
    ("X44-0010-01", "query", "32-bit xchg or mov on eax inside inline asm clears the upper half of rax"),
]


def main(out_path):
    idx = xenidx.Index(xenidx.INDEX)
    enc = idx.encoder()
    with open(out_path, "w") as out:
        out.write("lead\tkind\tinput\trank\tscore\tpath\tfunction\tstart\tend\n")
        for lead, kind, arg in RUNS:
            if kind == "similar":
                hits = idx.find(arg)
                vec = np.asarray(idx.vectors[[int(r["vector"]) for r in hits]], dtype=np.float32).mean(0)
                vec /= np.linalg.norm(vec) or 1.0
                ranked = idx.rank(vec, hits[0]["tree"], K)
            else:
                ranked = idx.rank(enc.encode([arg], query=True)[0], "r44", K)
            for n, (s, r) in enumerate(ranked, 1):
                out.write(f"{lead}\t{kind}\t{arg}\t{n}\t{s:.4f}\t{r['path']}\t{r['function']}\t{r['start']}\t{r['end']}\n")
    print(f"wrote {len(RUNS)} runs to {out_path}")


if __name__ == "__main__":
    main(sys.argv[1])
