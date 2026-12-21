# XV-018: second review of the leads in X44-0166 to X44-0175

VERDICT X44-0166-01: duplicate V-016-04 (XV-016/VARIANTS.md)
VERDICT X44-0166-02: duplicate EXP-U39-06 (tracker proofs/xenproject__xen__quarantine-mfn0-wipe)
VERDICT X44-0167-01: duplicate V-016-01 (XV-016/VARIANTS.md)
VERDICT X44-0167-02: refuted
VERDICT X44-0167-03: duplicate V-016-03 (XV-016/VARIANTS.md)
VERDICT X44-0168-01: code-note
VERDICT X44-0168-02: needs-lab
VERDICT X44-0168-03: refuted
VERDICT X44-0168-04: code-note
VERDICT X44-0169-01: needs-lab
VERDICT X44-0169-02: duplicate X44-0005-03 (XV-001B/VERIFY.md)
VERDICT X44-0169-03: duplicate S1B-01 (tracker advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md; X44-0040-01 in XV-005)
VERDICT X44-0169-04: duplicate S1B-01 (tracker advisory 02/37, which records the missing duplicate check and entry cap) and EXP-U39-10 (girq leak at teardown)
VERDICT X44-0169-05: duplicate EXP-U39-04
VERDICT X44-0169-06: duplicate EXP-U39-05
VERDICT X44-0169-07: duplicate EXP-U39-10
VERDICT X44-0169-08: duplicate XSA-509 (CVE-2026-62437, fix 328a146143; X44-0005-02 in XV-001B; tracker proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap)
VERDICT X44-0169-09: code-note
VERDICT X44-0169-10: code-note
VERDICT X44-0170-01: duplicate X44-0157-01 (XV-017/VERIFY.md; VT-d twin X44-0164-01)
VERDICT X44-0170-02: duplicate XSA-537 (CVE-2026-119786, fix 1de334a3ef; tracker advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md; X44-0157-04 in XV-017)
VERDICT X44-0173-01: duplicate X44-0113-04 (XV-012/VERIFY.md)
VERDICT X44-0173-02: refuted

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, thinking max). Every assistant message in this lane's transcript is from that model. The reviewer lanes XF44-0166 to XF44-0175 ran on Gemini 4 Neon (`gemini/gemini-4-neon`, xhigh): all their assistant messages are Gemini, and the one Claude Opus entry in each transcript is a memory-reflection side run. So this is a second review from another model family.

Line numbers refer to r44 (`/srv/lanes/xenwave/trees/r44`) unless a line says r43 or dev-qubes. dev-qubes is QubesOS/xen `119f9b8f47` (22 Nov 2026) in `/srv/qubes-lab/repos/xen` on the lab host. I compared copies of the files involved. In dev-qubes, `vtd/iommu.c` differs only in one fault printk (994-995), `vtd/qinval.c`, `vtd/quirks.c`, `vtd/utils.c` and `x86/iommu.c` are identical, `xsm/dummy.h` differs only in `cf_check` and `const` annotations, and `x86/hvm.c` adds the XSA-509 check and the deferred unlock described under X44-0169-08. For r43 I used `r43-diff-functions.tsv` and direct diffs: the code behind every lead is the same in r43, except that r43 carries the XSA-537 fix (X44-0170-02). I ran no tests and wrote no test code.

## Qubes defaults that decide reach

- HVM qubes with PCI devices (`sys-net`, `sys-usb`) run QEMU in a PV64 Linux stub domain. Under the dummy XSM policy that stub domain may call `XEN_DOMCTL_bind_pt_irq` and `XEN_DOMCTL_unbind_pt_irq` for its target (XSM_DM_PRIV), for IRQs it was given access to (`arch/x86/domctl.c:653-683` for unbind). A compromised stub domain counts as attacker-controlled, together with its guest.
- The hypervisor is a release build: `ASSERT()` is compiled out.
- Qubes sets none of `iommu=verbose`, `iommu=debug` (`passthrough/iommu.c:35`, set only at 105-106 and 122-127), `ats` (`passthrough/ats.c:21-22`) or `iommu=intpost`.
- `force_iommu` is set by `iommu=force|required` (`passthrough/iommu.c:82`) or when x2APIC interrupt remapping comes up (`arch/x86/apic.c:844-845`).
- AMD hosts never share CPU and IOMMU page tables. Intel hosts share them with EPT when the hardware allows.

