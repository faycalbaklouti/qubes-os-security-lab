# XEN-WAVE-TRIAGE-B3-20261221: triage of four lab-reproduced Xen leads

I judged four leads from the Xen per-file review that the lab lanes XL-004 and XL-009 reproduced. I read each lead, the verifier verdicts and the lab verdict lines, then the code in r44, r43 and today's upstream branches.

One lead is a security issue under Xen's own policy. X44-0075-01 lets the kernel of any PV guest crash the host, and it goes to the Xen security team and to the Qubes OS team. The other three are ordinary bugs and become tracker notes. X44-0322-01 and V-009-02 share one root cause and get one note. X44-0078-03 gets its own note.

| Lead | Verdict | kind:priority (Qubes) | Xen security policy | Route |
|---|---|---|---|---|
| X44-0075-01 | agree | bug:low | yes | xen-security + qubes-issue, mail first |
| X44-0322-01 | agree | bug:low | no | tracker-note, one note with V-009-02 |
| V-009-02 | agree | bug:low | no | tracker-note, merged into the X44-0322-01 note |
| X44-0078-03 | agree | bug:low | no | tracker-note |

None is a duplicate of an earlier report, ours or anyone else's. All four are in upstream code: no Qubes patch touches the affected lines in either tree.

## How I checked

- Trees on aws2: r44 (Xen 4.22.0 plus qubes-vmm-xen main 9b0525df4bcc) and r43 (Xen 4.19.6 plus release4.3 60777e871b5a, rel 9), under /srv/lanes/xenwave/trees. For every affected file I diffed both trees against the plain release tag. In r44 only amd.c differs, in the Zenbleed helper of patch 0500 (XSA-515). In r43, amd.c differs in the same place, ro-page-fault.c only in the read-only MMIO part of patch 0301, and hvm/emulate.c in one line of the same patch.
- Upstream: a blobless clone of xenbits xen.git in my scratch folder, fetched at 10:45 UTC on 21 Dec. Heads: staging and master 4d908c5ec815 (18 Dec), stable-4.22 59e7e3917930 (15 Dec, contains RELEASE-4.22.1), stable-4.19 f671f965a517 (15 Dec). I read every cited function on these heads and listed every commit since 4.22.0 and 4.19.6 that touches the affected files. For the review answers I cloned again at 11:45 UTC. Staging had moved to 28bd01fa26a3, four commits in gdbsx, irq, setup, event_channel, passthrough and XSM code, none in a cited file. The stable heads were unchanged.
- Xen's own guide for AI assistants, AGENTS.md on staging, section 5.1, decides the Xen-policy column. It lists three steps: who can trigger it, whether the feature is security supported, and what the effect is. It says that a defect needing the control domain, a stub domain's privileges over its target, or a debug option is an ordinary public bug.
- Records: the four leads in XF44-0075, XF44-0078 and XF44-0322, the verdicts in XV-008, XV-009 and XV-009B, XV-008S (Claude Opus 5.5 only; I read its draft first and its final VERIFY.md for the review answers), XV-029, and the verdict lines, versions, KSM state and log lists in XL-004/LAB.md and XL-009/LAB.md. I did not read the raw logs or the lab scripts.
- Model families of the inputs: XV-008 (second attempt), XV-008S, XV-009B and XV-029 ran on Claude Opus 5.5. XV-009's verdicts came from Gemini 4 Neon, after Claude Opus 5.5 stopped at its first lead. Both lab lanes, XL-004 (attempts 3 and 4) and XL-009, ran on Gemini 4 Neon, so their LAB.md texts are Gemini's. I used only their verdict lines, versions and quoted console lines, and checked every code claim myself.

## X44-0075-01: an x87 store to a PV guest's own page table makes Xen call a NULL hook

### Verdict: agree

The defect is in the code as the finder describes it, and the lab showed the effect on both trees.

- The `get_fpu()` macro stores the requested type in the caller's `fpu_type` before it calls `x86emul_get_fpu()` (r44 x86_emulate/private.h:766-770). In fpu.c, `fpu_type` is an alias of `x86_emulate()`'s own local variable (fpu.c:86).
- `x86emul_get_fpu()` fails at once when the ops table has no `get_fpu` hook (x86_emulate.c:353). Its check for a missing `put_fpu` hook, `fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu)`, runs only after the `get_fpu` hook has succeeded (x86_emulate.c:390).
- The failure leaves `x86emul_fpu()` (fpu.c:481-483) and goes through `dispatch_from_helper` to `done:`, which calls `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, ...)` (x86_emulate.c:8371-8372).
- In `put_fpu()` (x86_emulate.c:428-497), `insn_bytes` is still 0 because no stub was built, and `state->fpu_ctrl` is still false because every x87 case calls `get_fpu()` before anything sets it. So the second branch runs, and it calls `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` without checking the pointer (493). Only the third branch checks it (495-496).
- `ptwr_emulate_ops` (pv/ro-page-fault.c:259-265) has neither FPU hook. Its validate hook `pv_emul_is_mem_write()` (18-23) accepts x87 stores through `x86_insn_is_mem_write()` (util.c:117, x87 cases at 194-238): FST, FSTP, FIST, FISTP and FISTTP to memory, FSTP m80fp, FNSTENV, FNSTCW, FNSAVE, FNSTSW m16 and FBSTP.
- The path runs for a write fault from PV guest kernel mode on a present read-only mapping when the writable-pagetables assist is on (traps.c:1707-1722). It then needs the target page to be one of the guest's own L1 page tables (ro-page-fault.c:278-287). A PV64 guest can turn the assist on itself, because `PV64_VM_ASSIST_MASK` includes it (include/asm/domain.h:782, 790).
- I found no guard that stops this. PVH and HVM guests normally emulate with `hvm_emulate_ops` or `hvm_emulate_ops_no_write`, which have both FPU hooks (r44 hvm/emulate.c:2721-2722 and 2859-2860, r43 2731-2732 and 2758-2759), so they aren't exposed this way. The exceptions are the shadow-paging table and, on 4.19 only, `hvm_emulate_one_mmio()` (see Where it applies).

