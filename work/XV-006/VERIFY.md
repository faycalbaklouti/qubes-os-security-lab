VERDICT X44-0048-01: code-note
VERDICT X44-0048-02: code-note
VERDICT X44-0049-01: refuted
VERDICT X44-0049-02: code-note
VERDICT X44-0050-01: duplicate XSA-549 (CVE-2026-142566, fix staging 0822fd6794 / stable-4.19 37d0932fff; tracker advisory 02/45 patch 0012 and Trace 40; earlier lead X44-0039-01)
VERDICT X44-0050-02: needs-lab
VERDICT X44-0050-03: needs-lab
VERDICT X44-0050-04: code-note
VERDICT X44-0050-05: duplicate EXP-U19-04 (tracker work/EXP-U19-ver/SUMMARY.md and proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening, kept tracker-only as [bug:low])
VERDICT X44-0051-01: duplicate EXP-U4-02 (tracker proofs/xenproject__xen__viridian-stimer-overflow, RFC sent to xen-devel with Cc security@xenproject.org on 12 Dec 2026)
VERDICT X44-0051-02: duplicate XEN-KITS-stime2tsc (tracker proofs/xenproject__xen__stime2tsc-overflow, report mailed to security@xenproject.org on 16 Dec 2026; the stimer caller is EXP-U4-02)
VERDICT X44-0052-01: code-note
VERDICT X44-0053-01: confirmed-source
VERDICT X44-0053-02: code-note
VERDICT X44-0054-01: refuted
VERDICT X44-0055-01: needs-lab
VERDICT X44-0056-01: code-note
VERDICT X44-0056-02: code-note
VERDICT X44-0056-03: refuted
VERDICT X44-0057-01: code-note

# XV-006: second review of the leads from XF44-0048 to XF44-0057

Second reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Every assistant message in the ten reviewer transcripts (`/srv/lanes/XF44-00xx/out.jsonl` on aws2) came from Gemini 4 Neon (`gemini/gemini-4-neon`); the one Claude entry in each is a background memory-reflection launch, not part of the review. The two reviews are therefore from different model families.

Code read: the r44 tree (Xen 4.22.0 with the qubes-vmm-xen `main` queue, `/srv/lanes/xenwave/trees/r44`), r43 (Xen 4.19.6, `release4.3` rel 9) compared function by function, and QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) on the lab host as the newest code. The clone has no upstream `staging` branch, so fixes published after 22 Nov (such as XSA-549) are checked against the tracker and the public XSA record instead. Line numbers are r44 unless stated. `devq-r43-compare.tsv` lists, for 75 functions on these leads' paths, whether the r43 and dev-qubes bodies differ from r44; none of the differences changes a verdict, and each lead says what it found.

This file was drafted in the lane's first attempt (21 Dec, 01:23-02:36 UTC) and re-checked in a second session from 02:42 UTC, both on Claude Opus 5.5. The second session found the reviewer files unchanged (md5), re-read the r44 code behind every needs-lab, confirmed-source and refuted verdict and every variant, and corrected two reach statements: X44-0050-03 is also reachable through an unmodified device model, and X44-0055-01 works with any instruction that needs two device-model round trips.

Qubes defaults assumed for reach: XSM off (dummy policy), release build (`# CONFIG_DEBUG is not set`, so `ASSERT()` is compiled out), PV32 and shadow paging off, AppVMs PVH, sys-net, sys-usb and other HVM qubes with a PV64 Linux stub domain that has one vCPU (`tools/libs/light/libxl_dm.c:2085`), and nested virtualisation disabled (`qubes-core-admin/templates/libvirt/xen.xml:24-27`). PVH domUs have the vLAPIC but no vIOAPIC, vPIC, vPIT, vRTC or vHPET, so every vIOAPIC lead below needs an HVM qube.

Viridian under Qubes defaults: the Qubes template emits `<viridian/>` (`xen.xml:83`), but libvirt's libxl driver never reads that element. In v10.5.0, the R4.3 version (`qubes-core-libvirt` `release4.3` `version`), `src/libxl/libxl_conf.c` has no Viridian mapping at all; on master (R4.4 ships 12.8.0) it maps only `<hyperv mode=...>` (lines 584-666), and its own test `viridian-hvm.xml` uses `<hyperv mode="custom">`. libxl's default is `viridian = false` (`libxl_create.c:358`), so a Qubes HVM qube starts with `HVM_PARAM_VIRIDIAN == 0` and the Viridian MSRs fall through to Xen's own leaves (`msr.c:275-283`, `612-620`). This is a source reading only, not checked on a running system. While the parameter is 0, the stub domain can set it once (`hvm.c:4137`, `4176-4183`, `4195-4203`, `4234-4239`), with any feature bits, stimer included.

## X44-0048-01 | xen/arch/x86/hvm/svm/svm.c:2563 | an L2 VMLOAD or VMSAVE that L1 doesn't intercept replaces L1's mapped VMCB, and the next L2 exit reads through NULL

What the code does. For an exit taken while the vCPU runs an L2 guest, `svm_vmexit_handler()` reads `ns_vmcb = nv->nv_vvmcx` and immediately dereferences it (svm.c:2550-2565). `nestedsvm_check_intercepts()` returns `NESTEDHVM_VMEXIT_HOST` when L1 did not ask for the exit (nestedsvm.c:888-892 for the general2 group, 1275-1277), and the handler then falls into its normal switch (svm.c:2571-2572), which has no guest-mode check for `VMEXIT_VMLOAD` and `VMEXIT_VMSAVE` (2951-2956). `svm_vmexit_do_vmload()` and `svm_vmexit_do_vmsave()` (2162-2226) treat the instruction as if L1 had executed it: `nsvm_efer_svm_enabled()` is true because L2's EFER must have SVME set (`svm_vmcb_isvalid()`, vmcb.c:340, and `guest_efer = ns_vmcb->_efer` at nestedsvm.c:464), and `nsvm_get_nvmcb_page(v, rax)` calls `nestedsvm_vmcb_map(v, rax)` with L2's RAX.

