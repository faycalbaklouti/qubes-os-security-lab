VERDICT X44-0011-01: refuted
VERDICT X44-0011-02: needs-lab
VERDICT X44-0011-03: duplicate tracker advisory 85 (advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md)
VERDICT X44-0011-04: code-note
VERDICT X44-0013-01: duplicate XSA-552 (CVE-2026-142569)
VERDICT X44-0013-02: duplicate EXP-U71-ver F01 (proof-for-publish/xen__x86-fred-sysenter-if)
VERDICT X44-0013-03: duplicate EXP-U71-ver F02 (proof-for-publish/xen__x86-fred-pv-ibpb-entry)
VERDICT X44-0014-01: duplicate EXP-U71-ver F01 (same defect as X44-0013-02)
VERDICT X44-0014-02: duplicate EXP-U71-ver F02 (same defect as X44-0013-03)
VERDICT X44-0014-03: duplicate XSA-516 (CVE-2026-79609)
VERDICT X44-0014-04: duplicate EXP-U71-ver N02
VERDICT X44-0016-01: refuted
VERDICT X44-0016-02: refuted
VERDICT X44-0017-01: duplicate XSA-552 (CVE-2026-142569)
VERDICT X44-0017-02: duplicate XEN-KITS-stime2tsc (EXP-U19-ver-02-stime2tsc-saturate-rfc)
VERDICT X44-0018-01: code-note
VERDICT X44-0018-02: duplicate XSA-538 (CVE-2026-119787)
VERDICT X44-0019-01: code-note
VERDICT X44-0019-02: code-note
VERDICT X44-0019-03: code-note
VERDICT X44-0019-04: refuted
VERDICT X44-0020-01: needs-lab

# XV-002B: second-family check of the leads in chunks X44-0011 to X44-0020

Reviewer lanes XF44-0011 to XF44-0020 ran only on Gemini 4 Neon (every assistant message in their transcripts). This lane ran only on Claude Opus 5.5. I read the 22 `## LEAD` header lines and the code, not XV-002's lane dir or its tracker copies.

Code read: `trees/r44` (Xen 4.22.0 with the qubes-vmm-xen `main` queue at 9b0525df4bcc) and `trees/r43` (4.19.6, `release4.3` rel 9) under /srv/lanes/xenwave on aws2. Newer code: QubesOS/xen `dev-qubes` at 119f9b8f47 (22 Nov) in /srv/qubes-lab/repos/xen, and upstream xen.git `master` at its 18 Dec head in the wave setup's bare clone on aws. Line numbers are r44 unless a tree is named. Reach assumes the Qubes defaults in the xenwave README: PVH AppVMs, HVM sys-net and sys-usb with a PV64 Linux stub domain, dummy XSM, PV32 off, shadow paging off.

One packaging fact affects four leads. Of the XSA fixes published after 4.22.0, the r44 queue carries only those for XSA-515 and XSA-523. The fixes for XSA-516 (29 Sep), XSA-537 (10 Nov), XSA-552 (14 Dec) and XSA-538 (15 Dec) are in upstream `master` but not in RELEASE-4.22.0 or the `main` queue, whose newest commit is from 8 Dec. The r43 queue carries 537, 538 and 552 as patches 0511 to 0514.

## X44-0011-01: missing array_index_nospec() in physdev_hvm_map_pirq() (physdev.c:63)

- Code: the function checks `*index` against `NR_HVM_DOMU_IRQS` (physdev.c:48), then indexes `hvm_irq_dpci->girq[*index]` (physdev.c:63) without `array_index_nospec()`. The access is in bounds. Only a speculative read past `girq[]` is possible.
- Reach: only a domain mapping for itself with emulated PIRQs gets there (physdev.c:100-109: `d == current->domain && is_hvm_domain(d) && has_pirq(d)` and `is_hvm_pv_evtchn_domain(d)`). `has_pirq()` tests `X86_EMU_USE_PIRQ` (asm/domain.h:523). libxl leaves it off for new HVM domains (libxl_create.c:365 sets the default to false, libxl_x86.c:12-13 clears the flag) and turns it on only when it restores a saved domain (libxl_create.c:2465). Qubes doesn't restore saved qubes, and neither qubes-core-libvirt nor qubes-core-admin sets `pirq`. PVH domains never have the flag. A stub domain acting for its target takes the path from physdev.c:112 instead.
- Effect: none under Qubes defaults. With PIRQs on, it is a speculative-load hardening gap only.
- Newer code: same in r43 (physdev.c:59), dev-qubes and master (physdev.c:63).