## X44-0166-01 | vtd/iommu.c:2979 | VT-d translation is switched off before S3/S5 unless force_iommu is set

- Reach: only on a host suspend or poweroff that dom0 starts (`XENPF_enter_acpi_sleep` -> `enter_state()` -> `device_power_down()`, `arch/x86/acpi/power.c:103`, -> `iommu_suspend()`, `passthrough/iommu.c:614-620`). On hosts where x2APIC interrupt remapping came up, `force_iommu` is 1 (`apic.c:844-845`) and `vtd_suspend()` keeps translation on (2979-2980). Where it did not (the DMAR table asks for xAPIC, `apic.c:830-836`, or `x2apic=0`, or remapping failed), translation is cleared (2982).
- Defect: Xen does not stop the passed-through devices. `freeze_domains()` only pauses vCPUs (`power.c:191`). So a driver domain's device can keep doing DMA between 2982 and the sleep itself (`lapic_suspend()`, cache flush, `do_suspend_lowlevel()`, `power.c:106-237`), and with TE clear that DMA is not translated. The second part of the lead (queued invalidation left on when interrupt remapping is on and x2APIC is off, 2984-2989) is not a defect. Remapping stays enabled in that mode, and queued invalidation has to stay enabled with it. The comment at 2984-2987 is only accurate for x2APIC mode.
- Effect: untranslated DMA from a guest-controlled device into host memory during the suspend window.
- Newer code and r43: identical in dev-qubes and r43.
- Earlier reports: XV-016 recorded this as V-016-04 (code-note), with the AMD form, X44-0155-01, where `amd_iommu_suspend()` ignores `force_iommu` (`amd/iommu_init.c:1580-1593, 941`), as needs-lab. I would grade the VT-d case like its AMD twin on hosts where `force_iommu` stays 0, because the reach and the effect are the same there. I keep the earlier record rather than open a second one.

## X44-0166-02 | vtd/iommu.c:3173 | Second quarantine init clears host page 0 for an RMRR device

- Defect: with basic quarantine (no scratch page, the Qubes `.config`), `pdev->arch.leaf_mfn` is only set when a scratch page is built (3213-3223). For a device with an RMRR, 3227 does not tear the tables down, so `pdev->arch.vtd.pgd_maddr` stays set (3211). The next call takes 3171-3174 and runs `clear_domain_page()` on `leaf_mfn`, still 0.
- Reach and effect: the second call comes from `deassign_device()` (`passthrough/pci.c:913`) when the driver domain stops or is restarted, so the qube can trigger it by shutting itself down. The effect is that host page 0 is zeroed. The AMD form is `amd/iommu_map.c:842`.
- Newer code and r43: unchanged in dev-qubes and r43.
- Earlier reports: EXP-U39-06 reproduced it live on nested Xen 4.19.6-7 and wrote a prototype patch (tracker `proofs/xenproject__xen__quarantine-mfn0-wipe`). The reviewer found that record too.

## X44-0167-01 | vtd/qinval.c:157 | One per-CPU poll slot is shared by nested queued-invalidation waits

- Defect: `queue_invalidate_wait()` uses one per-CPU status word (157, 161). It resets the word under `register_lock` (163-164), then polls it after dropping the lock, with the caller's interrupt state (177, 190). Interrupt-context code waits through the same function. An MSI affinity move in `ack_nonmaskable_msi_irq()` -> `move_native_irq()` (`arch/x86/msi.c:444`) rewrites the IRTE and flushes the IEC (`vtd/intremap.c:601-605`). IO-APIC RTE writes do the same (387-389). A nested wait resets the word, and whichever wait descriptor completes first ends both polls. On a host with more than one DRHD, an IOTLB flush started by a hypercall can return before its own wait descriptor completed.
- Effect: an unmap path may free a page while the IOTLB may still hold its translation. An IEC flush may return early.
- The ring-size part of the lead is not a defect: `qinval_next_index()` only waits for hardware to free a slot (58-64).
- Newer code and r43: identical in dev-qubes and r43.
- Earlier reports: XV-016 recorded this as V-016-01 (needs-lab), next to the AMD form X44-0153-01 (`amd/iommu_cmd.c:57-101`, needs-lab).

