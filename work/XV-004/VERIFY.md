VERDICT X44-0028-01: code-note
VERDICT X44-0028-02: code-note
VERDICT X44-0028-03: code-note
VERDICT X44-0028-04: code-note
VERDICT X44-0028-05: refuted
VERDICT X44-0028-06: code-note
VERDICT X44-0028-07: code-note
VERDICT X44-0030-01: code-note
VERDICT X44-0030-02: needs-lab
VERDICT X44-0030-03: code-note
VERDICT X44-0031-01: duplicate XSA-510 (CVE-2026-79602, upstream 62aff073266b; tracker work/ENTRY-XEN-20261217/reviews.md R17)
VERDICT X44-0031-02: code-note
VERDICT X44-0031-03: duplicate tracker work/XV-PILOT-C/VARIANTS.md V-PILOT-01 (kit work/XK-e2e2/kits/03-gnttab-eperm)
VERDICT X44-0031-04: code-note
VERDICT X44-0031-05: code-note
VERDICT X44-0031-06: code-note
VERDICT X44-0031-07: code-note
VERDICT X44-0032-01: duplicate X44-0031-04
VERDICT X44-0032-02: code-note
VERDICT X44-0032-03: code-note
VERDICT X44-0033-01: code-note
VERDICT X44-0034-01: needs-lab
VERDICT X44-0034-02: code-note
VERDICT X44-0034-03: code-note
VERDICT X44-0034-04: code-note
VERDICT X44-0034-05: duplicate EXP-U4-03 (tracker proofs/xenproject__xen__hpet-isr-race, xen-devel RFC 2026-12/msg00936)
VERDICT X44-0034-06: code-note
VERDICT X44-0035-01: needs-lab
VERDICT X44-0036-01: code-note
VERDICT X44-0036-02: duplicate ENTRY-XEN-20261217 LEAD-01 (tracker work/ENTRY-XEN-20261217/reviews.md R2; live run in ENTRY-XEN-20261217-ver2)
VERDICT X44-0037-01: code-note
VERDICT X44-0037-02: code-note
VERDICT X44-0037-03: code-note
VERDICT X44-0037-04: duplicate EXP-U19-03 (tracker proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening)
VERDICT X44-0037-05: code-note

# XV-004: second review of the leads of XF44-0028 to XF44-0037

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, the model of every assistant message in this lane's transcript). The finder lanes ran on Gemini 4 Neon (`gemini/gemini-4-neon` in every review message of their transcripts), so this is a second model family. I read the code only and ran no test.

Trees: r44 (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 with the qubes-vmm-xen `main` queue) for all line numbers unless marked; r43 (4.19.6 with `release4.3`) and QubesOS/xen `dev-qubes` `119f9b8f47` (newest code, read on the lab host) for comparison.

## What decides reach here

- Xen boots with the Qubes default command line (`qubes-anaconda/qubesos.conf:56`): no `vpmu=`, no `watchdog`. vPMU stays off: `opt_vpmu_enabled` is a static zero set only by the `vpmu=` option (`cpu/vpmu.c:35`, `45-85`), `vpmu_do_msr()` returns 0 for every PMU MSR while the mode is off (`vpmu.c:115-118`, `144-148`), and `do_xenpmu_op()` refuses every op (`vpmu.c:649-650`). `SUPPORT.md:869-884` marks x86 vPMU "not security supported" (XSA-163). The per-domain `XEN_DOMCTL_CDF_vpmu` flag is only checked against `vpmu_is_available`, which nothing sets on x86 (`common/domain.c:803`, `865`).
- The hypervisor is a release build: `CONFIG_DEBUG` is not set, so `ASSERT()` and `ASSERT_UNREACHABLE()` compile to nothing. `CONFIG_SHADOW_PAGING` is not set (`xen/.config:28`), so `PG_SH_enable` is 0 and `paging_mode_shadow()` is always false (`asm/paging.h:30-34`, `69`).
- AppVMs are PVH (no vPIC, vIOAPIC, vHPET or vPIT). HVM qubes such as sys-net and sys-usb have all of them: the Qubes libvirt template sets no `hpet`, so libxl's default applies (`tools/libs/light/libxl_create.c:359`). Their device model runs in a PV stub domain that libxl creates with one vCPU (`libxl_dm.c:2085`) and that has `XSM_DM_PRIV` over its target.
- Rule used below: when only a dom0 or administrator action makes the code run (a boot option, a debug key, S3 or CPU hotplug), a real defect is a code-note. A debug-only assertion that a guest can reach is a code-note too, because Qubes ships the release build.