The regression dates from commit abf5fb62f7 ("x86/HVM: eliminate custom #MF/#XM handling", 22 Mar 2018, first released in 4.11.0). Before it, `_get_fpu()` recorded the type only after the hook had succeeded and after the `put_fpu` check, still before the CR0 checks (`fic->type = type`). The commit moved the assignment into the macro, in front of the call.

XV-008 (Claude Opus 5.5) reached the same reading and asked for a lab test. XV-008S (Claude Opus 5.5 only) finished at 11:17 UTC with the same reading and the verdict needs-lab, and XL-009 is that test. Both verifier records and my own reading stop short of the no-SMEP case, and so does the lab.

### Is it new

- Upstream code is unchanged on staging (28bd01fa26a3: private.h:747-751; x86_emulate.c:397, 434, put_fpu() at 472 with the call at 537, done: call at 8396), stable-4.22 (766-770; 356, 393, 431, 496, 8387) and stable-4.19 (751-755; 351, 388, 426, 491, 8459). The ptwr ops table is unchanged on all three (ro-page-fault.c:258-264 on staging).
- The commits since 4.22.0 to these files don't touch this path. XSA-551 (2bd1a40c2a, 11 Dec) fixed addr_size and policy setup in `pv_ro_page_fault()`, not the FPU hooks. The FEMMS and VCVTPS2PH `get_fpu()` fixes (867580e850, 6cae305818) are other instructions.
- xsa-history.tsv lists XSA-469 for fpu.c and XSA-470 for private.h, both other defects. The public XSA list (xenbits xsa.json, read 21 Dec: 550 entries up to XSA-552 of 15 Dec) has nothing on this path.
- xen-devel: I scanned the thread indexes from January 2022 to December 2026. Three patches come close, and none changes this path. "x86emul: correct put_fpu()'s segment selector handling" (January 2025) is about the selector fields. "x86emul: use latched XCR0 in x86emul_get_fpu()" (August and November 2026) keeps the assignment in the macro. "x86emul: fix FPU stores raising unmasked #P" (December 2026, not committed) adds an #MF check before `get_fpu()` and leaves the NULL call in place.
- Ours: no tracker advisory, ACTIONS.md entry, RECHECK item or JUDGE-QUEUE item covers it. Our closed QubesOS/qubes-issues#11327 lists two other emulator defects, VCVTPS2PH without `get_fpu()` (fixed by XSA-542) and the PV software-interrupt addr_size bug (fixed by XSA-551).
- QubesOS/qubes-issues: searches for `put_fpu`, `get_fpu`, `ptwr_emulate_ops` and `ro-page-fault` found only #11327 and unrelated crash logs.
- Two earlier records of ours are wrong in the light of this lead and need a correction in the tracker: work/EXP-U4/covered-clean.md:28 lists `ptwr_emulate_ops` among the ops tables audited clean for NULL hooks, and XV-009 VERIFY.md:47 says that PV64 callers cannot reach `x86emul_fpu()`.

### Where it applies

- r43: the same code (private.h:751-755; x86_emulate.c:351, 388, put_fpu() 426-495 with the call at 491, x86emul_fpu() dispatch at 2068, done: 8456-8457; ro-page-fault.c:258-264, 286; traps.c:1562-1577). The lab reproduced it there too.
- Qubes patch or upstream: upstream code. No Qubes patch touches these lines in either tree.
- Related paths from XV-008 VARIANTS.md, by source review only: the shadow-paging emulator's ops table also lacks the FPU hooks (V-008-02). So in builds with shadow paging, the upstream default, an HVM guest's x87 store to a shadowed page-table page would reach the same call. Qubes builds without shadow paging. The two PV read-only MMIO ops tables lack them too (V-008-03), but only the hardware domain reaches those. On 4.19 only, `hvm_emulate_one_mmio()` has two more tables without FPU hooks or `read_segment` (V-008-01, r43 hvm/emulate.c:2872-2919). A PVH hardware domain reaches it by design, and an HVM domU only when Xen's XHCI debug console runs with `share=yes`, which Xen doesn't security-support and Qubes doesn't use by default. Xen 4.22 sends those writes to an MMIO handler under `hvm_emulate_ops`. The fact sheet lists all three for the security team, marked untested.

### Security grounds

