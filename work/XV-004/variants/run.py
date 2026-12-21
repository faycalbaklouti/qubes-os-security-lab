import os
import sys

import numpy as np

sys.path.insert(0, "/srv/lanes/xenwave")
import xenidx  # noqa: E402

R = "r44:xen/arch/x86/"
LEADS = [
    ("X44-0028-01", R + "cpu/vpmu_intel.c:core2_vpmu_do_rdmsr",
     "MSR read handler that returns success without writing the output value for an unrecognised register",
     "rdmsr emulation callback leaves the caller's msr value uninitialised on an early return path"),
    ("X44-0028-02", R + "cpu/vpmu_intel.c:core2_vpmu_set_msr_bitmap",
     "clear the MSR intercept bitmap so the guest reads a host register directly without checking the feature is enabled",
     "MSR read handler performs an unchecked rdmsr of a host register without verifying CPU support"),
    ("X44-0028-03", R + "cpu/vpmu_intel.c:core2_vpmu_verify",
     "validate guest-supplied performance counter state from a shared page before writing it to hardware MSRs",
     "wrmsrl of a value copied from guest shared memory without checking reserved bits"),
    ("X44-0028-04", R + "cpu/vpmu_intel.c:core2_vpmu_load",
     "event selector filter applied on the MSR write path but not on the context load path from guest shared memory",
     "restrict which performance monitoring events a guest may program"),
    ("X44-0028-06", R + "cpu/vpmu_intel.c:core2_vpmu_do_interrupt",
     "interrupt handler dereferences a per-vcpu context pointer that is allocated lazily and may be NULL",
     "performance monitoring interrupt handler reads a VMCS field without checking the VMCS is loaded"),
    ("X44-0028-07", R + "cpu/vpmu_intel.c:core2_vpmu_dump",
     "debug key dump reads per-vcpu state without the lock that protects its teardown",
     "keyhandler prints a structure that another CPU may free concurrently"),
    ("X44-0030-01", R + "hvm/asid.c:hvm_asid_init",
     "per-CPU generation counter reset on CPU bring-up while per-vcpu cached generations survive",
     "TLB tag allocation with generation numbers after suspend and resume"),
    ("X44-0030-02", R + "hvm/domain.c:arch_set_info_hvm_guest",
     "set guest control register state from a hypercall without the side effects performed by the normal CR4 write handler",
     "xsave feature mask accumulated only on XSETBV so a state component is not context switched"),
    ("X44-0030-03", R + "hvm/domain.c:arch_set_info_hvm_guest",
     "function updates vcpu state fields before validating input and returns an error leaving them modified",
     "partial state update before a validation failure in a vcpu context setter"),
    ("X44-0031-01", R + "hvm/emulate.c:hvmemul_do_io",
     "switch on emulation return code with BUG in the default case where a handler can return retry",
     "I/O intercept handler returns X86EMUL_RETRY when a mapping disappears concurrently"),
    ("X44-0031-02", R + "hvm/emulate.c:hvmemul_do_io_addr",
     "number of repetitions fitting in a page computed for a backwards direction string operation",
     "take a reference on the adjacent guest page for an access crossing a page boundary"),
    ("X44-0031-03", R + "hvm/emulate.c:hvmemul_acquire_page",
     "switch on the error code from a get page helper with ASSERT_UNREACHABLE default for an error the helper can return",
     "check_get_page_from_gfn returns -EPERM for direct MMIO and the caller asserts"),
    ("X44-0031-04", R + "x86_emulate/0f01.c:x86emul_0f01",
     "emulated instruction calls the rep_stos callback while the direction flag may be set",
     "string operation helper honours EFLAGS.DF for an instruction that always works forwards"),
    ("X44-0031-05", R + "hvm/emulate.c:hvmemul_phys_mmio_access",
     "MMIO access cache keyed by linear address reused for a different access size",
     "cached MMIO read data returned for a chunk beyond the cached size"),
    ("X44-0031-06", R + "hvm/emulate.c:linear_read",
     "address range comparison that wraps at the top of the 64-bit address space",
     "start plus length overflow in a range check of a linear address"),
    ("X44-0031-07", R + "hvm/emulate.c:hvmemul_linear_to_phys",
     "advance a linear address across a page boundary without truncating to 32 bits for 32-bit address size",
     "linear address wrap at 4 GiB in an emulated access split"),
    ("X44-0032-01", R + "hvm/emulate.c:hvmemul_rep_stos",
     "rep stos emulation writes backwards from the start address when DF is set",
     "repeat count times element size subtracted from the start address for a backwards store"),
    ("X44-0032-02", R + "hvm/emulate.c:hvmemul_read_cr",
     "guest-controlled register number used as an index into the control register array without array_access_nospec",
     "switch statement on a guest index followed by an array access without speculative hardening"),
    ("X44-0032-03", R + "hvm/emulate.c:hvmemul_cache_op",
     "emulator callback ignores the exception from linear address translation and returns okay with an event pending",
     "x86_emulate hook swallows X86EMUL_EXCEPTION"),
    ("X44-0033-01", R + "hvm/emulate.c:hvmemul_write_cache",
     "cache of guest memory reads overwrites an existing entry with newer data during the same instruction",
     "emulation read cache replay consistency with a partial hit"),
    ("X44-0034-01", R + "hvm/hpet.c:hpet_write",
     "device model lock held while taking the domain interrupt lock",
     "interrupt lock held while taking a timer device lock in an IO-APIC redirection entry write"),
    ("X44-0034-02", R + "hvm/vpt.c:pt_update_irq",
     "field read after releasing the lock that protects it while another CPU rewrites it",
     "timer source type changed while the interrupt injection path reads it unlocked"),
    ("X44-0034-03", R + "hvm/hpet.c:hpet_set_timer",
     "guest register combination reaches ASSERT_UNREACHABLE in timer creation",
     "level triggered interrupt with legacy ISA routing"),
    ("X44-0034-04", R + "hvm/hpet.c:hpet_write",
     "deassert uses the current route rather than the route used at assertion time",
     "interrupt assert count decremented for a different line than was incremented"),
    ("X44-0034-05", R + "hvm/hpet.c:hpet_timer_fired",
     "timer callback runs after the lock was dropped and the timer was re-armed",
     "ASSERT_UNREACHABLE on a bit already set by a concurrent callback"),
    ("X44-0034-06", R + "hvm/hpet.c:hpet_write",
     "guest-written bit index bounds checked by a branch without array_index_nospec",
     "loop over set bits of a guest value indexing a per-timer array"),
    ("X44-0035-01", R + "hvm/dm.c:inject_event",
     "device model supplied event type vector and error code stored without validation and injected later",
     "inject an exception with an unchecked vector and error code from a hypercall"),
    ("X44-0036-01", R + "hvm/hvm.c:hvm_set_cr0",
     "guest write to the CR0 cache disable bit triggers WBINVD",
     "cache flush performed for passthrough domains even when the IOMMU snoops"),
    ("X44-0036-02", R + "hvm/hvm.c:task_switch_load_seg",
     "cmpxchg retry loop on guest memory without preemption",
     "set the accessed bit in a guest descriptor with a compare exchange loop"),
    ("X44-0037-01", R + "hvm/hvm.c:hvm_msr_read_intercept",
     "array_index_nospec bound uses the byte array size for a uint64_t view",
     "speculation barrier bound larger than the array being indexed"),
    ("X44-0037-02", R + "hvm/mtrr.c:mtrr_fix_range_msr_set",
     "MSR write path indexes an array with a guest-derived index without array_index_nospec while the read path has it",
     "variable range MTRR array write with an index from the MSR number"),
    ("X44-0037-03", R + "hvm/hvm.c:hvm_latch_shinfo_size",
     "domain bitness latched at runtime changes limits used for already allocated event channels",
     "2-level event channel port beyond the 32-bit limit after a shared info size change"),
    ("X44-0037-04", R + "hvm/hvm.c:hvm_s3_resume",
     "suspend and resume handlers race because one takes the domain lock and the other does not",
     "domain unpause from a parameter set path while a reset is in progress"),
    ("X44-0037-05", R + "hvm/hvm.c:hvm_set_param",
     "write once parameter accepts the same value again and re-runs side effects",
     "free bitmap of special pages re-initialised while the pages are in use"),
]


def main():
    idx = xenidx.Index(xenidx.INDEX)
    enc = idx.encoder()
    out = open(os.path.join(os.path.dirname(__file__), "raw.tsv"), "w")
    out.write("lead\tkind\tinput\trank\tscore\tpath\tfunction\tstart\tend\n")
    for lead, spec, q1, q2 in LEADS:
        hits = idx.find(spec)
        vec = np.asarray(idx.vectors[[int(r["vector"]) for r in hits]], dtype=np.float32).mean(0)
        vec /= np.linalg.norm(vec) or 1.0
        runs = [("similar", spec, idx.rank(vec, "r44", 10))]
        for q in (q1, q2):
            runs.append(("query", q, idx.rank(enc.encode([q], query=True)[0], "r44", 10)))
        for kind, inp, ranked in runs:
            for n, (s, r) in enumerate(ranked, 1):
                out.write(f"{lead}\t{kind}\t{inp}\t{n}\t{s:.4f}\t{r['path']}\t{r['function']}\t{r['start']}\t{r['end']}\n")
    out.close()


if __name__ == "__main__":
    main()