## X44-0028: Intel vPMU (`cpu/vpmu_intel.c`)

All seven leads are in code that never runs under Qubes defaults (see above). The code is the same in r43 (it uses `is_hvm_vcpu` instead of `is_vmx_vcpu` and keeps the xenoprof ownership calls) and in dev-qubes (only `core2_vpmu_init()` changed, at line 899, to read `boot_cpu_data`).

### X44-0028-01: `core2_vpmu_do_rdmsr()` can succeed without writing the result (695-725)
Callers send fixed MSR ranges to the vPMU: VMX sends `PERFCTR(0..7)`, `EVNTSEL(0..3)`, `FIXED_CTR0..2`, `FIXED_CTR_CTRL..GLOBAL_OVF_CTRL`, `PEBS_ENABLE` and `DS_AREA` (`vmx.c:3508-3516`), PV sends the same counter ranges (`pv/emul-priv-op.c:1012-1027`). When `is_core2_vpmu_msr()` rejects one of them (a counter index at or above `arch_pmc_cnt` or `fixed_pmc_cnt`, `160-206`) or the context allocation fails, the function returns 0 and leaves `*msr_content` as it was. On the VM-exit path the caller starts from 0, so the guest reads 0 instead of getting #GP. On the emulator path the buffer is `msr_val`, a block-scope local in `x86_emulate()` without an initialiser (`x86_emulate/x86_emulate.c:1532`, used at `3869-3872`), so a PV vCPU after `XENPMU_init` could read stale hypervisor stack bytes. Real defect, reachable only with `vpmu=` on.

### X44-0028-02: DS_AREA and PEBS_ENABLE read paths ignore the BTS feature (166-170, 229, 713)
`is_core2_vpmu_msr()` accepts both MSRs whatever `vpmu_features` says, the read handler then does an unchecked `rdmsrl()` of the host register (713), and the VMX read intercept for DS_AREA is cleared on first access (229). The write handler refuses DS_AREA without `XENPMU_FEATURE_INTEL_BTS` (557-559), so without BTS nothing in Xen writes it and the value read is whatever firmware left. The unchecked `rdmsrl()` faults in Xen only on a CPU that lacks the MSR. Real asymmetry, `vpmu=` only.

### X44-0028-03: guest counter values reach `wrmsrl()` unchecked (342-399, 316-324)
For a PV vCPU, `core2_vpmu_load(v, true)` copies the register block from the shared `xenpmu_data` page (414-416) and `core2_vpmu_verify()` checks controls and fixed counters but never the general-purpose counter values. `__core2_vpmu_load()` then writes them with `wrmsrl()` to the full-width alias `MSR_IA32_A_PERFCTR0 + i` when the CPU has full-width writes (316-322). The SDM marks the bits above the counter width reserved for those alias MSRs, so a guest value with high bits set can make the unchecked `wrmsrl()` fault in Xen. Real defect for PV guests (stub domains, dom0) with `vpmu=` on; HVM/PVH cannot use `XENPMU_flush` (`vpmu.c:649`).

### X44-0028-04: the IPC/ARCH event filter is missing from the PV load path (374-382)
`core2_vpmu_do_wrmsr()` applies the `vpmu=ipc` / `vpmu=arch` event allow-list (615-651), but `core2_vpmu_verify()` only checks `ARCH_CTRL_MASK`, so a PV vCPU can load any event selector through its shared page and `XENPMU_flush`. Real gap in a non-default option.

### X44-0028-05: `global_ovf_ctrl_mask` and bit 61 (946-954)
The mask lets guests write bits 62 and 63, the counter bits, and on PMU version 3 and later bit 61. The comment at 950-953 says this is deliberate ("guests should be able to clear all available overflows"), and the SDM defines bit 61 of `IA32_PERF_GLOBAL_OVF_CTRL` as the uncore-overflow clear bit; the code gives no sign that it is reserved on these parts. The version 4 and 5 bits (55, 58-60) stay in the mask, so guests can't set them, and guests see PMU version 3 at most (904-908, `cpuid.c:445-447`). The AnyThread mask loop shifts an `int` (941), but only a CPU reporting more than 8 fixed counters would make that undefined, and no such CPU exists. Under Qubes defaults the code doesn't run either. No defect shown.

