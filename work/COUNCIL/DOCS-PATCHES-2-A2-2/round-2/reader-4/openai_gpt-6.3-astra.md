1. This page collects five reference diffs for three Xen bugs and links to the advisories and live test results. Xen has fixed the IO-APIC crash upstream, but the other two bugs remain open as of 17 December 2026.

2. An `ioreq` page leaves a freed host page mapped, a straddling MMIO access can crash the host, and an unprivileged `XSM_DM_PRIV` caller can trigger a hypervisor fault through `bind_pt_irq`. Who can trigger the first two bugs and which Qubes configurations are affected: not stated.

3. The diffs address the stale mapping and the IO-APIC crash on both `staging` and `stable-4.19`. The `staging` IRQ fix rejects the invalid request with `-EINVAL` instead of faulting. The mechanics of the first two fixes are not stated.

4. Each diff isolates one problem for upstream review. The `.diff` extension avoids double-counting the corresponding Qubes patches. Why these particular code changes were chosen is not stated.

5. I'd check whether the IO-APIC reference diffs differ from XSA-549, why there's no `stable-4.19` IRQ diff, and whether each live test used the exact diff linked here. I'd also check which configurations expose each bug.

6. I skimmed these sentences:
   - “They change `xen/arch/x86/hvm/ioreq.c`, `xen/common/ioreq.c` and `xen/include/xen/ioreq.h` (`Fixes: 85a787c97be0`).”
   - “They change `xen/arch/x86/hvm/intercept.c` and `xen/arch/x86/hvm/vioapic.c` (`Fixes: 1e0d090f9df4`, `Fixes: 9f44b08f7d0e`).”
   - “It changes `xen/arch/x86/domctl.c` and `xen/drivers/passthrough/x86/hvm.c` (`Fixes: fbe487b996b5`).”
   - “These 5 diffs mirror the Qubes R4.3 patches in `../xen-qemu/`, `../post-saturation/p1-xen-419/` and `../saturation/s1-xen-boot/`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There's no “Testing and verification” section to open. I'd follow the trace links, particularly for the first two bugs, because only the IRQ section gives a before-and-after result on the page.