## X44-0167-02 | vtd/qinval.c:190 | Dead -ETIMEDOUT handling in dev_invalidate_sync()

- Code: since the XSA-373 change `7c893abc4e`, `queue_invalidate_wait()` returns only 0 or -EOPNOTSUPP (210, 213). So the `-ETIMEDOUT` branches of `dev_invalidate_sync()` (230-249) never run, and `iommu_dev_iotlb_flush_timeout()` (`passthrough/pci.c:1734`) has no live caller. A Device-TLB invalidation that never completes leaves the CPU polling forever.
- Reach: `dev_invalidate_sync()` runs only from `dev_invalidate_iotlb()` when `iommu->flush_dev_iotlb` is set (`qinval.c:481-486`). That needs `ats` (`vtd/iommu.c:1465, 1482`), which is off by default (`ats.c:21-22`). Xen's command-line documentation warns that ATS is not safe because of exactly these synchronous waits (`docs/misc/xen-command-line.pandoc:222-230`). Qubes does not enable it.
- Verdict: refuted for Qubes, since no default configuration reaches it. Separately, the "took %lums" message at 208 (and `amd/iommu_cmd.c:100`) divides nanoseconds by 10^7, so it reports tens of milliseconds as milliseconds. That message prints only after a slow wait and affects nothing else.

## X44-0167-03 | vtd/qinval.c:333 | dev_invalidate_iotlb() walks iommu->ats_devices without pcidevs_lock

- Reach: the same ATS gate as X44-0167-02. The list is only filled when `ats` is on.
- Earlier reports: XV-016 recorded this as V-016-03 (code-note), next to the AMD form X44-0153-03 (`amd/iommu_cmd.c:317`). I agree that the locking is wrong. Under Qubes defaults I would call it unreachable.

## X44-0168-01 | vtd/quirks.c:450 | The ME Wi-Fi quirk decides unmapping from a fresh PCI ID read

- Defect: `me_wifi_quirk()` decides whether to map or unmap the ME phantom function (00:03.7 or 00:22.7) by reading the host bridge, ME and Wi-Fi device IDs every time (442, 446, 450, 470, 474), instead of recording what it mapped. If the Wi-Fi device reads as `0xffffffff` when it is deassigned (`domain_context_unmap_one()` -> `me_wifi_quirk()`, `vtd/iommu.c:1919`), the phantom function's context entry stays present. It then points at the old domain's page tables after they are freed.
- Reach: the ID is read-only hardware state, and I found no path in Xen through which a guest chooses it. It changes only if the device stops answering configuration reads, which is a hardware failure. The affected hosts are 2008-2011 Intel platforms (Cantiga, Ironlake, Cougar Point) with one of the listed Intel Wi-Fi cards. The device that would use the stale entry is the ME, not the guest.
- Effect: a stale context entry for the ME's requester ID, and a later `-ESRCH` when the card is assigned again.
- Newer code and r43: identical.
- Earlier reports: none. EXP-U39 listed `quirks.c` as boot and hardware quirks with no guest input (`EXP-U39/covered-clean.md:108`).

## X44-0168-02 | vtd/quirks.c:497 | XSA-36 and XSA-59 chipset error masks are not applied again after S3