### X44-0028-06: `core2_vpmu_do_interrupt()` uses the context without checking it exists (779, 787, 794)
HVM vCPUs get `VPMU_INITIALIZED` at creation but their context only on the first PMU MSR access (873 allocates for PV only). The HVM branch of `vpmu_do_interrupt()` (`vpmu.c:300-322`) calls this function, which dereferences `vpmu->context` when `MSR_CORE_PERF_GLOBAL_STATUS` is non-zero (787) and otherwise does a `__vmread()` that `BUG()`s without a loaded VMCS (794). A non-zero status left by another context's counters on the same pCPU could reach the NULL dereference. Real defect, timing-dependent, `vpmu=` only. The same wave's X44-0027-07 notes the missing allocation check one level up in `vpmu_do_interrupt()`.

### X44-0028-07: `core2_vpmu_dump()` reads the context without the vPMU lock (729-772)
The 'q' debug key reaches it through `vpmu_dump()` (`vpmu.c:634-638`), while a PV vCPU's `XENPMU_finish` frees the context under `vpmu->vpmu_lock` (`vpmu.c:535-556`, `802-813`). The dump takes no lock, so it can read freed memory. Only dom0 can press the debug key, and `vpmu=` must be on. The AMD twin is V-004-01 in VARIANTS.md.

## X44-0030: ASID allocation and `VCPUOP_initialise` for HVM vCPUs

### X44-0030-01: `hvm_asid_init()` restarts the generation counter (`hvm/asid.c:68-72`)
Every CPU bring-up, including S3 resume (`acpi/power.c:301`) and CPU online, resets the per-CPU `core_asid_generation` and `next_asid` to 1. VMX vCPUs are safe because their VMCS is cleared on CPU down and `vmx_do_resume()` flushes the ASID when it reloads it (`vmcs.c:1906`). SVM vCPUs keep `launch_core` (`svm.c:950-957`), and `svm_cpu_down()` only clears EFER.SVME (`svm.c:102-105`), so a vCPU that did not run since the reset keeps its old (generation, ASID) pair. That pair is reused without a TLB flush only if, at that vCPU's first VMRUN on the same pCPU, the counter equals the stored generation exactly. The counter advances on every CR3 switch (`flushtlb.c:122` through `hvm_flush_guest_tlbs()`), so a guest can neither see nor steer that coincidence. If it happened, two vCPUs of different domains would share an ASID in one epoch, which crosses domains. Real latent defect; it is armed only by dom0 actions (S3 entry, CPU online) and needs an unsteerable counter match, so I keep it as a code-note with that effect stated. Same in r43 and dev-qubes (`asid.c` identical, same `launch_core` logic at dev-qubes `svm.c:951-957`). Possible fixes: keep the generation counting upward across `hvm_asid_init()` on a CPU that ran before, or reset `launch_core` for all vCPUs when an SVM CPU goes down.

### X44-0030-02: `VCPUOP_initialise` can enable CR4.PKE without PKRU being context switched (`hvm/domain.c:268-287`)
Any HVM or PVH guest can call `VCPUOP_initialise` for one of its own vCPUs that is not initialised (`common/domain.c:2159-2163`, `arch/x86/domain.c:1638`), and can return an initialised vCPU to that state with an INIT IPI (`vlapic.c:286-300` calls `vcpu_reset()`). `arch_set_info_hvm_guest()` accepts CR4.PKE when the domain's policy has PKU (`hvm.c:1017`) and loads it with `hvm_update_guest_cr(v, 4)` (287). It never does what `hvm_set_cr4()` does for the same bit since XSA-220 (`hvm.c:2535-2554`): add `X86_XCR0_PKRU` to `v->arch.xcr0_accum`. That mask starts at 0 (`xstate.c:573`) and only grows in `handle_xsetbv()` (`xstate.c:1003`). Xen saves and restores the FPU with XCR0 set to `xcr0_accum | XSTATE_FP_SSE` (`i387.c:31-33`, `120-122`), so for that vCPU PKRU is neither saved nor restored. RDPKRU/WRPKRU depend only on CR4.PKE. After a switch the vCPU sees the PKRU value left by whatever context last restored it on that pCPU, which can be a vCPU of another domain. Other vCPUs restore their own PKRU on entry, so the effect is a read of another domain's PKRU, not a change to it. That is the cross-domain leak XSA-220 meant to close, here through a path it did not cover. Reach: any HVM/PVH qube on a PKU-capable CPU (Intel Ice Lake or later client parts, Skylake-SP or later servers, AMD Zen 3 or later). r43 has the same gap (its lazy-FPU paths also key on `xcr0_accum` and `nonlazy_xstate_used`, `i387.c` r43 200-245), and dev-qubes too (`hvm.c:2541` is still the only place, `hvm/domain.c` has no PKRU handling). The earlier review of this function (tracker `work/ENTRY-XEN-20261217/reviews.md` R1) did not look at PKRU, and the tracker's TCB page judges PKRU isolation clean on the strength of `hvm_set_cr4()` alone.