The defect. `nestedsvm_vmcb_map()` unmaps the current virtual VMCB, sets `nv_vvmcx = NULL` and `nv_vvmcxaddr = INVALID_PADDR` whenever the address differs (nestedsvm.c:26-31), and returns 0 if the new frame can't be mapped writable (37-46). The L2 guest keeps running with no virtual VMCB. The exit can reach L0 in two ways: on CPUs without virtual VMLOAD/VMSAVE the L1 VMCB always intercepts both (vmcb.c:60-62; only `svm_nested_features_on_efer_update()` clears them, and only with `cpu_has_svm_vloadsave`, nestedsvm.c:1539-1547), and the L2 VMCB ORs that in (396-397) while the routing check uses L1's own cached bits (369, 890); on newer CPUs L1 can set the intercept in its VMCB while marking the intercepts clean, so the cache stays stale (358-370) while the merge uses the new value (396-397). Another L1 vCPU can also rewrite `ns_vmcb->_general2_intercepts` between the copy at 369 and the checks at 396 and 576, because that VMCB is L1 memory.

Effect. On the next L2 exit, `ns_vmcb->exitinfo1` at svm.c:2563 is a read of `NULL + 0x78` (vmcb.h:428) in Xen with an HVM vCPU's page tables, which is a fatal page fault and a host crash. If L1 intercepts #GP, the injected #GP goes through `nsvm_vcpu_vmexit_event()` (nestedsvm.c:760-767) to the same NULL VMCB in `nsvm_vmcb_prepare4vmexit()` (942-955). If RAX names a writable L1 frame instead, L1's VMCB is silently swapped for that frame, which only corrupts the domain's own memory.

Reach. None under Qubes defaults. It needs `XEN_DOMCTL_CDF_nested_virt` and the SVM CPUID bit, which only dom0 can give a domain; Qubes disables both for every qube (`xen.xml:24-27`), libxl defaults `nested_hvm` to false, and `hvm_efer_valid()` refuses EFER.SVME without nested virtualisation (hvm.c:969-970). SUPPORT.md lists x86 Nested HVM as Experimental (SUPPORT.md:860-867), so it is outside Xen's security support. With nested HVM on an AMD host, the kernel of the L1 domain triggers it.

Newer code and earlier reports. `nestedsvm_vmcb_map()`, `svm_vmexit_do_vmload()`, `svm_vmexit_do_vmsave()` and `nsvm_get_nvmcb_page()` are identical in r43 and dev-qubes; the nested block of `svm_vmexit_handler()` only gained renames. No XSA in xsa-history.tsv touches it, and the tracker has no report (the only hits are raw diff listings in EXP-U56).

Why code-note. A real host-crash defect, but only after dom0 enables a feature that Qubes turns off and Xen does not security-support.

## X44-0048-02 | xen/arch/x86/hvm/svm/svm.c:2565 | an L2 RDPRU exits with a code the nested classifier doesn't list, which hits BUG()

What the code does. `construct_vmcb()` always sets `GENERAL2_INTERCEPT_RDPRU` in the L1 VMCB (vmcb.c:60-67), and `nsvm_vmcb_prepare4vmrun()` ORs the L1 intercepts into the L2 VMCB (nestedsvm.c:396-397). Every L2 exit goes through `nsvm_vmcb_guest_intercepts_exitcode()` (svm.c:2565, nestedsvm.c:1216), whose general2 case covers `VMEXIT_VMRUN ... VMEXIT_XSETBV`, 128 to 141 (nestedsvm.c:888-892, vmcb.h:289). `VMEXIT_RDPRU` is 142 (vmcb.h:290).

The defect. 142 falls to `default: BUG();` (nestedsvm.c:902-905). The classifier only knows the exit codes the L1 intercept fields can produce; the RDPRU intercept that Xen adds for itself is outside them.

Effect. On a host CPU with RDPRU (AMD Zen 2 and later), one RDPRU executed by the L2 kernel stops Xen with `Xen BUG at arch/x86/hvm/svm/nestedsvm.c:904`. `BUG()` is not compiled out in release builds. The other exit codes outside the ranges, `#CP` (85) and the write traps, need CET or SEV-ES in L2, which Xen doesn't offer.

Reach. Same as X44-0048-01: nested HVM only, which Qubes disables and SUPPORT.md calls Experimental.

Newer code and earlier reports. dev-qubes has `d1a5335baa` ("nestedsvm: Crash domain rather than Xen on unexpected VMEXIT"), so there the same RDPRU crashes only the domain. RDPRU is still missing from the range. r43 has the same `BUG()` and the same unconditional RDPRU intercept. Nothing in the tracker.

Why code-note. Real, host-wide when reached, but only reachable after dom0 enables nested HVM.

## X44-0049-01 | xen/arch/x86/hvm/svm/vmcb.c:74 | INVLPGB, TLBSYNC and MCOMMIT are not intercepted

What the code does. `construct_vmcb()` sets only `GENERAL3_INTERCEPT_BUS_LOCK` in the general3 intercepts (vmcb.c:73-74), so the INVLPGB, INVLPGB_ILLEGAL, MCOMMIT and TLBSYNC intercept bits stay clear.

Why these instructions don't run in a guest. The intercepts only matter if the guest can execute the instructions. INVLPGB and TLBSYNC are usable in guest mode only when the hypervisor sets the INVLPGB/TLBSYNC enable bit, bit 7 of the control word at VMCB offset 0x090; with it clear, the AMD APM defines both instructions to raise #UD in the guest. Xen names only bits 0-5 of that word (`_np`, `_sev`, `_sev_es`, `_gmet`, `_np_sss`, `_vte`, vmcb.h:479-488) and only ever sets `_np` (vmcb.c:148, svm.c:423). Linux KVM is built the same way: its `misc_ctl` names bits 0-3 and 11 only (`arch/x86/include/asm/svm.h:246-250`, upstream master), and `arch/x86/kvm/svm/svm.c` neither enables nor intercepts INVLPGB. MCOMMIT needs EFER.MCOMMIT, and `hvm_efer_valid()` refuses any EFER bit outside `EFER_KNOWN_MASK` (hvm.c:954-955, msr-index.h:222-224), so a guest can't turn it on.

