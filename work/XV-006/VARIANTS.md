# XV-006: similar code found from the kept leads

For each of the 17 leads I didn't refute, I ran `xenidx.py similar` on the lead function and two `query` runs describing its code pattern: 51 runs in all, top 12 hits each, in `XENIDX-RUNS.txt` (aws2, 21 Dec 02:10-02:14 UTC). I then read the top hits that touch the same pattern, and for the lock-order, reset and speculation patterns I also grepped the callers and the lock users.

What the searches settled without a new location:

- X44-0050-02. `pt_update_irq()` drops `tm_lock` before it asserts the interrupt (vpt.c:324-362, 376-383) and runs callbacks outside it (409-422); the vPIT code never takes `irq_lock` (`emul-i8254.c` has no `hvm_isa_irq_*` call); and the device-model `set_isa_irq_level` and `set_pci_intx_level` take `irq_lock` with nothing held. So the only inversions are the RTC and HPET paths already in the lead.
- X44-0050-04. `hvm_isa_irq_assert()`, `hvm_pci_intx_assert()` and `hvm_ioapic_assert()` check their bound first and take `irq_lock`, whose speculation barrier comes before the array access, so the device-model and timer paths are covered. `hvm_set_callback_via()` is the one place where the lock comes before the check (irq.c:434, 462).
- X44-0052-01 and X44-0053-02. The vMCE bank index (`bank_mce_rdmsr()`, `vmce_intel_rdmsr()`) is already X44-0026-01 and V-003-03 in XV-003. vPCI isn't used for Qubes domUs (`XEN_X86_EMU_VPCI` is PVH dom0 only).
- X44-0053-01. The other `WARN_ON()`s in the HVM code can't be reached by a guest: vmx.c:4553 depends on what the hardware reports for a task switch, vmx.c:4689 needs CR4.SMXE, which no guest can set, and vvmx.c:1401 needs nested VMX.
- X44-0048-01 and X44-0048-02. The other `BUG()`s in the nested SVM exit path (nestedsvm.c:1250, 1329; svm.c:2569, 2594) need values that HAP-only nested SVM or `nestedsvm_vmexit_n2n1()` never produces. The VMX side (`nvmx_n2_vmexit_handler()`) crashes only the domain for an unknown exit.
- X44-0049-02. `vmcs_dump_vcpu()` takes the vCPU explicitly; no other dump reads `current->arch.hvm` on a non-HVM vCPU.
- X44-0051-01 and X44-0051-02. The other far-timer callers are in the stime2tsc record already.
- X44-0056-01. No other `for_each_domain` loop applies an HVM-only P2M operation behind a check that PV domains pass.

## LEAD V-006-01 | xen/arch/x86/hvm/vpic.c:491 | the S3 reset clears both vPIC states with memset() without irq_lock
VERDICT V-006-01: code-note

`hvm_s3_suspend()` calls `vpic_reset()` (hvm.c:4064), which clears `d->arch.hvm.vpic[0]` and `[1]` with `memset()` and sets the master's ELCR (vpic.c:482-498) without the `irq_lock` that guards every vPIC update (`vpic_lock()` takes `irq_lock`). The same deliveries that race X44-0050-03, the vRTC update and alarm timers and passed-through INTx, reach `vpic_irq_positive_edge()` on other pCPUs under `irq_lock`. Unlike the vIOAPIC, the vPIC state holds no pointers (`vpic_domain()` uses `container_of()`), so a torn reset can only leave wrong vPIC registers, which the guest's own resume sets up again. The effect stays inside the guest, and the stub domain is the trigger. Found by `similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_reset` (rank 3). Same in r43 and dev-qubes.

## LEAD V-006-02 | xen/arch/x86/monitor.c:125 | the vm_event MSR filter tests a guest MSR number with only a switch bound
VERDICT V-006-02: code-note

`monitored_msr()` gets the bitmap from `monitor_bitmap_for_msr()` and calls `test_bit(msr, bitmap)` (monitor.c:113-126). For the `0 ... 0x1fff` case the number is not masked, while the other two ranges are (`*msr &= 0x1fff`, monitor.c:45-69), which is the same pattern as X44-0056-02. It runs on every guest WRMSR (hvm.c `hvm_msr_write_intercept()`), but only when dom0 has enabled MSR monitoring for the domain through `XEN_DOMCTL_monitor_op`, which Qubes doesn't use. A speculative bit read with no architectural defect. Found by the query on `test_bit` with a guest MSR after a range check (rank 5). Same in r43 and dev-qubes.

## LEAD V-006-03 | xen/common/domain.c:1399 | a crash during a shutdown that waits for a deferring vCPU is dropped, so that vCPU keeps running
VERDICT V-006-03: code-note

`domain_shutdown()` returns as soon as `is_shutting_down` is set (domain.c:1399-1403), so a later `domain_crash()` never reaches the `SHUTDOWN_crash` case that cancels `defer_shutdown` and pauses every vCPU (1409-1417). A vCPU that deferred the first shutdown and whose ioreq then fails (`wait_for_io()`, ioreq.c:192-196) skips `vcpu_end_shutdown_deferral()` and runs on as if no crash had been asked for. On its own the effect stays with the target domain: it keeps running, and its shutdown doesn't finish until that vCPU completes another ioreq. It is the precondition for the host crash in X44-0055-01, so a fix here (apply a crash to deferring vCPUs even during a shutdown) also closes that chain. Found by the X44-0055-01 query on `domain_shutdown` returning early (rank 1). Same in r43; dev-qubes only renamed the field to `shutdown_state`.

## LEAD V-006-04 | xen/arch/x86/traps.c:948 | the execution-state dump holds a foreign VMCS lock across P2M lookups
VERDICT V-006-04: refuted

`vcpu_show_execution_state()` enters a non-current HVM vCPU's VMCS (traps.c:945-949) and then reads the guest stack in `show_hvm_stack()`, whose guest copies take the P2M read lock (traps.c:956-964), the reverse of `ept_enable_pml()`'s order in X44-0057-01. In Qubes it never takes that branch. Its callers are `hvm_triple_fault()`, which passes `current` and returns early at traps.c:930-934, and the '0' debug key, which walks only the hardware domain's vCPUs (keyhandler.c:213-251), and Qubes dom0 is PV. It could matter only with a PVH dom0, where it would still need dom0's own debug key. Found by the X44-0057-01 query on `vmx_vmcs_enter` under the P2M lock and the reviewer's own variant list.