What a test should observe: on a PKU-capable host, a test HVM or PVH guest starts its second vCPU with `VCPUOP_initialise`, CR4.PKE set, and never sets XCR0.PKRU on that vCPU. A second test domain pinned to the same pCPU loads a distinctive PKRU value (WRPKRU) and keeps running. The first guest's vCPU, pinned to that pCPU, should read the second domain's value with RDPKRU after it is scheduled in, and its own WRPKRU value should not survive a deschedule. Control: the same vCPU started with CR4.PKE set by MOV to CR4 (which goes through `hvm_set_cr4()`) should never see the other domain's value.

### X44-0030-03: state written before validation (`hvm/domain.c:199-202`, `250-253`, `268-283`)
`user_regs`, `guest_cr[0,3,4]` and `guest_efer` are stored before the CR4 and EFER checks, so an `-EINVAL` leaves them changed on a vCPU that stays uninitialised. The consequence the lead describes, `put_page()` on a null guest table at the next INIT/SIPI, needs shadow paging, which the Qubes build does not contain (`hvm.c:3971-3976` checks `paging_mode_shadow()`, always false here). With HAP the fields are rewritten by the next successful call or by the INIT/SIPI reset, and the vCPU cannot run before that. Real but minor; the effect stays in the caller's own uninitialised vCPU.

## X44-0031: `hvm/emulate.c` lines 1-1473

### X44-0031-01: `hvmemul_do_io()` `BUG()`s on `X86EMUL_RETRY` (308-453)
This is XSA-510 / CVE-2026-79602, fixed upstream by `62aff073266b` (add `case X86EMUL_RETRY:`) and on stable-4.19 by `aabdb184bb`. dev-qubes has the fix at line 311; r44 and r43 do not, and neither qubes-vmm-xen queue carries it (the only XSA patch file in `main` is `0500-xsa515.patch`). Already recorded: tracker `work/ENTRY-XEN-20261217/reviews.md` R17 and EXP-U24's xsa-table row 510 (Qubes' XSA tracker lists it as DoS only). The same wave's X44-0039-03 reaches it from `g2m_portio_read/write()`.

### X44-0031-02: backward string I/O counts and pins the wrong neighbour page (548-570)
With DF set, the count is `((page_off + size - 1) & ~PAGE_MASK) / size`. That is 0 both when the first element crosses the top of the page and when `page_off` is 0. The code then pins `ram_gmfn - 1` and does one repetition. In the first case the element actually spans `ram_gmfn` and `ram_gmfn + 1`, so the page it touches is never pinned or type-checked while an unrelated one is; in the second case the element fits in `ram_gmfn` and the extra pin is pointless. (`hvmemul_linear_to_phys()` does the straddling element forwards, `880-895`, so the two pages are known to be contiguous upwards.) The internal handlers copy through `hvm_copy_*_guest_phys()`, which checks the p2m type again, and the device model maps guest pages itself, so the unchecked page gives no access to anything else. The guest's own instruction can fail spuriously, or crash its own domain when the pinned neighbour is emulated MMIO (`513-518`). Real defect, effect in the calling guest. Same in r43 and dev-qubes. XV-PILOT-C's V-PILOT-01 notes that the second page is not type-checked, but not that it is the wrong page.

### X44-0031-03: `-EPERM` from `check_get_page_from_gfn()` hits `ASSERT_UNREACHABLE()` (496-510)
Already recorded as V-PILOT-01 (tracker `work/XV-PILOT-C/VARIANTS.md`), itself a duplicate of the held `-EPERM` kit `work/XK-e2e2/kits/03-gnttab-eperm`. For the record: the `-EPERM` case came with XSA-378 (`753cb68e65`, 2021, `memory.c:2106-2113`), after this switch and its twin in `get_paged_frame()` (`grant_table.c:505-519`, tracker item `11327-09`) were written. Debug-only assertion; release returns `X86EMUL_UNHANDLEABLE`.

### X44-0031-04: CLZERO with EFLAGS.DF set runs backwards (`x86_emulate/0f01.c:220-255`, `emulate.c:987-1001`)
CLZERO's emulation calls `ops->rep_stos()` for 8 elements of 8 bytes at the aligned base and never looks at DF. `hvmemul_virtual_to_linear()` treats any `reps > 1` with DF set as a backwards string operation: it asserts that the offset is at least `(reps - 1) * bytes` (993, true only for string instructions, which clip their counts) and checks the range below the base. `hvmemul_rep_stos()` then stores downwards, so the guest's own bytes `[base - 56, base + 8)` are zeroed instead of the cache line. A base below 56 trips the assertion in a debug build. Real defect; release effect is wrong zeroing of the calling guest's own memory or emulated MMIO, with page-table permissions still applied. Same in r43 and dev-qubes. The same wave's X44-0072-01 reports the same root cause from `0f01.c`.