Effect, even if they did run. A guest INVLPGB invalidates TLB entries tagged with the guest's ASID on every CPU. On other CPUs that ASID number may belong to another domain, so the worst case is extra TLB misses for that domain. A spurious invalidation can't expose or change another domain's memory. The claimed host-wide slowdown is not shown by the code.

Newer code and earlier reports. dev-qubes and r43 leave the same bits clear (r43 doesn't even name general3). Nothing in the tracker or xsa-history.tsv.

Why refuted. The instructions raise #UD in every Qubes guest, so the missing intercepts can't be reached. The hardware behaviour comes from the APM and KVM's matching design, not from a test.

## X44-0049-02 | xen/arch/x86/hvm/svm/vmcb.c:254 | the VMCB dump compares against `current->arch.hvm` without checking that current is an HVM vCPU

What the code does. `svm_vmcb_dump()` calls `svm_sync_vmcb(curr, ...)` when `vmcb == curr->arch.hvm.svm.vmcb` (vmcb.c:246-255). Its callers are `svm_vmexit_handler()` for `VMEXIT_INVALID` (svm.c:2619), where current is the HVM vCPU, and the 'v' debug key (vmcb.c:399-435). That key runs either in the dom0 vCPU that issued `XEN_SYSCTL_debug_keys`, which is PV in Qubes, or from the serial console, where `handle_keypress()` defers it to `keypress_tasklet`, which runs on an idle vCPU (keyhandler.c:81, 90-100).

The defect. On a PV or idle vCPU, `arch.hvm.svm.vmcb` reads the other member of the `pv`/`hvm` union, so the comparison means nothing.

Effect. For the idle vCPU the field is zeroed memory and never matches. For dom0's vCPU, a match would need dom0's own PV state to equal a live VMCB pointer. The realistic result is a debug dump that may show stale hidden-segment state.

Reach. Only dom0 (`XEN_SYSCTL_debug_keys` is privileged under the dummy policy) or someone at the physical serial console.

Newer code and earlier reports. Same in dev-qubes (only field renames) and in r43 (`svmdebug.c`). The reviewer cites a xen-devel series ("x86/svm: Pass struct vcpu to svm_vmcb_dump()") that would remove it; it is not in dev-qubes.

Why code-note. A real misuse of the union that only dom0 or the console can trigger, with no effect beyond the dump itself.

## X44-0050-01 | xen/arch/x86/hvm/vioapic.c:147 | a string MMIO access that runs past the vIOAPIC window makes the handler use a NULL vIOAPIC

What the code does. `hvm_mmio_accept()` crashes the guest when the last byte of an access lies outside the handler's range, but still returns 1 (intercept.c:23-40). `hvm_process_io_intercept()` then calls the handler for every element (109-194), and for an element past the 256-byte window `addr_vioapic()` returns NULL (vioapic.c:47-62). `vioapic_read()` and `vioapic_write()` only `ASSERT()` the pointer (147, 360) and then read or write `vioapic->ioregsel`.

Effect. Any HVM guest kernel can do this with one `rep stos` or `rep movs` that starts in the last element of the window. On a release build it is a fatal page fault in Xen at `NULL + 0x18` and a host crash, as shown by the tracker's nested test (Trace 40).

Newer code and earlier reports. This is XSA-549 (CVE-2026-142566), published 11 Dec 2026: `hvm_mmio_accept()` now returns false for a straddling access (staging `0822fd6794`, stable-4.19 `37d0932fff`). The tracker found and reported it on 10 Dec (advisory `02/45`, patch `0012`), and the earlier wave lead X44-0039-01 covers it too. The fix is in neither package tree (no `xsa549` in `meta/r44/patches.tsv` or `meta/r43/patches.tsv`, and `hvm_mmio_accept()` is unchanged in r44 and r43) nor in dev-qubes, which predates it.

Why duplicate. Already fixed upstream as XSA-549 and fully covered by the tracker.

## X44-0050-02 | xen/arch/x86/hvm/vioapic.c:258 | the vIOAPIC takes the vRTC and vHPET locks inside irq_lock, while the RTC and HPET take irq_lock inside theirs

What the code does. `vioapic_write_redirent()` takes `d->arch.hvm.irq_lock` (vioapic.c:233) and, for pin 0, calls `vlapic_adjust_i8259_target()` before releasing it (256-259, unlock at 272). When the chosen vCPU changes, that calls `pt_adjust_global_vcpu_target()` (vlapic.c:1327-1330), which takes the vPIT lock, `pl_time->vrtc.lock` and `pl_time->vhpet.lock` in turn (vpt.c:622-635), and inside them `pt_migrate` and the vCPUs' `tm_lock` (vpt.c:587-608). The opposite order exists in three places. `rtc_ioport_write()` holds `vrtc.lock` (rtc.c:478) and calls `rtc_update_irq()` for a REG_B write (553), which calls `hvm_isa_irq_deassert()` and `hvm_isa_irq_assert()` (rtc.c:76-78), and those take `irq_lock` (irq.c:214, 236). `rtc_ioport_read()` of REG_C does the same (rtc.c:687-692), and so do the RTC update and alarm timer callbacks, which run on any pCPU (rtc.c:233-246, 458-470). `hpet_write()` holds `vhpet.lock` (hpet.c:369) and calls `hvm_ioapic_deassert()` for an `HPET_STATUS` write (431), which takes `irq_lock` (irq.c:69).

The defect. This is an AB-BA lock inversion between `irq_lock` and `vrtc.lock`, and another between `irq_lock` and `vhpet.lock`. No lock above them serialises the vIOAPIC MMIO path against the RTC port I/O path; both run on whatever pCPU the guest's vCPU is on.

Reach. Any HVM guest kernel. The guest makes the i8259 target follow RTE 0's destination: delivery mode ExtINT, unmasked, LVT0 masked on every vCPU, and `__vlapic_accept_pic_intr()` then picks the vCPU whose APIC ID is in `dest_id` (vlapic.c:1283-1294). Each write of RTE 0 that changes `dest_id` moves the target, and the top-word write that carries `dest_id` also takes the `gsi == 0` branch. On a second vCPU the guest keeps writing RTC REG_B with an interrupt enable bit set while the matching flag stays in REG_C, so every write calls `rtc_update_irq()` (the test at rtc.c:70-73). Qubes HVM qubes (sys-net, sys-usb, HVM StandaloneVMs) have 2 vCPUs and all of these devices by default. A 1-vCPU guest can race the RTC timer callbacks running on another pCPU instead. PVH qubes have no vIOAPIC, vPIC or vRTC.

Effect. When both sides meet, one pCPU holds `irq_lock` and spins for `vrtc.lock` while another holds `vrtc.lock` and spins for `irq_lock`. Xen's spinlocks don't time out, so both pCPUs spin in Xen for good. The domain can't be paused or destroyed, because its vCPUs never leave Xen, and every later user of that `irq_lock` or `vrtc.lock` joins the wait. With the NMI watchdog enabled it becomes a panic; without it, the host loses those pCPUs and degrades from there.

Newer code and earlier reports. `vioapic_write_redirent()`, `vlapic_adjust_i8259_target()`, `pt_adjust_global_vcpu_target()`, `pt_adjust_vcpu()`, `rtc_update_irq()`, the RTC timer callbacks, `hpet_write()` and the irq.c helpers are identical in r43 and dev-qubes. dev-qubes' `rtc_ioport_write()` only gained the century register and keeps the same lock order. The only XSAs on these files (XSA-121 and XSA-503 on rtc.c, XSA-261, 336 and 453 on vpt.c) are unrelated. The tracker has no report: `pt_adjust_global_vcpu_target` and `vrtc.lock` appear only in this wave's records, and `i8259_target` only in an EXP-U56 diff listing.

What a test should show. In a nested lab, a 2-vCPU HVM guest runs vCPU 0 rewriting RTE 0's destination between APIC IDs 0 and 2 (ExtINT, unmasked, LVT0 masked) and vCPU 1 rewriting RTC REG_B with UIE set after UF is latched. The guest should stop responding within seconds. From another CPU, debug key `d` should show one pCPU in `_spin_lock` under `pt_adjust_global_vcpu_target` ← `vlapic_adjust_i8259_target` ← `vioapic_write_redirent`, and another in `_spin_lock` under `hvm_isa_irq_assert`/`_deassert` ← `rtc_update_irq` ← `rtc_ioport_write`; `xl destroy` of the guest should not complete. Moving `vlapic_adjust_i8259_target()` after the `spin_unlock()` should make the same loop run indefinitely without a hang. The HPET variant uses an `HPET_STATUS` write on a level-triggered timer instead of REG_B.

Why needs-lab. The inversion and the guest's reach are clear from the code. A test is still needed to show how quickly the race hits and what the stuck pCPUs do to the rest of the host. Under the Qubes threat model this is a denial of service; on Xen's own scale a guest-triggered hypervisor deadlock is XSA material.

## X44-0050-03 | xen/arch/x86/hvm/vioapic.c:652 | the S3 reset clears `vioapic->domain` without irq_lock while other pCPUs can still deliver interrupts

What the code does. `hvm_s3_suspend()` pauses the domain, takes `domain_lock()` and resets the devices, `vioapic_reset()` included (hvm.c:4040-4074), without `irq_lock`. `vioapic_reset()` first zeroes everything before `redirtbl` with `memset()`, including `domain`, `nr_pins` and `base_gsi`, then masks each pin and finally restores `base_gsi`, `nr_pins` and `domain` (vioapic.c:636-670). Deliveries run under `irq_lock`: `vioapic_irq_positive_edge()` looks up the pin with `gsi_vioapic()`, checks the mask, and calls `vioapic_deliver()`, which reads `vioapic->domain` and dereferences `d->vcpu` (vioapic.c:64-88, 489-519, 412-487).

The defect. Pausing the domain stops its vCPUs but not the other sources of deliveries. The vRTC update and alarm timers keep running through S3, since `rtc_reset()` only destroys the periodic timer (rtc.c:810-821) and those callbacks assert IRQ 8 (rtc.c:233-246, 458-470). Passed-through INTx lines are asserted from `HVM_DPCI_SOFTIRQ` on whichever pCPU took the physical interrupt. A delivery that passes `gsi_vioapic()` before the `memset()` and reads `vioapic->domain` after it uses a NULL domain.

Reach. `HVM_PARAM_ACPI_S_STATE` can be set by any domain other than the target that passes `xsm_hvm_param(XSM_TARGET, ...)` (hvm.c:4137, 4176-4182), which includes the target's stub domain, and value 3 runs `hvm_s3_suspend()` (hvm.c:4273-4278). An unmodified device model sets it too: upstream QEMU's Xen machine writes 3 from its suspend notifier when the guest enters S3 and 0 from its wake-up notifier (QEMU master `hw/i386/xen/xen-hvm.c:110-112, 614-616, 658-662`, read 21 Dec), and Qubes keeps libxl's `acpi_s3` default on, since `xen.xml` has no `<pm>` element (libxl_create.c:354). So the guest kernel can open the window itself by entering S3, but it can't wake itself, which leaves it one attempt per S3 entry. A compromised stub domain can cycle S3 at will. Each cycle gives one attempt, because the reset masks every pin and the guest has to unmask them again after resume.

Effect. If hit, a NULL dereference in Xen and a host crash. Debug builds would stop at the `ASSERT()` at vioapic.c:424 or the `ASSERT_UNREACHABLE()` at 497 first. The window is a few dozen instructions per S3 cycle, and few deliveries arrive while the domain is paused: the vRTC update and alarm timers fire about twice a second at most, and a passed-through level-triggered INTx line is asserted once and not again until the guest's EOI releases the physical interrupt (passthrough/x86/hvm.c:864-869, 891-912; `PT_IRQ_TIME_OUT` is still defined in iommu.h:232 but nothing uses it). So the hit rate is probably very low.

Newer code and earlier reports. Identical in r43 and dev-qubes. The tracker's EXP-U19-03 (`hvm_s3_resume()` without `domain_lock()`, tracker-only `[bug:low]`) already notes that `vioapic_reset()` clears `vioapic->domain` without `irq_lock`, but only for a vCPU that runs early through a second S3 call, which needs a 2-vCPU stub domain. Its fix doesn't cover deliveries from timers and softirqs, which work with the default 1-vCPU stub domain. It is related, not a duplicate.

What a test should show. Run many S3 suspend and resume cycles from the stub domain while the guest keeps IRQ 8 unmasked and edge-triggered with RTC update and alarm interrupts on. A debug build with a delay inserted between the `memset()` and the restores in `vioapic_reset()` would show the race without luck. Expect a page fault in `vioapic_deliver()` with a NULL domain, called from `rtc_update_timer2()` or `hvm_dirq_assist()` on one pCPU while `hvm_s3_suspend()` runs on another. Taking `irq_lock` around the reset, or not clearing `domain`, `nr_pins` and `base_gsi`, should end it.

Why needs-lab. A real unlocked reset of state that interrupt delivery reads, reachable by the stub domain, with a crash as the effect. Whether the window can be hit in practice needs a test.

## X44-0050-04 | xen/arch/x86/hvm/vioapic.c:506 | a guest-chosen GSI reaches `redirtbl[pin]` with only branch bounds checks

What the code does. A guest sets `HVM_PARAM_CALLBACK_IRQ` (guest-settable, hvm.c:4144) with the GSI type. `hvm_set_callback_via()` takes `irq_lock` first (irq.c:434), then reads the GSI from the low byte (0-255, line 461), checks it against `nr_gsis` (48 for a domU, 462), increments `gsi_assert_count[gsi]` (465) and calls `vioapic_irq_positive_edge()` (467), which bounds the pin again in `gsi_vioapic()` (vioapic.c:80-81) and indexes `redirtbl[pin]` (506).

The defect. None of these indexes is masked with `array_index_nospec()`, unlike `vioapic_read_indirect()` and `vioapic_write_redirent()` (vioapic.c:126-127, 228-229). The speculation barrier inside `spin_lock()` comes before the bounds check here, so it doesn't help.

Effect. Speculative only. A mispredicted check lets the CPU read past `gsi_assert_count` and `redirtbl` for gsi up to 255. The value read feeds only branches and, five or more branches later, a vector-indexed bit set in a vLAPIC's IRR or TMR. There is no architectural out-of-bounds access.

Reach. Any HVM guest kernel.

Newer code and earlier reports. Same in r43 and dev-qubes; commit `346e7d0f4b` hardened only the two other indexes. No XSA, nothing in the tracker.

Why code-note. A hardening gap of the kind Xen fixes without an advisory, with no demonstrated leak and no architectural defect.

## X44-0050-05 | xen/arch/x86/hvm/vioapic.c:267 | a top-word RTE write can reach `ASSERT(!top_word)`

What the code does. `vioapic_write_redirent()` asserts that a top-word write never injects an interrupt (vioapic.c:262-270). It can: `vioapic_update_EOI()` clears Remote IRR and drops `irq_lock` around `hvm_dpci_eoi()` on IOMMU-enabled domains (521-562), and a PIRQ-routed GSI is counted as asserted without ever setting Remote IRR.

Effect. A panic on debug builds only. Release builds compile the assert out and deliver the interrupt to the guest itself, which is what a real IO-APIC does for an asserted level-triggered line. The PIRQ route also needs `X86_EMU_USE_PIRQ`, which libxl leaves off for new domains (libxl_create.c:365).

Newer code and earlier reports. Same in r43 and dev-qubes. This is the tracker's EXP-U19-04 (`work/EXP-U19-ver/SUMMARY.md` items 14 and 40, proof folder `xenproject__xen__hvm-s3-vioapic-dmop-hardening`), kept tracker-only as `[bug:low]` because Qubes ships release builds. The PIRQ route is a second way to the same debug-only assert.

Why duplicate. Same line, same effect, already recorded.

## X44-0051-01 | xen/arch/x86/hvm/viridian/time.c:175 | the stimer expiry arithmetic can wrap, truncate or divide to zero

What the code does. `start_stimer()` adds the guest's 64-bit count to signed time values, truncates the missed-tick count to `unsigned int`, divides the count by it, and asserts `expiration - now > 0` before computing the timeout (time.c:145-224, lines 175, 178-203, 207-208, 215, 218).

Effect. Debug builds can panic at the assert. Release builds arm an already-expired timer, so the guest's own timer fires early or repeatedly. `poll_stimer()` re-arms only after the guest has consumed the previous message, so this stays inside the guest.

Reach. Needs `HVMPV_stimer`. Under Qubes defaults `HVM_PARAM_VIRIDIAN` is 0 (see the top of this file), so a guest alone can't reach it. The stub domain can set the parameter once with stimer enabled. libxl's default Viridian set, when Viridian is on, has no stimer either (libxl_x86.c:317-326).

Newer code and earlier reports. Same in r43 and dev-qubes. This is EXP-U4-02: `proofs/xenproject__xen__viridian-stimer-overflow` shows the debug panic and the release-build overflow live on nested Xen, and the patch went to xen-devel as an RFC, Cc security@xenproject.org, on 12 Dec 2026. The reviewer's new point, that `<viridian/>` leaves Viridian off in Qubes and the stub domain could turn it on, changes who can reach it, not the bug.

Why duplicate. Already analysed, tested and sent.

## X44-0051-02 | xen/arch/x86/hvm/viridian/time.c:218 | a far stimer deadline overflows the TSC conversion

What the code does. The timeout `(expiration - now) * 100` and `timeout + NOW()` are not bounded (time.c:218, 223), and a far deadline overflows `stime2tsc()` in `reprogram_timer()`, programming a TSC deadline in the past. The pCPU then takes timer interrupts without end.

Newer code and earlier reports. This is XEN-KITS-stime2tsc: `proofs/xenproject__xen__stime2tsc-overflow` fixes it at `stime2tsc()`, shows that default PV, PVH and HVM guests reach it through `VCPUOP_set_singleshot_timer` and `MSR_IA32_TSC_DEADLINE` without Viridian, and the report went to security@xenproject.org on 16 Dec 2026 (ACTIONS.md line 859). The stimer caller itself is EXP-U4-02. XV-003 already recorded the other callers as the same duplicate.

Why duplicate. Same root cause, already reported.

## X44-0052-01 | xen/arch/x86/hvm/viridian/viridian.c:442 | the crash-MSR index into `crash_param[]` has no speculation mask

What the code does. `guest_wrmsr_viridian()` and `guest_rdmsr_viridian()` turn `HV_X64_MSR_CRASH_P0` to `P4` into an index into `vv->crash_param[]` after the switch range (viridian.c:350-360, 433-443), without `array_access_nospec()`. The sibling handlers use it (time.c:364-366, 389-391; synic.c).

Effect. Speculative only. On the read path the loaded value goes to `*val` and then to the guest's RAX:RDX, with no dependent load that could leak it; the write path is a speculative store into the vCPU's own Viridian structure area. The array index is architecturally always 0-4.

Reach. Only a Viridian domain. Under Qubes defaults `HVM_PARAM_VIRIDIAN` is 0 (see the top of this file), so these MSRs reach `guest_rdmsr_xen()` instead. The reviewer's "every default HVM qube" assumed libxl sets Viridian for `<viridian/>`, which libvirt doesn't pass on. It becomes reachable after the stub domain enables Viridian, or with a `<hyperv>` element on R4.4.

Newer code and earlier reports. Same in r43 and dev-qubes. No XSA. The calibration lane XFC-0003 noted the same pattern in its copy.

Why code-note. A hardening gap with no leak path, behind a feature that is off by default.

## X44-0053-01 | xen/arch/x86/hvm/vlapic.c:511 | a sub-dword string write to the ICR sends INIT or SIPI twice in one exit and hits WARN()

What the code does. `vlapic_ipi()` handles INIT and STARTUP by pausing the sender, storing the ICR in `init_sipi.icr` and scheduling a tasklet; if `init_sipi.icr` is already set it executes `WARN()` (vlapic.c:494-518). A `rep stos` or `rep movs` of 1- or 2-byte elements to the ICR at `0xfee00300` is emulated as one batch: `hvmemul_rep_stos()` sends it as a multi-element MMIO request (emulate.c:2234-2237), `hvmemul_do_io()` limits the count only at the page boundary (283-293), and `hvm_process_io_intercept()` calls `vlapic_mmio_write()` for every element (intercept.c:156-194). Each sub-dword write does a read-modify-write of the ICR (vlapic.c:940-958). The first element stores the INIT delivery mode (`vlapic_set_reg()` at 853), so the next element's write still carries it and calls `vlapic_ipi()` again.

The defect. The tasklet that clears `init_sipi.icr` runs only from the idle vCPU after this exit returns (tasklet.c:47-50), so within the batch the second call always finds it set and reaches the "should be impossible" `WARN()` at line 511.

Effect. Each such instruction prints `Xen WARN at arch/x86/hvm/vlapic.c:511` and a full register and stack dump into Xen's console ring (bug.h:114, common/bug.c:68-72), with no rate limit, and on the serial line too if one is configured. The guest loses its own second INIT or SIPI. Nothing else changes, and Xen keeps running. A guest in a loop floods `xl dmesg` and pushes older messages out of the ring.

Reach. Any HVM or PVH guest kernel whose xAPIC page is emulated. On AMD hosts that is always, since Xen has no AVIC and an unmapped GFN reads back as `p2m_mmio_dm` (p2m-pt.c:790). On Intel without APIC-access virtualisation it is the same. Intel hosts with APICv map the page as `p2m_mmio_direct`, which `hvmemul_rep_stos()` refuses to batch (emulate.c:2231-2232).

Newer code and earlier reports. `vlapic_ipi()` is the same in dev-qubes; r43 differs only in the vector-validity check. `vlapic_mmio_write()` and the emulation path are identical. Nothing in the tracker or xsa-history.tsv.

Why confirmed-source. Every step, from the batching to the read-modify-write to the deferred tasklet and the WARN, is fixed by the code above, and a test would only print the WARN text. This is not a security issue under the Qubes threat model (log flooding only); under the 14 Dec rule it is a tracker note at most.

## X44-0053-02 | xen/arch/x86/hvm/vlapic.c:638 | the xAPIC MMIO register offset has no speculation mask

What the code does. `vlapic_mmio_read()` and `vlapic_mmio_write()` compute the offset from the guest's address and check it against the last register (vlapic.c:621-653, 917-964), after `vlapic_range()` has checked it is within the 4 KiB register page (1071-1079). The x2APIC MSR paths mask theirs with `array_index_nospec()` (684, 1066).

Effect. Architecturally the offset always stays in the page. Speculatively, past both branches, the read loads from the register page plus a 32-bit offset and returns the value to the caller, with no dependent load that would leak it. The write path's register switch ignores unknown offsets.

Reach. Any HVM or PVH guest kernel.

Newer code and earlier reports. Same in r43 and dev-qubes. The tracker's `verify-carbon-p1b.md` checked the architectural bounds and called them safe.

Why code-note. A hardening inconsistency with no leak path.

## X44-0054-01 | xen/arch/x86/hvm/vlapic.c:1725 | the INIT/SIPI tasklet is killed only at vCPU destruction, after the emulation caches are freed

What the code does. `vlapic_ipi()` pauses the sender and queues `init_sipi.tasklet` (vlapic.c:514-517). The tasklet runs `vlapic_init_sipi_one()`, which ends with `hvmemul_cancel()`, and that dereferences the vCPU's emulation cache (vlapic.c:272-334; emulate.c:153-165, 3095-3103). The cache is freed in `hvm_domain_relinquish_resources()` (hvm.c:742-765, emulate.h:120-127), and the tasklet is killed only in `vlapic_destroy()` (vlapic.c:1718-1730).

Why it can't be reached. `domain_kill()` starts with `domain_pause()` (common/domain.c:1319), so after that no vCPU can write the ICR and queue a new tasklet. A tasklet queued earlier raises `SCHEDULE_SOFTIRQ` on its pCPU, and the scheduler runs the idle vCPU, and with it the tasklet, whenever tasklet work is pending (tasklet.c:47-50, sched/core.c:2302). The sender has just been paused, so that happens at once. The caches are freed only at the very end of `domain_relinquish_resources()`, after the preemptible PCI, IOMMU, P2M, paging and memory teardown (x86/domain.c:2482-2609). `domain_kill()` in r44 no longer holds `domain_lock` across that teardown (only `rspin_barrier()` at 1321), so the tasklet's own `domain_lock()` can't make it wait for the teardown. `complete_domain_destroy()` runs after an RCU grace period, which a pCPU running the tasklet hasn't finished. A guest whose vCPUs are all paused has no way to delay the tasklet's pCPU for the length of the teardown.

Note. The order relies on scheduling latency, not on a lock. Killing the `init_sipi` tasklets in `hvm_domain_relinquish_resources()` before freeing the caches would make that explicit, but that is hardening, not a fix for a reachable bug.

Newer code and earlier reports. Same in r43 (apart from FPU bookkeeping in `vlapic_init_sipi_one()`) and dev-qubes. Nothing in the tracker.

Why refuted. The use-after-free needs the tasklet to outlive the whole teardown, and no guest value or action can make it do that.

## X44-0055-01 | xen/arch/x86/hvm/vmx/entry.S:172 | after a failed VM entry, the assembly loops back with %rbx cleared, and a crash ignored during a deferred shutdown lets it reach the NULL dereference

What the code does. When `vmresume` or `vmlaunch` fails, `.Lvmx_vmentry_fail` runs `SAVE_ALL`, which clears `%rbx` (entry.S:172-174, asm_defns.h:245-246). It calls `vmx_vmentry_failure()`, which logs, dumps the VMCS and calls `domain_crash()` (vmcs.c:1836-1850), then jumps to `.Lvmx_process_softirqs`, which calls `do_softirq()` and jumps to `.Lvmx_do_vmentry` (entry.S:184-185, 201-204). There, line 89 reads `VCPU_processor(%rbx)`. Nothing between the failure and line 89 reloads `%rbx` with `GET_CURRENT(bx)`. The code relies on `domain_crash()` pausing the vCPU, so that `do_softirq()` schedules it away and never returns.

The defect. `domain_crash()` does not pause anything when the domain is already shutting down: `domain_shutdown()` returns at once (common/domain.c:1399-1403), before the `SHUTDOWN_crash` case that clears `defer_shutdown` and pauses every vCPU (1409-1417). A vCPU that was waiting for an ioreq when a normal shutdown started was skipped by that shutdown (1413-1414). If the device model then writes an invalid state into that ioreq slot, `wait_for_io()` calls `domain_crash()`, which does nothing, and returns false (ioreq.c:192-196). `vcpu_ioreq_handle_completion()` returns before `vcpu_end_shutdown_deferral()` (221, 227), and `hvm_do_resume()` returns early (hvm.c:533-534), so the vCPU goes on to VM entry unpaused. If its VMCS holds an event that fails the VM-entry checks, the entry fails, the second `domain_crash()` does nothing either, `do_softirq()` returns, and line 89 dereferences `NULL + offsetof(struct vcpu, processor)`.

Reach. A compromised stub domain of any HVM qube on an Intel host, using only device-model calls it is entitled to. It injects an event that fails the VM-entry checks with `XEN_DMOP_inject_event`, whose fields are copied without validation (dm.c:302-323), for example a software interrupt with instruction length 16. `hvm_do_resume()` writes that event into the VMCS once an ioreq completes (hvm.c:539-548). To have it written while the vCPU still waits on a second ioreq, the reviewer uses one `outs` instruction whose source is device-model MMIO and whose destination is a device-model port: completing the MMIO read re-emulates the instruction, which sends the port write and still returns success (emulate.c:440-444), so `hvm_do_resume()` goes on to inject. Any instruction that needs two device-model round trips works the same way, for example a read-modify-write of device-model MMIO: the MMIO completion counts a re-emulation that sends a second ioreq as done, because `hvm_emulate_one_insn()` returns true for every result except `X86EMUL_UNHANDLEABLE` (io.c:53-79). The stub domain then sends `XEN_DMOP_remote_shutdown` with a non-crash reason (dm.c:549-557) while the vCPU waits on the port write, and finally writes an invalid state into that ioreq slot and signals it. AMD hosts are not affected: `vmrun` has no fall-through failure path.

Effect. A fatal page fault in Xen and a host crash, from the stub domain, on release builds. It needs `do_softirq()` to return after the failed entry, which happens when no `SCHEDULE_SOFTIRQ` is pending. When one is, `schedule()` resumes the vCPU on a fresh stack through `vmx_do_resume()`, `vcpu_ioreq_handle_completion()` finds no pending ioreq, ends the deferral and pauses the vCPU for the shutdown (ioreq.c:219-227), and the host survives. With `%rbx` reloaded, the same state would make the vCPU retry the failing VM entry until that happens.

Newer code and earlier reports. The same in r43. In dev-qubes, `SAVE_ALL` became `PUSH_AND_CLEAR_GPRS`, which also clears `%rbx`, and `domain_shutdown()` and `inject_event()` only changed names, so it is still there. The tracker's EXP-U19-05 and the wave's X44-0035-01 cover the missing `XEN_DMOP_inject_event` validation and conclude that on release builds it only crashes the target guest. The tracker's adversarial review w2-2 says the same (`verification/adversarial-review/fourth-pass/w2-2-xen-pv-hvm-emul-result.json:177`). That holds unless the domain is already shutting down with this vCPU deferring; this lead adds that case. No XSA covers it. If a test confirms the chain, EXP-U19-05's tracker rating, which rests on release builds only crashing the target guest, needs re-judging. Its patch, which validates the event fields in `inject_event()`, removes the trigger shown here; reloading `%rbx` after `vmx_vmentry_failure()` and applying a crash to vCPUs that defer a shutdown (V-006-03) remove the host crash itself.

What a test should show. On a nested Intel lab with a release build, a test stub domain runs the sequence above against a throwaway HVM guest. The console should show `Weird HVM iorequest state`, then `VMRESUME error: 0x7` (or `VMLAUNCH`) with a VMCS dump, then a Xen `FATAL PAGE FAULT` whose faulting address equals `offsetof(struct vcpu, processor)`, with RIP in `vmx_asm_vmexit_handler` and RBX zero. With `GET_CURRENT(bx)` after `call vmx_vmentry_failure`, the host should survive. With `domain_shutdown()` applying `SHUTDOWN_crash` to deferring vCPUs even during a shutdown, the vCPU should be paused and never re-enter.

Why needs-lab. Each step checks out in the source, but the chain has many moving parts (the two-stage `outs`, the event written while the vCPU blocks, and no scheduler tick between the wake-up and `do_softirq()`), and a stub-domain-to-Xen crash is worth proving before anyone reports it.

## X44-0056-01 | xen/arch/x86/hvm/vmx/vmcs.c:138 | the runtime `ept` parameter no longer skips PV domains

What the code does. `parse_ept_param_runtime()` loops over all domains and, for each one not skipped, flips `d->arch.hvm.vmx.exec_sp` and calls `p2m_change_entry_type_global()` (vmcs.c:134-155). In r44 the skip test is `paging_mode_shadow(d)` (138), where r43 has `!paging_mode_hap(d)` (r43 vmcs.c:136), so PV domains are no longer skipped.

Effect. For a PV domain, such as the stub domain of any HVM qube, it reads and writes the `hvm` member of the `arch_domain` union and then calls through `p2m->change_entry_type_global`, which is NULL for a PV domain's host P2M (`p2m_initialise()` returns before `ept_p2m_init()`, p2m-basic.c:37-38; call at p2m.c:80-83). That is a call to address 0 in Xen and a host crash, unless the union bytes happen to equal the new setting.

Reach. Only dom0, through a hypfs write to `/params/ept` (for example `exec-sp=1`), which `xsm_hypfs_op(XSM_PRIV)` limits to the control domain, on an Intel host with EPT superpages (vmcs.c:117-119).

Newer code and earlier reports. Unchanged in dev-qubes. The reviewer traces it to commit `dcca45531f`, which replaced `!paging_mode_hap()` with `paging_mode_shadow()`. r43 is not affected. Nothing in the tracker.

Why code-note. A real r44 regression that only dom0 can trigger.

## X44-0056-02 | xen/arch/x86/hvm/vmx/vmcs.c:997 | the nested MSR-bitmap test doesn't mask the low-range MSR number

What the code does. `vmx_msr_is_intercepted()` checks `msr <= 0x1fff` with a branch and then calls `test_bit(msr, ...)`, while the high range is masked with `& 0x1fff` (vmcs.c:993-1005). The only caller with a guest-chosen MSR is the nested VMX exit handler (vvmx.c:2515).

Effect. A speculative bit read past the bitmap. Architecturally bounded.

Reach. Nested VMX only, which Qubes disables and SUPPORT.md calls Experimental.

Newer code and earlier reports. Same in r43 and dev-qubes. Nothing in the tracker.

Why code-note. A hardening gap behind a feature that is off.

## X44-0056-03 | xen/arch/x86/hvm/vmx/vmcs.c:1455 | the guest-list MSR lookup checks against the end of both lists

What the code does. `vmx_find_msr()` searches the guest sublist `[start, start + subend)` but compares the result against `start + total`, which includes the load-only entries after it (vmcs.c:1455-1458). If the MSR is larger than every guest-list entry, the result is the first load-only entry, and it matches if that entry has the same index. `vmx_add_msr()` and `vmx_del_msr()` have the same end bound.

Why it can't be reached. The load-only list holds only `MSR_FLUSH_CMD` (construct_vmcs, vmcs.c:1380-1382, on L1TF-affected CPUs) and `MSR_EFER` (vmx.c:1946-1951, only without the EFER VM-entry control). A guest's RDMSR or WRMSR of either never reaches the VMX fallback that calls `vmx_find_msr()`: `guest_rdmsr()` and `guest_wrmsr()` handle `MSR_FLUSH_CMD` (msr.c:131, 508), and the HVM intercept handles EFER. Xen's own callers use fixed MSRs that are never in both lists (`MSR_SPEC_CTRL` and `MSR_RTIT_CTL`, vmx.c:861, 2677-2678). The extra comparison reads inside the allocated MSR page.

Newer code and earlier reports. Same in r43 and dev-qubes.

Why refuted. A latent bound inconsistency that no caller can turn into a wrong match.

## X44-0057-01 | xen/arch/x86/hvm/vmx/vmcs.c:1764 | PML flushing takes the VMCS lock and then the P2M lock, while enabling PML takes them the other way round

What the code does. `ept_vcpu_flush_pml_buffer()` enters the other vCPU's VMCS (`vmx_vmcs_enter()`: `vcpu_pause()` and its `vmcs_lock`, vmcs.c:866-867) and then, if the PML buffer holds entries, takes `p2m_lock` (p2m-ept.c:1389-1432). `ept_enable_hardware_log_dirty()` takes `p2m_lock` and then, through `ept_enable_pml()` and `vmx_domain_update_eptp()`, enters each vCPU's VMCS (p2m-ept.c:1353-1360, 1323-1339; vmcs.c:1777-1799); `vmx_vcpu_enable_pml()` and the disable path do the same (vmcs.c:1657-1679).

Reach. Both orders run from `hap_track_dirty_vram()`, the flush for an unchanged range and the enable for a new one (hap.c:87-130), and from dom0's log-dirty domctls. A deadlock needs two of these calls for the same domain on two pCPUs at once. The stub domain has a single vCPU (libxl_dm.c:2085), so it can't race itself, and the guest can't make these calls. The second caller would have to be dom0, which Qubes doesn't do for running HVM qubes.

Effect. If raced, two pCPUs spin forever in Xen.

Newer code and earlier reports. Same in r43 and dev-qubes. No XSA, nothing in the tracker.

Why code-note. A real lock-order inversion whose concurrency only dom0 can supply.
