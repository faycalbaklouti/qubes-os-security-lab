import sys

import numpy as np

sys.path.insert(0, "/srv/lanes/xenwave")
import xenidx  # noqa: E402

H = "r44:xen/arch/x86/hvm/"
RUNS = [
    ("X44-0038-01", H + "hvm.c:hvmop_get_mem_type",
     "hypercall looks up a foreign domain and walks its p2m with an unlocked query",
     "unlocked p2m lookup on a domain that may be torn down concurrently"),
    ("X44-0038-02", H + "hvm.c:do_altp2m_op",
     "hypercall operates on another domain without checking is_dying after teardown freed its structures",
     "per-domain page freed at teardown and left NULL then dereferenced by a later hypercall"),
    ("X44-0038-03", H + "hvm.c:do_altp2m_op",
     "toggle a domain-wide feature flag without a lock and initialise every vcpu",
     "domain_pause_except_self then change domain state without serialising concurrent callers"),
    ("X44-0038-04", H + "hvm.c:do_altp2m_op",
     "guest-controlled vcpu id checked against max_vcpus then used to index d->vcpu directly",
     "index d->vcpu array without domain_vcpu or array_index_nospec"),
    ("X44-0038-05", H + "hvm.c:do_altp2m_op",
     "long continuation value from a helper stored into an int return code",
     "positive restart index returned by a preemptible loop truncated to int"),
    ("X44-0038-06", H + "hvm.c:do_altp2m_op",
     "clamp a guest frame number using a physical address width in bytes",
     "gfn range end compared with maxphysaddr mask instead of max gfn"),
    ("X44-0039-01", H + "intercept.c:hvm_mmio_accept",
     "MMIO accept function crashes the domain but still accepts an access crossing the handler range",
     "emulated MMIO handler called for addresses outside its window"),
    ("X44-0039-02", H + "intercept.c:hvm_next_io_handler",
     "counter of registered entries incremented before the new entry is initialised",
     "register an emulation handler at runtime while other vcpus iterate the handler array"),
    ("X44-0039-03", H + "io.c:g2m_portio_read",
     "internal emulation handler returns X86EMUL_RETRY when a mapping disappeared",
     "BUG on an emulation return code that a guest race can produce"),
    ("X44-0039-04", H + "intercept.c:relocate_portio_handler",
     "assignment used instead of comparison inside an if condition",
     "move an existing port I/O handler to a new port"),
    ("X44-0040-02", H + "irq.c:hvm_set_pci_link_route",
     "uses a pointer to passthrough IRQ state under one lock while teardown frees it under another lock",
     "device model operation on a dying domain touches structures freed during relinquish"),
    ("X44-0040-03", H + "irq.c:hvm_assert_evtchn_irq",
     "spin lock taken again on the same CPU through an event channel notification path",
     "interrupt assertion while holding irq_lock calls back into code that takes irq_lock"),
    ("X44-0040-04", H + "irq.c:hvm_set_callback_via",
     "guest-controlled index bounds-checked then used without array_index_nospec",
     "value from an HVM parameter used to index a small per-domain array"),
    ("X44-0041-01", H + "mtrr.c:mtrr_get_type",
     "memory type lookup for a large page masks range bits and does not request a split",
     "variable MTRR covering only part of a superpage"),
    ("X44-0041-03", H + "mtrr.c:mtrr_get_type",
     "guest physical address bits used to compute an index into a fixed-size array",
     "speculative index into a small table derived from an address after range branches"),
    ("X44-0041-04", H + "mtrr.c:memory_type_changed",
     "recalculation skipped because its condition differs from the condition used to compute effective memory types",
     "is_iommu_enabled versus cache_flush_permitted condition mismatch"),
    ("X44-0041-05", H + "pmtimer.c:pmtimer_change_ioport",
     "guest-settable parameter moves emulation handlers without a lock",
     "register offset computed from a parameter that another vcpu may be changing"),
    ("X44-0042-01", H + "rtc.c:rtc_ioport_read",
     "index register value bounds-checked then used to index a small array",
     "emulated device index port selects an internal register array element"),
    ("X44-0044-01", H + "svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_exitcode",
     "BUG in the default case of a switch over a guest-influenced exit code",
     "unknown nested VM exit reason crashes the hypervisor"),
    ("X44-0044-02", H + "svm/nestedsvm.c:nsvm_vmcb_prepare4vmrun",
     "value read twice from guest-writable memory mapped by the hypervisor",
     "guest mapping released while a local pointer to it is still used"),
    ("X44-0044-03", H + "svm/nestedsvm.c:nsvm_vmcb_prepare4vmrun",
     "copy guest-controlled control fields into a hardware control structure without filtering",
     "nested guest virtual interrupt and extension control bits passed to hardware"),
    ("X44-0044-04", H + "svm/nestedsvm.c:nsvm_vmcb_prepare4vmexit",
     "save hardware register state without checking whether the guest state is loaded",
     "VMSAVE after a context switch stores host state"),
    ("X44-0044-05", H + "svm/nestedsvm.c:nsvm_vcpu_vmrun",
     "error path enters guest mode and delivers a stale exit code",
     "ignored fatal error return from a nested exit handler"),
    ("X44-0044-06", H + "svm/nestedsvm.c:nestedsvm_vmcb_map",
     "unmap the old mapping before the new mapping succeeds leaving a NULL pointer",
     "map a guest frame address without checking alignment"),
    ("X44-0044-07", H + "svm/nestedsvm.c:nestedsvm_vmcb_set_nestedp2m",
     "write a control block field directly without clearing its clean bit",
     "update nested page table root in the hardware control block"),
    ("X44-0044-08", H + "svm/nestedsvm.c:nsvm_vcpu_hostrestore",
     "cached control register written before the setter compares old and new values",
     "restore CR4 before CR0 when switching between guest levels"),
    ("X44-0044-09", H + "svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_ioio",
     "permission bitmap check for a multi-byte access stops at the first clear bit",
     "I/O permission map lookup for nested guest port access"),
    ("X44-0044-10", H + "svm/nestedsvm.c:svm_vmexit_do_stgi",
     "privileged instruction emulated without checking the guest privilege level",
     "intercepted instruction handler missing CPL check"),
    ("X44-0044-11", H + "svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_event",
     "event vector added to an exit code base without a range check",
     "map an injected event vector to a nested exit reason"),
    ("X44-0046-01", H + "svm/svm.c:svm_intercept_msr",
     "MSR number masked to the bitmap offset before a lookup that needs the full number",
     "monitored MSR check uses a truncated MSR index"),
    ("X44-0046-02", H + "svm/svm.c:svm_enable_msr_interception",
     "BUG_ON when an MSR is outside the ranges the bitmap covers",
     "MSR bitmap lookup returns NULL for an MSR accepted by another layer"),
    ("X44-0046-03", H + "svm/svm.c:svm_inject_event",
     "event fields provided by a device model used without validation",
     "default case of event injection coerces unknown event types"),
    ("X44-0047-01", H + "svm/svm.c:nsvm_get_nvmcb_page",
     "nested guest instruction emulation replaces the outer guest's mapped control block",
     "L2 VMLOAD or VMSAVE address remaps the nested VMCB pointer"),
    ("X44-0047-02", H + "svm/svm.c:svm_msr_read_intercept",
     "MSR read handler indexes an array with the MSR number minus a base without array_index_nospec",
     "array indexed by msr minus MSR base in a switch case"),
]

K = 10


def show(title, hits, out):
    out.write(f"### {title}\n")
    out.write("rank\tscore\ttree\tpath\tfunction\tstart\tend\n")
    for n, (s, r) in enumerate(hits, 1):
        out.write(f"{n}\t{s:.4f}\t{r['tree']}\t{r['path']}\t{r['function']}\t{r['start']}\t{r['end']}\n")
    out.write("\n")


def main():
    idx = xenidx.Index()
    queries = [q for run in RUNS for q in run[2:4]]
    qvecs = idx.encoder().encode(queries, query=True)
    with open(sys.argv[1], "w") as out:
        qi = 0
        for lead, spec, q1, q2 in RUNS:
            hits = idx.find(spec)
            vec = np.asarray(idx.vectors[[int(r["vector"]) for r in hits]], dtype=np.float32).mean(0)
            vec /= np.linalg.norm(vec) or 1.0
            show(f"{lead} similar {spec}", idx.rank(vec, "r44", K), out)
            for q in (q1, q2):
                show(f"{lead} query \"{q}\"", idx.rank(qvecs[qi], "r44", K), out)
                qi += 1


if __name__ == "__main__":
    main()