### X44-0031-05: the MMIO cache is keyed by start address and direction only (1056-1060, 1075-1083)
One instruction that reads the same linear address twice with different sizes (for example a selector pop from a stack placed on an MMIO page, followed by the descriptor read at the same address) finds the first, shorter entry. Debug builds stop at `ASSERT((offset + chunk) <= cache->size)` (1077). Release builds copy the requested chunk from the cache buffer, which stays inside `cache->space` (checked at 1049) and holds only this vCPU's earlier MMIO data or zeroes, so the guest gets wrong data for its own access. A PTE change by another vCPU between replays can hit the `offset < cache->skip` assertion (1058), which release turns into `X86EMUL_UNHANDLEABLE`. Real, guest-local.

### X44-0031-06: the MMIO-cache guard in `linear_read()`/`linear_write()` wraps at 2^64 (1296-1298, 1355-1359)
`addr + bytes` and `start + cache->skip` / `start + cache->size` are unsigned sums. For an access split at the top of the 64-bit space they wrap, so the guard can send the replayed RAM part to `hvm_copy_*_guest_linear()` although it was handled as MMIO before, or the reverse. The worst result is an inconsistent replay of the guest's own instruction, which ends in a crash of that guest when a completed ioreq no longer matches (`hvmemul_do_io()`). Real, guest-local. Comparing offsets from `start` instead of absolute addresses would avoid the wrap.

### X44-0031-07: no 32-bit truncation after a page step (910, 1276-1278, 1347-1349)
With a 32-bit address size under 4-level paging (compatibility mode), stepping across `0xffffffff` gives `0x100000000` instead of wrapping to 0, and stepping down from 0 gives `0xfffffffffffff000`. `hvmemul_map_linear_addr()` and `hvmemul_virtual_to_linear()` truncate (714-715, 999-1000); these three sites do not. The walk uses the guest's own page tables with the access's own PFEC, so supervisor-only mappings stay protected. The guest's emulated access can differ from hardware. Real, guest-local.

## X44-0032: `hvm/emulate.c` lines 1474-2946

### X44-0032-01: `hvmemul_rep_stos()` honours DF for CLZERO (2114-2239)
Same root cause and same effect as X44-0031-04, seen from the callee.

### X44-0032-02: `hvmemul_read_cr()` indexes `guest_cr[]` without `array_access_nospec()` (2311-2318)
The `switch` keeps the architectural index to 0, 2, 3 or 4. The direct MOV-from-CR path guards the same array with `array_access_nospec()` (`hvm.c:2237`); the emulator path does not. Under misprediction, an index up to 15 lands in the same vCPU's `guest_efer`, `hw_cr[]` and the start of `struct vlapic` (`asm/hvm/vcpu.h:109-122`), and the loaded value is only stored, with no dependent load in the window. Hardening gap against the project's own practice; no disclosure gadget shown. The same wave's X44-0087-04 is the PV counterpart.

### X44-0032-03: `hvmemul_cache_op()` drops a pending exception (2465-2470, 2510)
For CLFLUSH, CLFLUSHOPT and CLWB, a failed `hvmemul_virtual_to_linear()` raises #GP or #SS with `x86_emul_hw_exception()` and returns `X86EMUL_EXCEPTION`. This function breaks out of the switch and returns `X86EMUL_OKAY` with `event_pending` still set. `hvmemul_tlb_op()` shows the intended pattern: it squashes the INVLPG case on purpose and clears the event with `x86_emul_reset_event()` (2637-2649). A debug build trips `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` (`x86_emulate.c:8692`); a release build completes the instruction without the fault the CPU would raise. Only domains with `cache_flush_permitted()` (`asm/iocap.h:22-23`, the driver domains) get this far. Real; the release effect is a missing fault for the guest's own instruction.

## X44-0033: `hvm/emulate.c` lines 2947-3195