- Code: `pci_vtd_quirk()` sets chipset error-masking state once. It sets 0x1AC bit 31 on Tylersburg, JasperForest and Sandybridge (517-523), the AER UR masks and XPUNCERRMSK 0x20c bit 4 on the server parts (525-579), and DMIBAR+0x1c8 bit 20 on Nehalem to Skylake client host bridges (581-612). It is called only from `domain_context_mapping()` (`vtd/iommu.c:1848`) and `intel_iommu_enable_device()` (2363). `vtd_resume()` (3016-3053) re-initialises the DRHDs and turns translation back on, and `device_power_up()` (`power.c:112-141`) calls nothing else. So the masks are written at boot or device setup and never again after an S3 resume. Whether the hardware still holds them after S3 depends on the firmware's resume script, which I can't tell from source. DMIBAR registers are MMIO, and dom0's PCI state save does not cover them.
- Reach: these masks exist because a guest's passed-through device can make the chipset escalate an error (a DMA fault, or an Unsupported Request from DMA into the interrupt address range) into a fatal platform error. After a resume, `sys-net` and `sys-usb` keep their devices, and the default user flow on a laptop is suspend and resume.
- Effect if the bits are lost: the XSA-36 and XSA-59 host crash from a driver domain becomes possible again until the next reboot.
- What a test should observe (register reads only): on a host whose host bridge ID is in 517-590, read DMIBAR+0x1c8 bit 20 (or 0x1AC bit 31, the AER uncorrectable-mask UR bit and 0x20c bit 4 on server parts) after boot, then again after an S3 suspend and resume. A change from 1 to 0 shows the defect. Xen prints "Masked UR signaling on ..." or "Masked VT-d error signaling on ..." at boot but not after resume.
- Newer code and r43: identical in dev-qubes. r43 differs only in the `pci_find_ext_capability()` arguments.
- Earlier reports: none found.

## X44-0168-03 | vtd/utils.c:122 | print_vtd_entries() walks tables without locks in the fault tasklet

- Reach: the only caller is the fault path at `vtd/iommu.c:997-999`, under `iommu_verbose`. That is off unless `iommu=verbose` or `iommu=debug` is given (`passthrough/iommu.c:35, 105-106, 122-127`), and Qubes sets neither. XV-017 refuted the AMD counterpart, `amd_iommu_print_entries()`, for the same reason.
- Verdict: refuted.

## X44-0168-04 | vtd/quirks.c:426 | map_me_phantom_function() dereferences a DRHD that can be NULL

- Defect: `pci_get_pdev(NULL, 00:03.0 or 00:22.0)` (421) returns NULL when Xen has no device entry for the ME function. `acpi_find_matched_drhd_unit(NULL)` then returns NULL (`vtd/dmar.c:200-201`), and 426 or 430 dereferences `drhd->iommu`. `me_wifi_quirk()` checks only that the ME answers a raw configuration read (446, 470).
- Reach: Xen registers the devices present at boot. The entry disappears only when dom0 removes the ME function (`PHYSDEVOP_pci_device_remove`). After that, assigning or deassigning an affected Wi-Fi card crashes Xen. Only dom0 can start this.
- Newer code and r43: identical.

## X44-0169-01 | x86/hvm.c:122 | pt_pirq_softirq_reset() clears the domain pointer while a queued softirq still needs it

The reviewer's description centres on freeing; the clearest path in the code is a different one.