- Attacker and what they control: the kernel of a PV guest, which controls its own instructions, page tables and vm_assist settings. In a default Qubes installation the PV domains are dom0, which is trusted, and the stub domains that run QEMU for each HVM qube, such as sys-net and sys-usb (libxl creates stub domains as PV: libxl_dm.c:2070 and 2082 on r44, 2314 and 2326 on r43). QEMU runs in the stub domain's user space, so an attacker first needs to compromise QEMU from the HVM qube and then run code in the stub domain's kernel. A qube that the user switched to PV mode, which is not the default, can reach the path from its own kernel.
- Boundary: guest to hypervisor. One domain stops the whole host.
- Precondition: a 64-bit PV domain with kernel-mode code. One vCPU is enough, and no device or special configuration is needed. PVH and HVM qubes, the Qubes defaults, can't reach the path directly.
- Effect: Xen makes an indirect call to address 0 in hypervisor context while the guest's page tables are loaded. In the lab the test guest left address 0 unmapped, so the fetch at 0 was a not-present page fault (error code 0x10), and Xen panicked (FATAL PAGE FAULT, RIP 0). SMEP was on but played no part in that fault. A page that the guest maps at 0 would still fault under SMEP, because Xen sets the user bit at every level of a 64-bit PV guest's mappings (pv/mm.h:110-182). That is inferred, not tested. Address 0 lies in the part of the address space that a PV guest controls, so without SMEP the fetch would read whatever the guest maps there. Nobody has tested that case, so it is neither shown nor ruled out.

### Kind and priority

- Qubes threat model: `bug:low`. The shown effect is a host crash, and Qubes doesn't count denial of service alone as a security issue. Default qubes can't cause it directly: it needs a compromised stub domain kernel, which is a separate QEMU compromise plus kernel-mode code, or a qube switched to PV mode. This follows the grading of XEN-QI-PRIO-20261221, where items 5-03 and 5-05 went to low because they need a separate QEMU compromise first. If a smep=0 run shows that Xen executes the guest's bytes at address 0, the item should be judged again: a stub domain taking over the host on CPUs without SMEP would be an isolation break.
- Xen security policy: yes. The least privileged trigger is an unprivileged PV guest kernel (step 1), and x86/PV is "Supported" in SUPPORT.md (step 2). The effect is a fatal fault in the hypervisor, a host denial of service (step 3). The code is in every release since 4.11.0.

### Evidence and lab

- Tier: reproduced live in a nested lab (XL-009). Unmodified release builds of r44 (Xen 4.22.0, debug=n, build_id 4d65352013e2...) and r43 (Xen 4.19.6, debug=n, build_id 2b40b081744b...) ran nested under KVM on an Intel host. The host had SMEP and SMAP on and CET-IBT not exposed, and KSM was off on the host and in every dom0. The XTF PV64 guest, which left address 0 unmapped, stored with `fsts` 3 times and with `fnstcw` once on each build, and all 8 boots panicked with RIP 0 in `put_fpu()` called from `x86_emulate()` called from `pv_ro_page_fault()`. Normal-use checks passed before each trigger: an ordinary ptwr write, and x87 stores to writable memory.
- Kit differences that a report must state: Debian dom0 with xl instead of Qubes dom0, Xen built in the lab with Debian GCC 14.2.0 from the same sources and patches rather than the shipped Fedora RPM, and an XTF test guest instead of a Qubes stub domain. The code path is Xen-internal PV handling, so the nested setup doesn't change it.
- A report may claim: a PV guest kernel crashes the host on r44 and r43 release builds, shown on a CPU with SMEP and with address 0 unmapped in the guest; the code path; the affected versions as checked.
- A report may not claim: privilege escalation, any result on CPUs without SMEP or with CET-IBT, 32-bit PV guests (Qubes builds without PV32), the shadow-paging path, or a test of the shipped Qubes packages.
- `lab: not needed` for the crash claim, which is already shown live. An extra run is needed only before any claim beyond a crash: with the nested Xen booted `smep=0` and the PV test guest mapping a page that starts with `ud2` at address 0, Xen should stop with an invalid-opcode trap at RIP 0 instead of a page fault.

### Route: xen-security + qubes-issue

Send the mail to security@xenproject.org first, as a bug report with the fix described in words and no patch. Then file a QubesOS/qubes-issues issue with the Minor bug report (Markdown template), because the judged priority is low. The lead text (tracker work/XF44-0075) and the lab logs (work/XL-009) are already on our public tracker's origin/main. So the mail must say that the issue is public and that we ask for no embargo. The fact sheet is FACTS-X44-0075-01.md.

## X44-0322-01 and V-009-02: CPU bring-up clears the core-shared SSBD bit without the per-core lock

### Verdict: agree, merged into one item

The defect is real. On AMD family 17h and Hygon family 18h CPUs that lack AMD_SSBD and VIRT_SSBD (the Zen 1 and Zen+ generations on AMD, as far as I know), Xen controls SSBD through bit 10 of `MSR_AMD64_LS_CFG`, which both threads of a core share.