### X44-0033-01: `hvmemul_write_cache()` overwrites an existing entry (3166-3171)
A read of more than 8 bytes is split into chunks. `hvmemul_read_cache()` gives up on the first chunk it misses (3123-3133), so `__hvm_copy()` reads all bytes fresh from memory and writes them back through `hvmemul_write_cache()`, which replaces any chunk already cached (for example a page-table entry cached during the walk of the same instruction). If another vCPU changed that memory in between, a replay of the instruction after an ioreq sees the new value instead of the one used in the first pass. The cache exists to make replays consistent, so this is a real defect. The effect is an inconsistent emulation of the guest's own instruction, at worst a crash of that guest.

## X44-0034: `hvm/hpet.c`

### X44-0034-01: lock-order inversion between `vhpet.lock` and `irq_lock`
Path A, from an HPET status write: `hpet_write()` takes `write_lock(&h->lock)` (369) and, while holding it, `hvm_ioapic_deassert()` (431) takes `spin_lock(&d->arch.hvm.irq_lock)` (`irq.c:69`). Path B, from a vIOAPIC write of redirection entry 0: `vioapic_write_redirent()` takes `irq_lock` (`vioapic.c:233`) and, still holding it, calls `vlapic_adjust_i8259_target()` (`vioapic.c:256-259`). That function calls `pt_adjust_global_vcpu_target()` whenever the PIC target vCPU changes (`vlapic.c:1327-1330`), and `pt_adjust_global_vcpu_target()` takes `write_lock(&pl_time->vhpet.lock)` (`vpt.c:632`), the same lock as path A. Both paths are Xen-internal emulation that any 2-vCPU HVM guest drives with plain MMIO writes. Path A needs a level-triggered HPET timer that has fired; path B needs RTE 0 with ExtINT delivery whose destination alternates between two vCPUs, so that the target changes on each write. If the two overlap, each pCPU spins forever on the lock the other holds: two physical CPUs hang inside Xen. That is a host denial of service from an HVM qube with default emulation (sys-net, sys-usb or any HVM qube). The vRTC has the same inversion, because `rtc_update_irq()` takes `irq_lock` under the RTC lock (`rtc.c:62-79`, called at 242, 466 and 553) while path B takes the vRTC lock at `vpt.c:628`. The same wave's X44-0050-02 and X44-0064-04 report this inversion from the vIOAPIC and vPT side. I found no earlier record or upstream fix: dev-qubes still has `hpet.c:433`, `vioapic.c:259` and `vpt.c:637` unchanged.

What a test should observe: a 2-vCPU HVM test guest with the default vHPET and vIOAPIC runs two loops. vCPU 0 arms a level-triggered HPET timer routed to a non-legacy GSI (for example 20), lets it fire and clears it with an `HPET_STATUS` write. vCPU 1 rewrites the low word of vIOAPIC RTE 0 with ExtINT delivery, unmasked, alternating the destination between the two vCPUs' APIC IDs. On an affected build both vCPUs stop making progress and never resume. `xl debug-keys d` should show one pCPU in the `irq_lock` spin under `hvm_ioapic_deassert()` / `hpet_write()`, and another in the `vhpet.lock` write-lock spin under `pt_adjust_global_vcpu_target()` / `vlapic_adjust_i8259_target()` / `vioapic_write_redirent()`. Replacing loop 0 with RTC register B writes that raise the RTC interrupt should give the same picture with the vRTC lock.

### X44-0034-02: `pt_update_irq()` reads `->source` after dropping the lock (`vpt.c:358-364`)
`irq` and `level` are taken under `pt_vcpu_lock`, but `earliest_pt->source` is read after the unlock. `hpet_set_timer()` rewrites `source` (`hpet.c:287`) right after `destroy_periodic_time()` (280) has taken and released that lock, so a narrow race can run the `PTSRC_isa` branch with an I/O APIC route of 20-23. The helpers stay in bounds for such values: `isa_irq.i` is a 64-bit word (`public/arch-x86/hvm/save.h:431-434`), the vPIC index is `!!(irq & 8)` (`vpic.c:515`), and the GSI count array has `nr_gsis` entries. The effect is wrong interrupt counts and a spurious PIC line in the guest's own interrupt state; debug builds stop at `ASSERT(isa_irq < NR_ISA_IRQS)` (`irq.c:212`, `234`). Real, guest-local. The same wave's X44-0064-06 reports the same read.

### X44-0034-03: legacy routing with a level-triggered timer hits `ASSERT_UNREACHABLE()` (`hpet.c:281-316`, `vpt.c:493-501`)
With `HPET_CFG_LEGACY` set, timers 0 and 1 get `PTSRC_isa`, but the level bit stays as the guest wrote it, and `create_periodic_time()` refuses a level-triggered ISA timer by asserting and returning before it arms anything. A debug build stops; a release build leaves that guest's timer silently disarmed (the earlier `destroy_periodic_time()` already ran, and nothing is left half-set). Real, guest-local; a single-vCPU guest reaches it deterministically in debug builds.