- How the state works: `raise_softirq_for()` sets STATE_SCHED, takes a domain reference and queues the entry on this CPU's `dpci_list` (73-87). `dpci_softirq()` reads `d = pirq_dpci->dom` when it dequeues the entry (1089), sets STATE_RUN (1091), clears STATE_SCHED (1106) and calls `hvm_dirq_assist(d, ...)` (1108). That function takes `d->event_lock` for writing (844).
- Defect (main path): `pt_irq_destroy_bind()` holds `d->event_lock` from 620 to 702. Suppose CPU B is inside `hvm_dirq_assist()` waiting for that lock, so its STATE_RUN stays set. If the device interrupts again before `pirq_guest_unbind()` (689), `raise_softirq_for()` sets STATE_SCHED again and queues the entry with a new domain reference (80). `pt_pirq_softirq_reset()` (696) then sees RUN|SCHED: the `cmpxchg()` fails (122) and the case at 132 sets `dom = NULL` (139), but leaves STATE_SCHED and the reference in place. The queued instance later reads `d = NULL` at 1089, clears STATE_SCHED and calls `hvm_dirq_assist(NULL, ...)`, which dereferences `d` at 838. `put_domain(NULL)` would follow at 1109, and the reference taken at 80 is never dropped. The comment at 133-138 covers only the running instance, which saved `d` before the reset.
- Second path: a reset from SCHED alone (124-129) leaves the entry linked on another CPU's list with state 0, as the comment at 101-105 warns. `pt_irq_create_bind()` then sees it as idle (273). A new interrupt on a third CPU can add the same list node to a second list (83), and the first CPU's `dpci_softirq()` splice and `list_del()` then corrupt both lists. This needs the first CPU to stay in Xen without running softirqs across the stub domain's unbind and rebind.
- Third path (the reviewer's use-after-free): `struct pirq` is freed through `call_rcu()` (`common/domain.c:2425-2430`). The grace period would have to end between a CPU's quiescent-state report at the start of `__do_softirq()` and its own HVM_DPCI softirq. This is the narrowest of the three.
- Reach: a compromised stub domain calls unbind and bind on a pirq it was given (`domctl.c:653-683`) while its guest's device raises interrupts. For PT_IRQ_TYPE_MSI, 611 masks the vector before the lock is taken. More interrupts then come only from ones already in flight, or from the device writing to its MSI address directly, which its IRTE still accepts until the pirq is unmapped. For PT_IRQ_TYPE_PCI and MSI_TRANSLATE nothing is masked first, and the `girq` walk at 643-655 makes the window longer. That walk grows with the duplicate entries of X44-0169-04.
- Effect: a Xen NULL dereference (host crash) and a leaked domain reference. The second path gives per-CPU list corruption.
- What a test should observe: with the guest's device raising interrupts continuously and the stub domain looping `XEN_DOMCTL_unbind_pt_irq` and `XEN_DOMCTL_bind_pt_irq` on that pirq, either a fatal Xen page fault with RIP in `hvm_dirq_assist()` and a near-zero address, or, with instrumentation, `dpci_softirq()` dequeuing an entry whose `dom` is NULL while STATE_SCHED is set. For the second path, `raise_softirq_for()` queueing an entry whose `softirq_list` is still linked elsewhere.
- Newer code and r43: identical in dev-qubes (its `hvm.c` changes do not touch these functions) and r43.
- Earlier reports: none. EXP-U39 listed these functions as clean (`EXP-U39/covered-clean.md:87`).

## X44-0169-02 | x86/hvm.c:273 | pt_irq_create_bind() spins on a softirq that can only run on the same CPU

- Code: when the pirq's softirq is pending, 273-278 drop the event lock, call `cpu_relax()` and retry. Nothing processes softirqs, and the caller holds `pcidevs_lock()`. If the device interrupts the same CPU during the hypercall, the entry is queued on that CPU's list, its softirq cannot run, and the loop never ends.
- Earlier reports: XV-001B recorded this as X44-0005-03 (needs-lab), with a description of the test. It is unchanged in dev-qubes and r43.

## X44-0169-03 | x86/hvm.c:442 | Device and INTx numbers from bind_pt_irq are stored unchecked

- Code: 441-447 store `u.pci.device` and `u.pci.intx` (8 bits each) as given. `__hvm_pci_intx_assert()` and `__hvm_pci_intx_deassert()` bound them only with `ASSERT()` (`arch/x86/hvm/irq.c:96, 131`) before using `device*4 + intx` as a bit index into the 128-bit `pci_intx` map (98, 133).
- Earlier reports: tracker advisory 37 item S1B-01 (patch `s1-xen-boot/0012`). XV-005 marked X44-0040-01 as a duplicate of it, and XEN-QI-PLAN-20261221 item 4 cites a xen-devel report and a booted-Xen trace.

## X44-0169-04 | x86/hvm.c:426 | INTx binds add list entries on every call

- Code: for PT_IRQ_TYPE_PCI and MSI_TRANSLATE, 426-453 allocate and link a `digl` and a `girq` and increment `link_cnt[link]` on every call, before the "already mapped" test at 470. `link_cnt` is a `uint8_t` (`asm/hvm/irq.h:148`). Its only reader is `hvm_set_pci_link_route()` (`hvm/irq.c:348`), for the guest's own ISA routing. Unbind removes one `girq` (643-655) but every matching `digl` (668-677). A PCI bind on a pirq already mapped as MSI is accepted, because only the MSI path checks the existing type (342-346). Teardown frees `hvm_irq_dpci` with a plain `xfree()` (1060-1061, 159-162), so `girq` entries leak.
- Effect: the stub domain can make Xen allocate heap memory without limit, and teardown leaks the `girq` entries. The counter wrap, the uneven unbind and the type mix-up affect only the domain's own interrupt state while posted interrupts are off.
- Earlier reports: tracker advisory 37 records that "the hypercall still lacks a duplicate check or entry cap. A compromised stubdomain can make Xen allocate unlimited `digl` and `girq` heap entries". EXP-U39-10 records the `girq` leak at teardown. The other effects come from the same missing check and would be fixed with it.

## X44-0169-05 | x86/hvm.c:611 | MSI-type unbind or bind on a GSI pirq dereferences a NULL msi_desc

- Code: for PT_IRQ_TYPE_MSI, 602-611 lock the descriptor of whatever pirq the caller names and call `guest_mask_msi_irq()`, which reads `desc->msi_desc->msi_attrib` with no check (`arch/x86/msi.c:423-426`). For a GSI pirq `msi_desc` is NULL. The bind path does the same at 395-407.
- Earlier reports: EXP-U39-04 (stub domain -> Xen crash). Unchanged in dev-qubes apart from the lock helpers, and in r43.

## X44-0169-06 | x86/hvm.c:690 | Unbind always calls msixtbl_pt_unregister()

- Code: bind registers the MSI-X table only when `gtable` is non-zero (311-313), but unbind always unregisters (690), which drops a reference that bind never took.
- Earlier reports: EXP-U39-05 (second part of that record).

## X44-0169-07 | x86/hvm.c:1033 | pci_clean_dpci_irq() clears the flags before returning -ERESTART

- Code: 1033 sets `flags = 0` before 1035 returns `-ERESTART`, so the retry skips the entry and `arch_pci_clean_pirqs()` frees `hvm_irq_dpci` (1060-1061) while its softirq may still be queued. In a release build `hvm_dirq_assist()` then returns early, because `dpci` is NULL (838-842).
- Earlier reports: EXP-U39-10. EXP-U39-ver records it as source-only (`EXP-U39-ver/tracker-notes.md:43`).

## X44-0169-08 | x86/hvm.c:234 | pt_irq_create_bind() lacks the XSA-509 dying-domain check

- Code: r44 and r43 have no `d->is_dying` test after taking the event lock (231-255). dev-qubes has it (`328a146143`, "This is XSA-509 / CVE-2026-62437"). dev-qubes also moves the unlock at 368 to the end of the MSI case (`62dbde7a79`). Under defaults that matters only for posted interrupts, and `pcidevs_lock()` is held throughout.
- Earlier reports: XV-001B (X44-0005-02) and the tracker. The proof `QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap` lists XSA-509 as missing from 4.22.0-1.18, and `EXP-U24-ver/.../xsa-spotcheck-148.txt` lists it as absent from 4.19.6-5 and 4.19.6-7. The r43 tree at rel 9 lacks it too. The same proof notes that the Qubes XSA tracker rates XSA-509 as not affecting Qubes.

## X44-0169-09 | x86/hvm.c:907 | A spurious guest EOI wraps pirq_dpci->pending

- Code: `pending` is a `uint16_t` (`asm/hvm/irq.h:156`). `hvm_pirq_eoi()` (907) and `_hvm_dpci_isairq_eoi()` (952) decrement it without checking for zero. A guest can EOI a passthrough GSI with nothing pending (vIOAPIC or vPIC EOI -> `hvm_dpci_eoi()`, 982-1014). After the wrap, later EOIs skip `pirq_guest_eoi()` (912).
- Effect: every guest IRQ with an ack type arms a 1 ms timer that forces the EOI (`arch/x86/irq.c:1972-1975, 1214-1246`). So the physical line is released after at most 1 ms, the same result a guest gets by never sending an EOI. The guest slows only its own interrupt. Other users of a shared line see the 1 ms delay that any guest can already cause.
- Verdict: code-note. The underflow is real, but it gives the guest nothing it doesn't already have.

## X44-0169-10 | x86/hvm.c:451 | The pirq number is truncated into a uint8_t machine_gsi

- Code: `girq->machine_gsi` is a `uint8_t` (`asm/hvm/irq.h:134`), stored from an `int` pirq at 451 and compared with the full number at 648. It is also used for the EOI lookup at 918.
- Reach: pirqs at or above 256 exist only when `d->nr_pirqs` exceeds 256. That is `nr_static_irqs + extra_domU_irqs` (`common/domain.c:1025`, default 32 extra, `extra_guest_irqs=` at 598-603), capped at `nr_irqs` (1029). It needs a host with more than 224 GSIs or a non-default dom0 setting.
- Effect: an unbind that fails with `-EINVAL`, or an EOI sent to another pirq of the same domain. Both stay inside the domain.

## X44-0170-01 | x86/iommu.c:610 | iommu_free_pgtables() drains the list while map/unmap may still queue pages

- Code: `iommu_free_pgtables()` drains `pgtables.list` without its lock (610-612), after `spin_barrier(&hd->arch.mapping_lock)` (602). VT-d and AMD map and unmap call `queue_free_pt()` after dropping `mapping_lock` (`vtd/iommu.c:2175-2186`, `amd/iommu_map.c:471-480`), and `iommu_queue_free_pgtable()` then takes `pgtables.lock` (707-718). The barrier does not cover work done after the unlock.
- Reach: XV-017 called this dom0-only. A stub domain can also map into its target (`XENMEM_populate_physmap` with XSM_TARGET), so the caller is not only dom0. But the mapping CPU must still be between the unlock and `queue_free_pt()` when teardown reaches 610. Teardown gets there after `is_dying` was set and the rest of `domain_kill()` ran, and the window on the mapping CPU is a few instructions. On Intel with shared EPT tables these paths return early. I agree with code-note.
- Earlier reports: XV-017 X44-0157-01 (AMD, code-note) and X44-0164-01 (VT-d, code-note). X44-0165-03 was marked a duplicate of the latter.

## X44-0170-02 | x86/iommu.c:694 | Page tables freed after xenmem_add_to_physmap() flushed too narrowly

- Code: `xenmem_add_to_physmap()` suppresses the per-operation flushes, then makes two narrow ones (`common/memory.c:1063, 1077` in r44). That drops the full flush that unmap coalescing asks for, and skips the flush entirely when the first iteration fails after removing the old mapping. `free_queued_pgtables()` (684-705) then frees the page table on the assumption that the flush happened.
- Earlier reports: this is XSA-537 (CVE-2026-119786, fix `1de334a3ef`). Its commit message describes both paths. r43 carries the fix as `0511-xsa537.patch` (one full flush at `memory.c:939`). r44 and dev-qubes `119f9b8f47` (`memory.c:1043, 1057`) do not. Tracker advisory 80 records this, and XV-017 marked X44-0157-04 as the same duplicate. The reviewer's statement that r43's `memory.c` is identical to r44 is wrong.

## X44-0173-01 | xsm/dummy.h:652 | MMU_MACHPHYS_UPDATE with DOMID_IO skips the XSM check

- Code: `xsm_mmu_update()` skips the owner check when the owner is `dom_io` (652); it is the only `dom_io` exemption in `dummy.h`. `MMU_MACHPHYS_UPDATE` passes no page-table owner (`arch/x86/mm.c:4236`), so for `foreigndom = DOMID_IO` the only remaining check is `get_page_from_mfn(mfn, dom_io)` (4242). That succeeds for frames `dom_io` owns, and `set_gpfn_from_mfn()` then writes the global M2P (4251). Under Qubes the PV domains besides dom0 are the stub domains.
- Earlier reports: XV-012 X44-0113-04 (needs-lab). It found no Xen consumer that trusts those M2P entries and describes the test.

## X44-0173-02 | xsm/dummy.h:763 | No speculation barrier on the XSM_HOOK cases of xsm_xen_version()

- Code: the XSM_HOOK cases (763-773) return 0 without a barrier, but under the dummy policy those sub-ops are open to every caller, so there is no permission check to get past. The default case goes through XSM_PRIV, where `is_control_domain()` uses `evaluate_nospec()` (`dummy.h:97-100`, `xen/sched.h:1164-1170`). `do_xen_version()` uses the result only to choose between real data and a "<denied>" string (`common/kernel.c:568-753`). The sub-ops refused to guests return the Xen command line and the build ID, which are not another domain's data. The sink is a copy whose addresses don't depend on the data.
- Verdict: refuted. Even a mispredicted path leaks no data that crosses a domain boundary.