- At run time, guest requests go through `amd_set_legacy_ssbd()` (r44 amd.c:784-804) to `core_set_legacy_ssbd()` (758-782). That function counts the threads that want SSBD under `ssbd_ls_cfg[core].lock` and writes the MSR only when the count goes 0 to 1 or 1 to 0, checked by `BUG_ON(!set_legacy_ssbd(c, enable))` (780).
- At CPU bring-up, `init_amd()` calls `amd_init_ssbd()` (1113), and `init_hygon()` calls it too (hygon.c:40). That function calls `set_legacy_ssbd(c, opt_ssbd)` (700) with neither the lock nor the count. `opt_ssbd` is off by default, so the call clears the shared bit. It runs before `amd_get_topology()` (1221) or `hygon_get_topology()` (hygon.c:77) has worked out which core the CPU belongs to.
- `set_legacy_ssbd()` (653-683) reads, changes and writes the MSR, then reads it back and fails if the bit differs. A sibling's write between the write and the read-back makes it fail: on the running thread that is the `BUG_ON` at 780, and on the new thread it is `panic("CPU feature mismatch: no legacy SSBD")` at 703.
- The comment at 750-753 says that `amd_init_ssbd()` forces the hardware into the inactive state. That holds at boot, when no guest runs, but not when a CPU comes online next to a thread whose guest holds SSBD.

Two effects follow. First, bringing a sibling online drops the SSBD that the other thread's guest asked for, while the count stays at 1, so later requests skip the hardware write. Second, a guest toggling VIRT_SPEC_CTRL.SSBD during the bring-up can make either read-back fail and crash the host.

Every runtime path to the bring-up code needs dom0. `cpu_up()` is called from `cpu_up_helper()` (smp.c:421-442), reached through XENPF_cpu_online, through the sysctl CPU-online and SMT-enable operations, and through XENPF_core_parking (core_parking.c:201). All three are XSM_PRIV operations (platform_hypercall.c:254, common/sysctl.c:45). The other callers of `identify_cpu()` run at boot or on resume from S3 (`recheck_cpu_features()`, acpi/power.c:270, smpboot.c:111), when domains are frozen. Under the Qubes default `smt=off`, `cpu_up_helper()` still runs `cpu_up()` to the end before it re-offlines the sibling and returns -EPERM (430-439), so the bring-up runs even though the request fails. Staging moved this helper to common/smp.c:109-128 with the same order.

XV-009B (Claude Opus 5.5) and XV-029 agree on the defect and call it a code-note under Qubes defaults, because it needs dom0. I agree with that weighting. The lab result adds evidence for the effect, but it doesn't change who must trigger it.

### Is it new

- Upstream: unchanged on staging (amd.c 610-663, call at 657, panic at 660, BUG_ON at 737, init_amd() calls it at 1066 before topology at 1177; hygon.c:40 before 80), stable-4.22 (640-693, call at 687, 1100 before 1208) and stable-4.19 (688-741, 1156 before 1263). The commits since 4.22.0 to amd.c, hygon.c and smp.c are unrelated (Zenbleed, TSA, erratum 383, constant suffixes, CPU-hotplug Kconfig). Staging's b0597289eb ("x86: always park offline CPUs") makes parking unconditional. With `smt=off`, 4.22.0 already parked the siblings, and the lab still saw the bring-up run again on online. Staging's smpboot.c still calls `identify_cpu()` on every bring-up that is not a resume (105-110, called at 207). The per-core coordination came with f6cd15188e ("amd/msr: implement VIRT_SPEC_CTRL for HVM guests using legacy SSBD", 19 Aug 2022, first released in 4.17.0).
- xsa-history.tsv: XSA-431 fixed guests that could underflow or overflow the per-core count, and didn't touch `amd_init_ssbd()`. No other XSA covers this.
- xen-devel: the 2022 review of the legacy-SSBD series (v1 to v6, February to June 2022), the "Intended behavior/usage of SSBD setting" thread (October 2022) and the 2022 and 2023 VIRT_SPEC_CTRL fixes mention hotplug only for the initial count with `spec-ctrl=ssbd`. Nothing discusses a sibling coming online next to a guest that holds SSBD.
- Ours: nothing in the tracker advisories, ACTIONS.md, RECHECK.md or the JUDGE-QUEUE. Inside the wave, X43-0102-01 (XF43-0102) is the r43 copy, and XV-029 recorded it as a duplicate of this lead.
- QubesOS/qubes-issues: searches for `amd_init_ssbd`, `LS_CFG` and "legacy SSBD" found only unrelated reports whose logs mention SSBD.

### Where it applies

- r43: the same code (amd.c set_legacy_ssbd() 688-718, amd_init_ssbd() 720-741 with the call at 735 and the panic at 738, core_set_legacy_ssbd() 793-817 with the BUG_ON at 815, init_amd() call at 1156 before topology at 1263; hygon.c:39 before 76; smp.c cpu_up_helper() at 419).
- Qubes patch or upstream: upstream code. Patch 0500 (XSA-515) changes only the Zenbleed helper in amd.c.

### Security grounds