### X44-0034-04: the status write deasserts the current route, not the asserted one (`hpet.c:428-431`)
The GSI is asserted with the route at fire time and deasserted with `timer_int_route(h, i)` at status-clear time. The route can change in between, freely in legacy mode where `timer_int_route_valid()` accepts any value (`hpet.c:59-61`, `329-334`). That leaves one GSI count raised and lowers another. All counts are the guest's own and bounded by `nr_gsis` (`irq.c:63`); the PCI link path compensates for route changes, this one does not. Real, guest-local.

### X44-0034-05: re-armed level timer and `hpet_timer_fired()` (213-222)
Our own earlier finding EXP-U4-03 (proof `xenproject__xen__hpet-isr-race`, RFC sent to xen-devel as 2026-12/msg00936); debug-only assertion, verified live there. Upstream `ad987b59ba` (generation numbers in `pt_update_irq()`) fixes a different race in the same code.

### X44-0034-06: the status bit index has no `array_index_nospec()` (`hpet.c:424-433`)
`i` comes from the lowest set bit of the written value and is limited only by the branch at 425. The other HPET register indexes were hardened by `73e1fb1aec`. Under misprediction, `i` up to 63 is used for `__test_and_clear_bit()` on `isr`, which is a 64-bit word and stays in bounds, and for reads of `h->hpet.timers[i].config` beyond the array. The only value derived from that read is a GSI number used, after a spinlock, as an index into the 48-byte `gsi_assert_count[]`, which cannot encode useful information. Hardening gap against the project's own practice; no disclosure gadget shown.

## X44-0035: `hvm/hvm.c` lines 1-1486

### X44-0035-01: `XEN_DMOP_inject_event` values reach event injection unchecked (`dm.c:302-323`, `hvm.c:539-548`)
`inject_event()` checks only the vCPU id and stores type, vector, error code, `insn_len` and `cr2` as given; `hvm_do_resume()` injects them. The missing validation is already recorded as EXP-U19-05 (tracker proof `xenproject__xen__hvm-s3-vioapic-dmop-hardening`, tracker-only). That record concludes that a release build only crashes the target domain. A worse release-build path exists on Intel. For software interrupts and exceptions, `vmx_inject_event()` writes the device model's `insn_len` into `VM_ENTRY_INSTRUCTION_LEN` unchanged (`vmx.c:2127-2128`). When the target vCPU is in 32-bit protected mode and its IDT has a task gate at the injected vector, delivery causes a task-switch VM exit. For a vectored event of type above 3, that exit calls `get_instruction_length()` (`vmx.c:4559-4562`), and `get_instruction_length()` has `BUG_ON((len < 1) || (len > MAX_INST_LEN))` (`vmx.c:3209`), which is active in release builds. Whether the CPU accepts a zero instruction length at VM entry (IA32_VMX_MISC bit 30) and then reports it in the exit field is hardware behaviour that only a test can settle. If it does, the stub domain of any HVM qube can stop Xen. A stub domain can write its target's memory, so it can also place the task gate itself while the guest runs 32-bit code. The same wave's X44-0060-01 describes this chain from `vmx.c`. The held EXP-U19-05 fix checks type, vector and error code but never `insn_len`, so it would not close this path. dev-qubes has the same code (`dm.c` only renames `cr2` to `data`; `vmx.c:2128`, `3209`, `4557` unchanged). SVM computes the task-switch length differently and has no such assertion (`svm.c:2784-2814`).

What a test should observe: on an Intel host whose IA32_VMX_MISC reports bit 30, a test device model (a stub domain, or dom0 acting as one) issues `XEN_DMOP_inject_event` for a test HVM vCPU that runs 32-bit protected-mode code with a task gate at vector N in its IDT: type software interrupt, vector N, `insn_len` 0. On an affected build the task switch reaches `get_instruction_length()` and Xen stops with "Xen BUG at vmx.c:3209" in a release build. On a CPU without bit 30 the VM entry fails instead and only the test guest is crashed (`vmx_vmentry_failure()`). Control: the same injection with `insn_len` 2 completes the task switch normally.

## X44-0036: `hvm/hvm.c` lines 1487-2977