## X44-0011-02: MSI mapping leaks a host IRQ when the chosen pirq is already mapped (physdev.c:126, irq.c)

- Code: `PHYSDEVOP_map_pirq` with type MSI and index -1 reaches `allocate_and_map_msi_pirq()` (physdev.c:124-127). That function allocates a new host IRQ with `create_irq()` (irq.c:3036), which reserves an `irq_desc`, assigns a vector and grants the caller access (irq.c:265-315). `allocate_pirq()` hands back the caller's pirq P unchanged, because the new IRQ has no pirq yet (irq.c:2930, 2967-2974). `map_domain_pirq()` then finds P mapped to a different IRQ and returns 0 without mapping anything (irq.c:2205-2215). The caller frees the IRQ only when `ret` is non-zero (irq.c:3068-3080), so the IRQ stays allocated with no pirq. Nothing frees it later: `destroy_irq()` (irq.c:317) is reached only from unmap and error paths.
- Reach: the check is `XSM_DM_PRIV` (physdev.c:112), and the dummy policy lets a stub domain act on its target. Under Qubes defaults these are the stub domains of sys-net and sys-usb, which own MSI and MSI-X devices. The guest may not need a compromised QEMU to choose P. The stub domain builds QEMU 11.1.3 (qubes-vmm-xen-stubdom-linux `Makefile.vars`; its patches 0006 and 0007 don't change this path). That QEMU treats MSI data with vector 0 as "the pirq is in the address" (hw/i386/xen/xen-hvm.c:90, `xen_is_pirq_msi()`). It then passes that pirq to `xc_physdev_map_pirq_msi()` with index -1 (hw/xen/xen_pt_msi.c, `msi_msix_setup()`). A second MSI-X entry that names the pirq of the first should leak one IRQ, and turning MSI-X off and on repeats it. I read this guest-only path in QEMU's source and have not tested it.
- Effect: each call leaks one host IRQ and its vector until reboot. Enough calls use up the dynamic IRQ range, so other domains can no longer set up MSI.
- Newer code: upstream `master` 3b5ad9efd286 (10 Dec 2026, "x86/irq: Return -EEXIST from map_domain_pirq()") fixes it, and its message says the IRQ leaked here. The fix is not in RELEASE-4.22.0, r44, r43 (irq.c:2189-2195 is the same) or dev-qubes.
- Earlier reports: lab lane XL-003 reproduced the leak in 3 of 3 boots with the stub domain's privilege. 1570 host MSI IRQs were allocated through `PHYSDEVOP_map_pirq` on sys-usb's pirq 20, they stayed allocated after that domain was destroyed, and sys-net then could not map MSI-X. X44-0146-02 (lane XF44-0146) describes the same leak from irq.c.
- What a test should observe: XL-003 already covers the stub-domain path. The guest-only path through QEMU is still open. In sys-usb or sys-net, an MSI-X device would get entry 1's data set to vector 0 and its address destination ID set to entry 0's pirq, and then MSI-X enable would be toggled from config space. In dom0, `xl debug-keys i` should show one more IRQ with a vector and no owning domain after each toggle.

## X44-0011-03: MSI-X descriptor freed while vmsi.c walks the list (physdev.c:161)

- Code: `physdev_unmap_pirq()` calls `unmap_domain_pirq()` under `pcidevs_lock()` and the event lock (physdev.c:159-163). That reaches `msi_free_irq()`, which unlinks the `msi_desc` with `list_del()` and `xfree()`s it (msi.c:564-565). Meanwhile `msixtbl_addr_to_desc()` walks `pdev->msi_list` without either lock (vmsi.c:216).
- Earlier reports: this is the race in tracker advisory 85, which crashed the host from the default sys-net and sys-usb. It was reported to security@xenproject.org on 17 Dec as "x86/vmsi: HVM guest can crash Xen through an MSI-X table race" (ACTIONS.md:1029).

## X44-0011-04: PHYSDEVOP_restore_msi takes pcidevs_lock and looks up the device before the XSM check (physdev.c:570)

- Code: both `PHYSDEVOP_restore_msi` and `_ext` take `pcidevs_lock()` and call `pci_get_pdev()` (physdev.c:561-591). The `XSM_PRIV` check comes later, inside `pci_restore_msi_state()` (msi.c:1344-1348).
- Reach: PV domains only, because `hvm_physdev_op()` returns -ENOSYS for these sub-ops (hvm/hypercall.c:67-103). In Qubes those are the stub domains.
- Defect: the checks run in the wrong order. The caller learns whether a PCI device exists at a host SBDF (-ENODEV against -EPERM), and it can take the global PCI lock briefly. Nothing else changes.
- Newer code: the same in r43 (physdev.c:528-556), dev-qubes (563-591) and master (573-598).

## X44-0013-01: compat_vcpu_op() updates a remote vCPU's time area without pausing it (x86_64/domain.c:111)

- Code: for `VCPUOP_register_vcpu_time_memory_area`, the function accepts any vCPU of the caller's domain (x86_64/domain.c:38). It stores the handle and calls `force_update_vcpu_system_time(v)` for that vCPU without pausing it (x86_64/domain.c:109-111). This races with `map_guest_area()` replacing or removing the same vCPU's area.
- Duplicate: XSA-552 / CVE-2026-142569. Fix 63ff34b475 ("x86/time: pause a remote vCPU when updating it's time area", `master`, 14 Dec) changes exactly these lines, and 0f55dac2b9df restricts the phys-area registrations to the current vCPU. r43 carries both as `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`. r44 (`main`) and dev-qubes do not.
- Reach: any HVM or PVH guest running a vCPU in 32-bit mode. The native `do_vcpu_op()` path (x86/domain.c:1703-1705) has the same race and the same fix.

## X44-0013-02: FRED exit returns to the PV SYSENTER callback with interrupts off (entry-fred.S:53)

- Code: in FRED mode, `entry_from_pv()` clears IF in the SYSENTER frame to imitate legacy SYSENTER (traps.c:2458). `create_bounce_frame()` keeps that IF for the callback context, because it clears only AC, VM, RF, NT and TF (entry.S:621-622). `restore_all_guest()` jumps to `eretu_exit_to_guest()` (entry.S:184) before the two IDT exits set IF again (entry.S:236 and 269). `eretu_exit_to_guest()` doesn't set it either (entry-fred.S:35-54). The IDT SYSENTER entry, by contrast, sets IF again right after PUSHF (entry.S:399). As a result, the PV kernel's SYSENTER callback runs with hardware interrupts disabled.
- Reach: PV guests, which are the stub domains in Qubes, on hosts that use FRED. FRED is on by default only on AMD Zen 6 (traps-setup.c:394-395), and AMD raises #UD for SYSENTER in long mode. Only Intel with `fred=1` remains, and Xen documents that mode as tech preview and not security supported (docs/misc/xen-command-line.pandoc:1259-1268).
- Effect: the pCPU takes no interrupts until the guest next enters Xen. A debug build then hits `ASSERT(regs->eflags & X86_EFLAGS_IF)` (pv/emul-priv-op.c:1382).
- Duplicate: EXP-U71-ver F01 reproduced this in a FRED emulator on staging and 4.22.0. A 300M-cycle spin saw 0 interrupts, and the debug build hit the assertion. It is tracked as tracker only, `bug:low`. The same code is in master and dev-qubes (traps.c:2432).

## X44-0013-03: FRED entry and exit skip the PV speculation controls (entry-fred.S:14)

- Code: `entry_FRED_R3` (entry-fred.S:13-33) runs no `SPEC_CTRL_ENTRY_FROM_PV` and no XPTI CR3 switch. Under FRED, `restore_all_guest` jumps out at entry.S:184, before the XPTI root-table switch (186-224), `SPEC_CTRL_EXIT_TO_PV` (227) and `SPEC_CTRL_COND_VERW` (256 and 271).
- Effect: it depends on which PV actions spec_ctrl.c selects. On AMD, Xen never sets up PV `MSR_SPEC_CTRL` switching, because that is Intel-only (spec_ctrl.c:1966-1972). RSB stuffing is off with SMEP, PV32 off and a full-width RSB (spec_ctrl.c:2089-2094). IBPB on entry is selected only without SRSO_US_NO (spec_ctrl.c:1087-1113). So a default Zen 6 host probably loses nothing, while `spec-ctrl=ibpb-entry` leaves PV guests with no IBPB at all.
- Duplicate: EXP-U71-ver F02 measured 0 `MSR_SPEC_CTRL` and 0 `MSR_PRED_CMD` writes under FRED, on the same binary. It was mailed to security@xenproject.org on 17 Dec, 18:59 UTC (ACTIONS.md:1041).

## X44-0014-01 and X44-0014-02: the FRED jump at entry.S:184

- Both leads describe the same jump as X44-0013-02 (IF not set again on exit) and X44-0013-03 (speculation controls and XPTI skipped), seen from entry.S. Same verdicts.

## X44-0014-03: the XPTI L4 copy reads the guest L4 through the directmap (entry.S:200)

- Code: with XPTI, `restore_all_guest` copies the active L4 into the per-CPU root table, and it reads the L4 through the directmap (entry.S:186-221, `VCPU_cr3 & PADDR_MASK` plus `DIRECTMAP_VIRT_START`). PV guests have a short directmap, so an L4 page above 5 TiB (3.5 TiB with BIGMEM) is read from virtual space the guest controls.
- Duplicate: XSA-516 / CVE-2026-79609, fixed by 288fb61585 (29 Sep 2026). dev-qubes has that fix. RELEASE-4.22.0 doesn't, and neither does the r44 (`main`) or r43 (`release4.3`) queue.
- Reach: PV domains with XPTI on (Meltdown-affected Intel CPUs; in Qubes, the stub domains), on a host whose memory reaches above 5 TiB. No realistic Qubes machine meets that.

## X44-0014-04: create_bounce_frame() copies the 64-bit FRED SS slot to the guest stack (entry.S:573)

- Code: the function stores the whole 64-bit SS slot in the guest's exception frame (entry.S:573-576). Under FRED that slot (`ssx`) carries event metadata in bits 16-63 (cpu-user-regs.h:66-95). `entry_from_pv()` rewrites `ssx` only for SYSCALL and SYSENTER (traps.c:2412 and 2456); exception paths keep the metadata. After the copy, Xen resets the live slot to `FLAT_KERNEL_SS` (entry.S:623), so ERETU isn't affected.
- Effect: the guest sees only its own event's type, vector and instruction length, so the effect stays inside the guest.
- Duplicate: EXP-U71-ver N02 (`bug:low`, recorded only as a lane note).

## X44-0016-01 and X44-0016-02: -ESRCH and -EINVAL from the remote-domain lookup helpers (domain.c:1281, 1298)

- Code: `rcu_lock_remote_domain_by_id()` returns -ESRCH for a missing domain and -EPERM for the caller itself (domain.c:1278-1290). `rcu_lock_live_remote_domain_by_id()` adds -EINVAL for a dying domain (domain.c:1292-1304). By design these helpers make no permission decision; their callers do XSM afterwards.
- Why refuted: Xen doesn't hide domain IDs or liveness from guests. Any guest already learns that a domain exists from `evtchn_bind_interdomain()`, which returns -ESRCH before any check (event_channel.c:395-396), and from similar calls. The one place upstream hides existence is `do_domctl` (a89ca78901, domctl.c:372). The helpers are not wrong, and no memory contents or state of another domain leaks.

## X44-0017-01: map_guest_area() replaces a remote vCPU's area while its time area is updated without a lock (domain.c:1944)

- Code: `map_guest_area()` (domain.c:1848-1963) pauses another vCPU of the same domain while it swaps that vCPU's area. The time-area update for a remote vCPU doesn't pause or lock (x86_64/domain.c:111, x86/domain.c:1703-1705), so it can write to a page that has just been released.
- Duplicate: XSA-552 / CVE-2026-142569. This is the race the message of 63ff34b475 describes. Its fix status is the same as for X44-0013-01.

## X44-0017-02: an unbounded single-shot timeout wraps stime2tsc() (domain.c:2275)

- Code: `VCPUOP_set_singleshot_timer` rejects only timeouts in the past (domain.c:2263-2287). `stime2tsc()` (time.c:1179-1199) shifts and multiplies the delta in `scale_delta()` (time.c:136-151) without an overflow check. `reprogram_timer()` writes the result to `MSR_IA32_TSC_DEADLINE` (apic.c:1220-1224). A timeout about 2^62 ns ahead therefore wraps to a deadline in the past. The timer softirq finds nothing expired and writes the same value again (timer.c:527-537). `do_set_timer_op()` clamps such values (sched/core.c:2044-2076); this path doesn't.
- Reach: every PVH and HVM guest, on hosts whose LAPIC timer uses TSC deadline mode.
- Duplicate: XEN-KITS-stime2tsc showed a host CPU livelock on a release build. It was mailed to security@xenproject.org on 16 Dec (ACTIONS.md:859). The same code is in r43 (domain.c:1951-1973) and master. V-002B-02 is a second entry point to the same overflow.

## X44-0018-01: argument checks before XSM in the lockless domctl sub-ops (domctl.c:399)

- Code: `do_domctl()` returns -EPERM to non-control callers when the domain is missing (domctl.c:372, from upstream a89ca78901, which was meant to stop existence probing). Several lockless sub-ops then validate their arguments before XSM. They are `iomem_permission` (wrap check at 406, XSM at 409) and `memory_mapping` (wrap and `paddr_bits` checks at 435-439, XSM at 441). Two more do the same: `get_device_group` runs `iommu_do_domctl()`, which tests `is_iommu_enabled(d)` first (iommu.c:634-635), and `gsi_permission` in `arch_do_domctl()` resolves the GSI first (x86/domctl.c:302-309).
- Effect: an unprivileged caller can tell existing domains from missing ones (-EINVAL or -EOPNOTSUPP against -EPERM). It can also learn which domains have an IOMMU context (that is, PCI passthrough), the host's `paddr_bits`, and which host GSIs have an IRQ. No memory contents leak, nothing changes state, and domain existence is visible through `evtchn_bind_interdomain()` anyway.

## X44-0018-02: XEN_DOMCTL_memory_mapping has no GFN width check (domctl.c:438)

- Code: the sub-op checks the MFN range against `paddr_bits` but not the GFN width (domctl.c:427-441). In r44, `map_mmio_regions()` then reaches `p2m_pt_set_entry()` on AMD NPT, which has no GFN bound. EPT checks the width itself in `ept_set_entry()`.
- Duplicate: XSA-538 / CVE-2026-119787, fixed by 366ad1900b (`master`, 15 Dec), which adds the bound in `p2m_pt_set_entry()` (p2m-pt.c:596-597 in master). r43 carries it as `0512-xsa538.patch`; r44 and dev-qubes do not.
- Reach: a stub domain for its target (`XSM_DM_PRIV`, with the iomem permissions libxl grants for the passthrough BARs), on AMD.

## X44-0019-01: no hypercall_cancel_continuation() when writing a preempted sub-call's result fails (multicall.c:94)

- Code: a sub-call can be preempted, which sets `hcall_preempted` through `hypercall_create_continuation()` in multicall mode. If writing its `result` back then fails, `do_multicall()` sets `rc = -EFAULT` and stops (multicall.c:94-96) without calling `hypercall_cancel_continuation()`. The path just below does call it (multicall.c:103-106).
- Effect: the dispatcher still sees `hcall_preempted`, so it rewinds RIP (pv/hypercall.c:84-85) or reports the call as preempted (hvm/hypercall.c:195). The guest re-executes the hypercall instruction with rax = -EFAULT and gets -ENOSYS. The caller receives a wrong error code, and the effect stays inside the calling domain.
- Reach: any guest that issues a multicall whose result slot it made read-only. The same code is in r43 and master.

## X44-0019-02: the multicall continuation truncates the remaining count to 32 bits (multicall.c:124)

- Code: `nr_calls` is an `unsigned long` (multicall.c:37) since upstream d2bbb0d455 (June 2024). The continuation still passes `nr_calls - i` with format `i` (multicall.c:124), and `NEXT_ARG()` reads `i` with `va_arg(..., unsigned int)` (x86/hypercall.c:13-24).
- Effect: a guest that passes more than 2^32 entries gets its remaining count truncated after a preemption, so part of its own batch is skipped. The effect stays inside the guest. r43 still has `uint32_t nr_calls`, which matches its format. No other continuation in the tree passes an `unsigned long` with `i` (all `hypercall_create_continuation()` calls checked).

## X44-0019-03: `int rc` truncates the 64-bit result of an iret sub-call (multicall.c:42)

- Code: `rc` is an `int` (multicall.c:42). For `HYPERVISOR_iret` inside a multicall (`mc_exit`), `rc = mcs->call.result` (multicall.c:92) truncates and sign-extends the guest's 64-bit RAX that `do_iret()` returns. The XSA-213 commit (22c096c99d8c) says that value "should be the guest specified value".
- Effect: only the upper half of the guest's own RAX is lost. Reach: PV guests that put iret in a multicall; I know of no such user.

## X44-0019-04: mc_preempt jumps to the continuation even when rc is set (multicall.c:113)

- Code: after the loop, `disp == mc_preempt` goes to the continuation even when `rc` is set (multicall.c:113-114). That would drop the error and re-run the failed entry.
- Why refuted: `mc_preempt` needs a sub-call that leaves the vCPU outside guest kernel mode (pv/hypercall.c:114-117) or at CPL > 0 (hvm/hypercall.c:217). On x86, only `do_iret()` toggles guest mode inside a hypercall (pv/iret.c:75), and iret returns `mc_exit` first. The other caller of `toggle_guest_mode()` is the context-switch path (domain.c:1921). No HVM hypercall changes CPL. So no x86 sub-call can produce `mc_preempt`.

## X44-0020-01: a compat handle near 4 GiB makes the PAE walk index past the PDPT (sched/compat.c:29)

- Code: `compat_poll()` zero-extends the 32-bit ports handle (sched/compat.c:24-34). `do_poll()` allows up to 128 ports (core.c:1458-1459), and `guest_handle_okay()` is always true for HVM. It reads `ports[i]` at handle + 4i with 64-bit arithmetic (core.c:1490-1494). `copy_from_user_hvm()`, `__hvm_copy()`, `hvm_translate_get_page()` and `paging_gva_to_gfn()` pass the address on unchanged (hvm.c:3247-3260 and 3328-3388, p2m.c:1632-1680). For a vCPU in PAE paging mode, `hap_p2m_ga_to_gfn_3_levels()` maps the PDPT's page and adds `cr3 & 0xfe0` (hap/guest_walk.c:76-78). `guest_walk_tables_3_levels()` then reads `top_map[guest_l3_table_offset(va)]` (guest_walk.c:217-224). For 3-level guests that macro is Xen's 9-bit `l3_table_offset()` (guest_pt.h:174), not an index into the 4-entry PDPT (guest_pt.h:90). With ports = 0xFFFFFFFC and nr_ports = 2, `ports[1]` lies at 4 GiB, which gives index 4: the 8 bytes right after the PDPT. If the PDPT sits at page offset 0xfe0, those are the first 8 bytes of the next page in Xen's mapping.
- Reach: any HVM or PVH guest kernel that switches a vCPU to 32-bit PAE paging. No default qube runs that way, but the guest kernel decides.
- Effect: Xen reads 8 bytes outside the guest's own page and uses them as a PDPTE. The result the guest sees (-EFAULT, -EINVAL or success) depends on those bytes.
- Earlier reports: lab lane XL-003 reproduced the read of slot 4, including the read past the PDPT's page, in 3 of 3 boots, but only into a frame the test owned. X44-0066-01 (the macro at guest_pt.h:174), X44-0095-02 and X44-0116-08 are other ways into the same walk, and so is V-002B-04. The same code is in r43 and master.
- What a test should observe: with the PDPT page followed by a frame Xen or another domain owns, the result of reading `ports[1]` should follow that frame's first 8 bytes. For example, it should be -EFAULT when bit 0 is clear and something else when the bytes form a valid PDPTE. The test should also check whether any build or mapping layout turns the read into a fault inside Xen.