- Attacker and what they control: an HVM or PVH guest controls its own VIRT_SPEC_CTRL.SSBD writes (msr.c:635-656), and its SSBD state is applied on every context switch (svm.c:888, 922). It can't bring a CPU online. Only dom0 can.
- Boundary: none for the guest alone. The crash is a host denial of service, but only while dom0 brings a CPU online. The SSBD loss weakens a protection that the guest asked for itself.
- Precondition: a Zen 1, Zen+ or Hygon family 18h host with SMT, which Xen gives VIRT_SSBD in the default HVM policy (cpu-policy.c:788-789, 889-890; spec_ctrl.c:2005-2008). It also needs dom0 to online a CPU at run time with `xen-hptool cpu-online` or `smt-enable`, or through core parking. Qubes boots with `smt=off` and none of its tools does that.
- Effect: shown under emulation, both a silent SSBD loss with a count of 1 or 2 left behind, and a host crash through the `BUG_ON` or the panic.

### Kind and priority

- Qubes threat model: `bug:low`. It needs a dom0 action that Qubes doesn't perform, and the hardware is old (Zen 1 and Zen+) or Hygon. The effects are a crash during that dom0 action, or the loss of a guest's own SSBD.
- Xen security policy: no. Step 1 of Xen's AGENTS.md 5.1 says that a defect whose trigger needs the control domain is an ordinary bug, handled in public. If it is ever posted, it goes to xen-devel as a bug report. Under our rules, non-security Xen bugs stay in our tracker.
- No QubesOS/qubes-issues issue: the problem can't happen in a Qubes installation without a manual dom0 operation that Qubes doesn't perform, and the evidence is emulation only. The same reasoning held back item 3 in XEN-QI-PRIO-20261221.

### Evidence and lab

- Tier: reproduced under an emulated CPU model, not real silicon (XL-004, attempt 4). Unmodified Xen 4.22.0 from r44, 3 release runs and 1 debug run for each model, ran nested under KVM on a Zen 3 bare-metal host (EPYC 7R13). KSM was off on that host and in dom0. The QEMU models were `EPYC` (family 17h) and `Dhyana,vendor=HygonGenuine` (family 18h), with AMD_SSBD and VIRT_SSBD masked. The VMM added a small userspace MSR handler that models `MSR_AMD64_LS_CFG` as one value per core. Under Qubes-default `smt=off`, `xen-hptool cpu-online 3` cleared core 1's bit (0x400 to 0x0) while the guest on CPU 2 held SSBD; the re-offline rescheduled that guest and restored the bit. After `xen-hptool smt-enable` the clear stayed, and with guests on both threads holding SSBD the bit was 0 with the count at 2. With a toggling guest, Xen stopped with `Panic on CPU 3: CPU feature mismatch: no legacy SSBD` (all 4 EPYC runs and 1 Dhyana run) or `Xen BUG at ... amd.c:780` on CPU 2 (3 Dhyana runs). Normal-use checks passed: 5,000 clean SSBD toggles with no bring-up.
- What the emulation covers: the choice of the legacy path depends only on CPUID (vendor, family 17h or 18h, no AMD_SSBD, VIRT_SSBD or SSB_NO, SMT topology), and QEMU's models supply that faithfully. The effect depends on model-specific MSR behaviour. Plain KVM doesn't implement 0xc0011020 and injects #GP, so Xen just reports "No SSBD controls available", and the stock emulation is not faithful. The lab's handler modelled the core sharing that AMD documents and that Xen's own per-core count assumes. It wasn't measured on Zen 1 or Hygon silicon.
- The race: every emulated LS_CFG access is a VM exit to user space, which takes microseconds, while a native MSR access takes on the order of a hundred cycles. The emulated runs show that the two paths can interleave and what Xen does then. They don't show how often the window is hit on real hardware. The silent loss of SSBD with the count left at 1 doesn't depend on timing, so it follows from the code and the documented core sharing.
- A report may claim: the code path; a reproduction under emulated Zen 1 and Hygon CPU models with a VMM-modelled core-shared LS_CFG register on unmodified Xen 4.22.0, with both the SSBD loss and the crash; the need for a dom0 CPU-online operation.
- A report may not claim: a reproduction on real Zen 1, Zen+ or Hygon hardware, how likely the crash is there, or that a guest can trigger it alone.
- `lab: needed` only for a real-hardware claim: on a Zen 1 or Zen+ host with SMT, dom0 onlining an offline sibling while a test HVM guest on the other thread holds VIRT_SPEC_CTRL.SSBD should leave LS_CFG bit 10 clear with the per-core count still 1. None of our hosts has such a CPU (amd1bm is Zen 5, which takes the AMD_SSBD path). The emulated runs are enough for a tracker note.

### Route: tracker-note

One note covers both leads and names X43-0102-01 as the r43 copy. No FACTS file, because this goes to neither a mail nor an issue.

## X44-0078-03: emulated register-form PEXTRB and PEXTRW keep stale upper bits

### Verdict: agree with the defect, not with the security framing