### X44-0036-01: CR0.CD and NW handling in `hvm_set_cr0()` (2284-2394)
Three separate points. (1) The guest's CD bit reaches the hardware CR0 by design; it changes the caching of the guest's own accesses only. (2) The architecturally invalid CD=0 with NW=1 is not refused with #GP. On SVM, VMRUN's consistency check then fails and Xen crashes that domain (`svm.c:2616-2620`); on VMX the value is loaded. Either way the effect stays in the guest. (3) For domains with passthrough, `vmx_handle_cd()` runs `wbinvd()` on the local CPU whenever CD is set (`vmx.c:1512`), even with a snooping IOMMU, while the WBINVD intercept skips the flush in that case (`vmx.c:3865`). That lets a driver domain flush caches by toggling CD, a performance effect on other domains with no state change; it may be intended for CD emulation. Real but minor (point 2 is the clear defect), effect in the guest apart from cache interference.

### X44-0036-02: unbounded `cmpxchg` loop in `task_switch_load_seg()` (2896-2951)
Already ENTRY-XEN-20261217 LEAD-01 (tracker `work/ENTRY-XEN-20261217/reviews.md` R2), live-tested on bare-metal Intel and AMD in ENTRY-XEN-20261217-ver2 and kept as a code note.

## X44-0037: `hvm/hvm.c` lines 2978-4456

### X44-0037-01: wrong `array_index_nospec()` bound for the fixed-range MTRRs (3595-3605)
`fixed_range_base` is a `uint64_t` view of the 88-byte `fixed_ranges[]` array, so it has 11 elements (`NUM_FIXED_MSR`), but both reads bound the index with `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)`, which is 88 (`asm/mtrr.h:32-36`). The case labels keep the architectural index at 1-2 and 3-10. Under misprediction the index can reach 87, up to 696 bytes into the vCPU's own structure, and the value is only stored into `*msr_content`. Real (the bound is simply wrong), no disclosure gadget shown; dev-qubes is unchanged (`hvm.c:3597`, `3604`).

### X44-0037-02: the MTRR write path has no `array_index_nospec()` (3724-3750, `mtrr.c:412-450`)
The read path bounds its indexes; `hvm_msr_write_intercept()`, `mtrr_fix_range_msr_set()` and `mtrr_var_range_msr_set()` do not. The variable-range array has `MTRR_VCNT` (8) pairs for guests (`mtrr.c:108-123`), while the case range allows up to `MTRR_VCNT_MAX` pairs, so under misprediction the loads and the compare against the written value can run past the allocation. No disclosure gadget shown; hardening gap. The same wave's X44-0041-02 reports the same sites.

### X44-0037-03: `hvm_latch_shinfo_size()` can shrink the 2-level port limit at run time (3927-3952)
A guest switching between 64-bit and 32-bit execution and then calling `HVM_PARAM_CALLBACK_IRQ` or the hypercall-page MSR changes `has_32bit_shinfo`, and with it `BITS_PER_EVTCHN_WORD` and the 2-level limit from 4096 to 1024 ports. Since XSA-342 (`62bcdc4edbf6`) the limit is computed on each use, so new operations on ports above it fail. Ports already bound keep receiving events through `evtchn_2l_set_pending()` and `evtchn_2l_unmask()`, which have no limit check (`event_2l.c:19-68`) and set bits past the 32-bit arrays. Those bits land inside the guest's own shared-info page and `vcpu_info`. `evtchn_2l_is_pending()` and `evtchn_2l_is_masked()` assert `port < max_ports` (76, 87), which a debug build trips. Real, guest-local, with a debug-only assertion. The same wave's X44-0101-02 reports the same code.

### X44-0037-04: `hvm_s3_resume()` runs without the domain lock (4040-4086)
Already EXP-U19-03 (tracker proof `xenproject__xen__hvm-s3-vioapic-dmop-hardening`). For the record: the guest itself gets `-EPERM` for `HVM_PARAM_ACPI_S_STATE` (4176-4181), and the stub domain has one vCPU, so the two calls cannot overlap unless dom0 makes one of them.

### X44-0037-05: `HVM_PARAM_NR_IOREQ_SERVER_PAGES` can be written again with the same value (4195-4203, 4301-4313)
The write-once check accepts a repeat of the current value, and the handler then sets the free bits again (`ioreq_gfn.mask`), including bits of gfns that ioreq servers already use. A later server can then be handed a gfn that another server also uses (`hvm/ioreq.c:74-90`). `IOREQ_SERVER_PFN` can only be rewritten with its current value, so the base cannot move. Only the device model can do this, the page references stay balanced per server, and the confusion stays between that device model and its own target; Qubes' QEMU maps ioreq pages as resources and does not use these gfns. Real, code-note. Tracker records nearby: qubes-issues#11325 and EXP-U19 cover other legacy-gfn paths, not this one.