- Seven encodings reach the `pextr:` label with a register destination: `66 0f3a 14` and `15` (r44 x86_emulate.c:7179-7180), their VEX forms (7217-7218) and EVEX forms (7241-7242), and EVEX `66 0f c5` (7232), which the code turns into the EVEX `0f3a 15` form. The other cases next to them (7181-7182 and their VEX and EVEX twins) are PEXTRD, PEXTRQ and EXTRACTPS, which store 4 or 8 bytes and aren't affected. For the `0f3a` forms, the DstMem setup loads the old register value into `dst.val` (1499-1508, the 4-byte case at 1506). EVEX `0f c5` is decoded as DstReg (decode.c:289), so the DstReg setup does that load (1448-1454, the 4-byte case at 1452). Legacy and VEX `0f c5` take a different path (5413-5426), which gives the stub a register destination, and aren't part of this lead.
- At `pextr:` (7188-7215), the stub stores 1 byte (PEXTRB) or 2 bytes (PEXTRW) into `dst.val` through `"=m" (dst.val)` (7208). `dst.bytes` is set to 4 (7212), so the writeback (8312) puts the guest's old bits 31:8 or 31:16 into the destination. Real hardware zero-extends them.
- The lead's stack-leak idea doesn't hold for the code as the lab compiled it. `dst` is zero-initialised at the top of `x86_emulate()` (1272) and then loaded with the old register value, and the XL-004 disassembly of the GCC 14.2.0 `-O2` builds of r44 and r43 shows both stores before the stub runs. The C rules alone don't guarantee that, as the Evidence line under "Kind, priority and route" explains. The lab saw only the guest's own old bits, 0xdeadbe42 and 0xdead3342 from canaries the test had put there itself.
- Reach on stock Qubes: the register forms have no memory operand, so native execution never exits to the emulator. The MMIO path, `handle_mmio()` = `hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")` (include/asm/hvm/emulate.h:90-93, util.c:25), rejects them even when a second vCPU rewrites the code bytes. The lab saw "MMIO emulation failed (1)" and #GP on stock r44 and r43 builds. The emulator does run these forms with HVM_FEP (a debug option that Qubes doesn't build), in real-mode emulation on CPUs without unrestricted guest support, and in introspection. In every case the wrong value lands in the guest's own register.

XV-009 asked for a lab check of the stack-leak question. XV-009B (Claude) called it a code-note with the same reading as mine, and the lab settled the question.

### Is it new

- Upstream: unchanged on staging (pextr: at 7206, stub at 7226, writeback at 8336), stable-4.22 (7197, 7217, 8327) and stable-4.19 (7293, 7313, 8400). No commit since 4.22.0 touches it.
- No XSA in xsa-history.tsv, no xen-devel subject on PEXTR from 2022 to 2026, nothing in our records or on QubesOS/qubes-issues (search `pextrb`: 0 hits).

### Where it applies

- r43: the same code (legacy cases at 7284-7285, VEX at 7322-7323, EVEX at 7346-7347, EVEX `0f c5` at 7337; pextr: 7293-7320 with the stub at 7313 and `dst.bytes` at 7317; the register loads at 1501 and 1448; writeback at 8398). Upstream code, no Qubes patch.

### Security grounds

- Attacker: the guest itself, which controls its own instruction bytes.
- Boundary: none. The wrong value lands in the guest's own register.
- Precondition: emulation of a register-form PEXTRB or PEXTRW, which a stock Qubes build never does.
- Effect: inside the guest only.

### Kind, priority and route

- Qubes threat model: `bug:low`, an emulator correctness bug that Qubes's configuration can't reach.
- Xen security policy: no. The effect stays inside the domain that caused it (step 3), and the one shown path needs HVM_FEP, which SUPPORT.md does not security-support.
- Evidence: the in-guest effect was reproduced live in a nested lab with an FEP build (XL-004, xen44 with CONFIG_UNSUPPORTED and CONFIG_HVM_FEP, 3 of 3 runs, KSM off) for the five encodings it tested: PEXTRB, PEXTRW, their VEX forms and EVEX `0f c5`. The EVEX `0f3a 14` and `15` forms rest on the code reading. The stock-build rejection was shown on r44 and r43 release builds. The disassembly covers the Debian GCC 14.2.0 `-O2` builds of r44 and r43, which keep the zeroing and the register load of `dst.val` before the stub. That doesn't follow from the source alone. The stub's operand is write-only (`"=m" (dst.val)`, 7208), so the C rules let a compiler treat the earlier stores as dead on this path and drop them there, and the upper bits would then come from whatever that stack slot held. The Fedora GCC 14.3.1 build of the shipped packages (per XL-004's kit notes) wasn't disassembled. A stock Qubes build never runs this path with a register destination, so the grading doesn't depend on it.
- `lab: not needed`, because the note claims nothing beyond what was shown.
- Route: tracker-note.

## Duplicate search log

| Where | What I searched | Result |
|---|---|---|
| xsa-history.tsv | amd.c, hygon.c, fpu.c, private.h, ro-page-fault.c, SSBD, LS_CFG, pextr | XSA-431 (count underflow), XSA-469, XSA-470, XSA-551: none covers these defects |
| xenbits xsa.json, 21 Dec | titles with SSBD, emulation, FPU, x87, hotplug | 550 entries up to XSA-552; none matches |
| xen.git staging, stable-4.22, stable-4.19 | every commit since 4.22.0 and 4.19.6 to the affected files; the code at each head | all three defects unchanged |
| xen-devel thread indexes, 2022-01 to 2026-12 | subjects with fpu, SSBD, LS_CFG, pextr, ptwr, writable page; bodies of the 87 SSBD and put_fpu messages | no report or fix; details above |
| tracker (origin/main 01aab4324, 21 Dec 11:03 UTC) | put_fpu, get_fpu, ptwr_emulate_ops, amd_init_ssbd, set_legacy_ssbd, LS_CFG, pextrb, pextrw, the lead IDs | only wave mirrors under work/ and EXP-U4/covered-clean.md:28, which this triage contradicts |
| ACTIONS.md, docs/submissions.md | fpu, ssbd, ls_cfg, pextr, ptwr, emulat | only QubesOS/qubes-issues#11327, closed, other defects |
| RECHECK.md, RECHECK.tsv, the rev REVIEW.md | the same words | only item 32 (lazy FPU) and item 36 (FEMMS), other defects |
| JUDGE-QUEUE items, claimed, done, held; GITHUB-SNAPSHOT | the same words and the lead IDs | nothing |
| wave lanes | the lead IDs, put_fpu, amd_init_ssbd, pextr | X44-0077-01 duplicates X44-0075-01; X43-0102-01 duplicates X44-0322-01 |
| QubesOS/qubes-issues, anonymous API | put_fpu, get_fpu, ptwr_emulate_ops, ro-page-fault, amd_init_ssbd, LS_CFG, "legacy SSBD", pextrb | #11327 (ours, closed, other defects) and unrelated crash logs |

The GitHub searches used function and file names only, not a description of a defect, as Xen's guide asks for possible security issues.

## Notes for the orchestrator

- Tracker corrections for X44-0075-01: work/EXP-U4/covered-clean.md:28 lists `ptwr_emulate_ops` among the tables audited clean for NULL hooks, and XV-009 VERIFY.md:47 says that PV64 callers cannot reach `x86emul_fpu()`. Both are wrong.
- Already public: the X44-0075-01 lead (work/XF44-0075) and its crash logs (work/XL-009) are on our tracker's origin/main. The mail to the Xen security team should say so.
- Grading differs between lanes: XEN-QI-PRIO-20261221 filed denial-of-service bugs that need a QEMU compromise as `bug:low` issues, while XEN-WAVE-TRIAGE-B2-CL-20261221 moved X44-0011-02, a similar case, to a tracker note. I followed QI-PRIO for X44-0075-01, because that lane applied the user's 21 Dec request and because this defect is also an unfixed XSA-class issue upstream.
- Optional run for X44-0075-01: the smep=0 test in the lab line above. Its result decides whether the Qubes kind stays `bug`.
- Possible code-note, not lab-checked, outside these four leads: when an emulated HVM x87 instruction raises #NM after the `get_fpu` hook succeeded, `put_fpu()` still writes FIP, FDP and FOP for it (x86_emulate.c:413-421 and 437-493, hvm/emulate.c:2555-2614). Only the guest's own x87 state changes. See Review answers.

## Review answers

The second-family review, XEN-WAVE-TRIAGE-B3-REV-20261221, ran on Gemini 4 Neon (all 31 assistant turns of its transcript). It agreed with every verdict, kind, priority, Xen-policy call, lab gate and route, and it asked for factual fixes in two items. I checked each point against r44, r43 and a fresh upstream clone (staging 28bd01fa26a3, stable-4.22 59e7e3917930, stable-4.19 f671f965a517). Every point holds, and none changes a verdict, a grade or a route. The review's line numbers for the fact sheet are offset from the file (its "line 101" was line 112), so I matched each point by its text. The files as they were before these fixes are in prev-20261221T1120Z/.

### X44-0075-01: fact sheet and TRIAGE.md

| Review point | What the code shows | Change |
|---|---|---|
| Drop the second fix alternative and align the fix with the history | `git show abf5fb62f7`: before it, `_get_fpu()` set `fic->type = type` right after the hook succeeded and the `!ops->put_fpu` check passed, and before the CR0 checks. So the old sentence "only once `x86emul_get_fpu()` has succeeded, as the code did before abf5fb62f7" misstated the history. A NULL check at the call alone (r44:493, r43:491, staging:537) isn't enough on 4.19. For the `hvm_emulate_one_mmio()` tables, which have no `read_segment`, a debug build stops at the `ASSERT_UNREACHABLE()` before that call (r43:476, r44:478, staging:522). | The fix paragraph states the requirement (no call to a table's `put_fpu` hook unless its `get_fpu` hook ran and succeeded) and the pre-2018 order as the way to meet it. The second alternative is gone, and "What the texts must not say" now bars offering the NULL check alone. The history bullet says "still before the CR0 checks" too. |
| The review's second reason: FIP, FDP and FOP after #NM | Right by code reading. When an HVM x87 instruction raises #NM after the `get_fpu` hook succeeded (r44 x86_emulate.c:413-421), `put_fpu()` takes its second branch, and `hvmemul_put_fpu()` writes FIP, FDP and FOP for an instruction that never ran (hvm/emulate.c:2555-2614). That happens today and also with the pre-2018 order, so it isn't a reason to prefer one fix over the other. It changes only the guest's own x87 state and isn't part of this lead. | Left out of the fact sheet. Recorded for the orchestrator above. |
| Add `hvm_emulate_one_mmio()` on 4.19, qualify "not exposed", give r43 lines | r43 hvm/emulate.c:2872-2919 has two tables (2874-2885) without FPU hooks or `read_segment`, and its filter `x86_insn_is_mem_write` (2901) admits x87 stores. Its caller (hvm.c:2024-2026) admits a domU only through `subpage_mmio_write_accept()` (mm.c:5210-5230), and the only registration is the XHCI debug console (xhci-dbc.c:1230). The domU must own the controller, which needs `share=yes`, and Xen's documentation says that mode is not security supported (r43 docs/misc/xen-command-line.pandoc:762-773). XV-008 VARIANTS.md has this as V-008-01, a code-note. r44 has no such function: writes to read-only MMIO go to `handle_mmio_with_translation()` (hvm.c:1995-2006), and sub-page ranges to an MMIO handler (hvm/mmio.c:104-109). The r43 hook lines are 2731-2732 and 2758-2759, and the r43 libxl stub-domain lines are libxl_dm.c:2314 and 2326. | Added under "Related paths", marked 4.19 only, untested, and not security supported in the domU case. "Not exposed" now says "in their normal emulation" and names both HVM exceptions. r43 lines added in the sheet and in this file. |
| Unmapped address 0, not SMEP | XL-009 LAB.md, in its SMEP note and quoted console lines: `L1[0x000] = 0000000000000000` and `[error_code=0010]`, so a not-present instruction fetch. | Effect and the verification steps say so and quote the error-code line. One new bullet says what the code implies for a page that the guest maps at 0 on a SMEP CPU: Xen sets `_PAGE_USER` at every level for a 64-bit PV guest (pv/mm.h:110-182), so SMEP would still stop the fetch. It's marked inferred. The Effect line in this file and the TSV lab field say the same. |
| x87 dispatch lines | r44 x86_emulate.c:2071 is `case 0x9b`, 2072 is `case 0xd8 ... 0xdf`, the call is at 2074-2075, and the `goto` at 2076. | Now 2072-2076 |
| XV-008S has finished | STATUS at 11:17 UTC: `done: 21 leads verified, 1 needs-lab, 0 redo`. Its final VERIFY.md gives X44-0075-01 needs-lab with the same reading as the draft. Its transcript has 380 assistant turns, all `anthropic/claude-opus-5-5`. The provider's filter declined 8 of them, and each ran again on the same model; the review's 372 counts the others. | Model record and this file updated |
| Staging head | 28bd01fa26a3 is four commits past 4d908c5ec815 (efa5f35e8c, 3ce740378c, 98e06541a0, 28bd01fa26). They touch no cited file, and the cited staging lines are the same (private.h:749; x86_emulate.c:397, 434, 472, 537, 8396; ro-page-fault.c:258-264; traps.c:1696). | Heads updated in the sheet and in this file |
| Internal names in the verification steps | The steps named the lab kit, the lab lane and its harness. | Moved to an "Internal notes" section at the end of the sheet, with the tracker paths. The sheet says that those names never go into a mail or issue. |

### X44-0078-03: TRIAGE.md and TRIAGE.tsv

| Review point | What the code shows | Change |
|---|---|---|
| Opcode lines, the missing EVEX forms, DstReg | r44: legacy `66 0f3a 14..17` at 7179-7182, of which 7179-7180 are PEXTRB and PEXTRW (7181-7182 store 4 or 8 bytes). VEX `14` and `15` at 7217-7218. EVEX `0f3a 14` and `15` at 7241-7242, which reach `pextr:` at 7256. EVEX `0f c5` at 7232 is decoded DstReg (decode.c:289), so its old register value is loaded at 1448-1454 (4-byte case 1452), not by the DstMem setup (1490-1509, 4-byte case 1506). r43: 7284-7285, 7322-7323, 7346-7347, 7337, with the loads at 1501 and 1448. Staging: 7197-7198, 7235-7236, 7259-7260, 7250, with the loads at 1510 and 1456. | Fixed in this file and in the TSV row. The text now counts seven affected encodings and says that the lab tested five; the EVEX `0f3a` forms rest on the code reading. |
| Compiler independence | Right. The stub's operand `"=m" (dst.val)` is write-only, so the C rules let a compiler drop the earlier stores to `dst.val` on this path. XL-004's disassembly shows that GCC 14.2.0 `-O2` keeps them in both lab builds. | The Evidence line now says exactly that, notes that the shipped compiler wasn't disassembled, and says that the grading doesn't depend on it, because stock Qubes builds don't reach the path. The stack-leak bullet under the verdict is qualified the same way. |

### Other points

- X44-0322-01, the review's cosmetic note on ranges: on stable-4.22, `set_legacy_ssbd()` and `amd_init_ssbd()` span 640-693, on stable-4.19 688-741 and on staging 610-663 (my 661 was off as well). Staging's `cpu_up_helper()` is common/smp.c:109-128. All four are fixed.
- Not changed: the verdicts, the merge of X44-0322-01 with V-009-02, `bug:low` for all four leads, the Xen-policy column, the lab gates, the routes and the STATUS counts.
