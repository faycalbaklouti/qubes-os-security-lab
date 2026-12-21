# XV-010: second review of the leads of XF44-0323, XF44-0084, XF44-0086, XF44-0087, XF44-0088, XF44-0089, XF44-0090, XF44-0091, XF44-0092 and XF44-0093

VERDICT X44-0087-01: duplicate XSA-551 (upstream fix 2bd1a40c2a34; our tracker note H3-xen-boundary/publish/11327-05-pv-sw-interrupt.md of 3 Dec)
VERDICT X44-0087-02: code-note
VERDICT X44-0087-03: code-note
VERDICT X44-0087-04: code-note (speculative-hardening gap only; same verdict as its HVM sibling X44-0032-02 in XV-004)
VERDICT X44-0088-01: code-note
VERDICT X44-0089-01: code-note
VERDICT X44-0090-01: refuted (no guest-supplied value reaches the case the lead describes)
VERDICT X44-0091-01: duplicate tracker EXP-U71-F01 (EXP-U71-ver/notes/tracker-note-fred-sysenter-if.md, proof folder xen__x86-fred-sysenter-if; same root cause as X44-0014-01)
VERDICT X44-0091-02: duplicate tracker EXP-U56-F01 (verified by EXP-U56-ver; reported to security@xenproject.org on 17 Dec, tracker advisory 79, proof xen__x86-fred-eretu-event-leak)
VERDICT X44-0092-01: code-note (real error-path defect; under Qubes defaults no guest can make the failing step happen, and the IOMMU failures crash the mapping domain)
VERDICT X44-0092-02: duplicate XSA-543 (our 11327-01, Qubes 0510-xsa543.patch in r43; the missing backport in r44 is tracked as EXP-U16-01)

Lanes XF44-0323, XF44-0084, XF44-0086 and XF44-0093 noted no leads (their STATUS says 0 leads), so all eleven leads come from XF44-0087 (4), XF44-0088 (1), XF44-0089 (1), XF44-0090 (1), XF44-0091 (2) and XF44-0092 (2).

Trees: r44 is /srv/lanes/xenwave/trees/r44 (Xen 4.22.0 with the qubes-vmm-xen main queue 9b0525d) and r43 is /srv/lanes/xenwave/trees/r43 (Xen 4.19.6 with the release4.3 queue 60777e8). Line numbers are r44 unless a line says otherwise. Newer code means QubesOS/xen dev-qubes 119f9b8f47 (22 Nov 2026, /srv/qubes-lab/repos/xen on the lab host) and upstream staging 4d908c5ec8 (18 Dec 2026, in the XEN-WAVE-SETUP xen.git clone). The hypervisor config is xen/.config of the package: release build (`# CONFIG_DEBUG is not set`), `CONFIG_PV32` and `CONFIG_SHADOW_PAGING` off, XSM off. Reach is judged for Qubes defaults: PVH AppVMs, HVM sys-net and sys-usb with 64-bit PV Linux stub domains, PV dom0.

Every verdict comes from reading the code, its callers and the checks before it. No test was run and no test code was written.

## X44-0087-01 | xen/arch/x86/pv/emul-priv-op.c:1441 | pv_emulate_sw_interrupt() runs the instruction decoder with no CPU policy and a zero address size

Code (r44): `pv_emulate_sw_interrupt()` (emul-priv-op.c:1441-1477) builds `struct priv_op_ctxt` with only `.ctxt.regs` and `.ctxt.lma` set (1445-1448) and calls `x86_decode_insn(&ctxt.ctxt, insn_fetch)` at 1460. `ctxt.ctxt.cpu_policy` stays NULL and `ctxt.ctxt.addr_size` stays 0. Its sibling `pv_emulate_privileged_op()` sets both (1372, 1391) before `x86_emulate()`.

Reach: `do_general_protection()` (traps.c:1407) calls it at 1449 for a #GP whose error code has `X86_XEC_IDT` set, coming from a PV vCPU in guest mode (`guest_mode(regs)`, 1416), when `permit_softint()` allows the vector (1447). That is an `INT n` executed by a PV guest for a vector whose `trap_ctxt` DPL the guest itself set. HVM and PVH vCPUs never get here: their #GP is a VM exit. Under Qubes defaults the PV domains are dom0 (trusted) and the 64-bit PV Linux stub domains of HVM qubes (sys-net, sys-usb), plus any qube a user switched to `virt_mode=pv`.

Defect: real. `x86emul_decode()` (x86_emulate/decode.c:1021-1022) computes the default operand and address sizes as `ctxt->addr_size / 8` = 0, and decode steps that consult the CPU policy read through the NULL pointer: `amd_like()` (x86_emulate/private.h:527-529) returns `_amd_like(ctxt->cpu_policy)`, and `ctxt->cpuid` is the same pointer (x86_emulate.h:550-553). The bytes fetched at `regs->rip` are guest memory, so the decoder may see any instruction there, not only the `INT` that faulted; the `0xcd` check comes only after decoding (1468). The XSA-551 advisory confirms that this path reaches a NULL read.

Effect: a NULL pointer read in hypervisor context, which ends in a Xen crash (host DoS). The XSA-551 advisory states the same impact ("A buggy or malicious PV guest can crash Xen").

Newer code: fixed upstream by XSA-551, commit 2bd1a40c2a34 "x86/pv: Always provide addr_size and policy for emulation" (23 Nov 2026, published 11 Dec), backport for 4.22 0de4c39a86 and for 4.19 43da705865. The fix sets `cpu_policy` and `addr_size` here and in `pv_emulate_gate_op()` and `pv_ro_page_fault()`, and adds `ASSERT(ctxt->cpu_policy)` and an `addr_size` assertion to `x86emul_decode()`. None of the trees Qubes builds has it: not RELEASE-4.22.0, not the r44 queue (qubes-vmm-xen main 9b0525d, 4.22.0-1, 8 Dec), not the r43 queue (release4.3 60777e8, 4.19.6-9, 15 Dec, whose XSA patches stop at 0510-xsa543, 0513/0514-xsa552), and not QubesOS/xen dev-qubes 119f9b8f47 (22 Nov), which predates the fix. r43 has the same function at emul-priv-op.c:1414 with the same missing assignments. The advisory's line "Only HVM and PVH guests can leverage the vulnerability" contradicts its own description and the code: only PV vCPUs reach this function.

Earlier reports: our own tracker note `11327-05-pv-sw-interrupt` (published 3 Dec, H3-xen-boundary/publish/11327-05-pv-sw-interrupt.md, now marked "fixed upstream as XSA-551"), and N1-xen-fresh/qubes-packaging-status.md (12 Dec), which records that Qubes' XSA tracker lists XSA-551 as "No" because it is DoS only and that the stub domains are the PV domains that could reach it. Nothing new to report; the item is the missing XSA-551 backport in both Qubes trees, which the packaging note already tracks.

## X44-0087-02 | xen/arch/x86/pv/emul-priv-op.c:555 | read_segment() returns the inactive GS base of a 64-bit PV vCPU when Xen runs in FRED mode

Code (r44): in 64-bit mode `read_segment()` sets `reg->base = read_gs_base()` for `x86_seg_gs` (554-556). `read_gs_base()` (include/asm/fsgsbase.h:72-78) reads the live GS base (`__rdgsbase()` or `MSR_GS_BASE`). In FRED mode the hardware swaps `GS.base` and `MSR_SHADOW_GS_BASE` on every ring 3 to ring 0 transition, so inside Xen the guest's active GS base is in `MSR_SHADOW_GS_BASE`. The rest of the FRED work does account for this: `load_segments()` loads the two bases the other way round under FRED (domain.c:1820-1826), `save_segments()` reads `MSR_SHADOW_GS_BASE` under FRED (domain.c:1983, 1988), and `read_msr(MSR_GS_BASE)` in this same file returns `opt_fred ? rdmsr(MSR_SHADOW_GS_BASE) : read_gs_base()` (926-931). `read_segment()` was not changed with them.

Reach: `pv_emulate_privileged_op()` (1360) runs for a #GP with error code 0 from a PV vCPU. `priv_op_ops` has no generic `.read` (1342: `x86emul_unhandleable_rw`), so the only use of a GS-relative memory operand is a GS-prefixed OUTS: `rep_outs()` calls `read_segment(seg, ...)` at 702 after `guest_io_okay()` (698) accepts the port, which needs the vCPU's virtual IOPL or its own I/O bitmap. Reached by a 64-bit PV domain only: dom0 and the PV stub domains of HVM qubes under Qubes defaults. FRED is r44 only (`opt_fred` does not exist in r43); `opt_fred` defaults to on only on AMD CPUs that report FRED and off on Intel unless `fred=1` is given (traps-setup.c:387-395), and the Qubes command line does not set it.

Defect: real. Under FRED the GS-prefixed OUTS uses the wrong segment base, the base of the other (user or kernel) context.

Effect: inside the calling vCPU only. `rep_outs()` reads the data to output from `sreg.base + offset` through `pv_emul_virt_to_linear()` (589-613, `__addr_ok()` check) and `__copy_from_guest_pv()` (729), so the access stays within the guest's own address range: the port receives bytes from the wrong guest address, or the guest gets a #PF for an address computed from its other GS base. No Xen or other-domain memory is touched.

Newer code: unchanged in QubesOS/xen dev-qubes 119f9b8f47 and in upstream staging 4d908c5ec8 (18 Dec 2026), both still have `reg->base = read_gs_base();` at line 556. No XSA covers it (xsa-history.tsv). Not present in r43.

Earlier reports: none. The tracker and lane records name `read_segment` only in scope lists (EXP-U56/src/logs/emul.tsv, XEN-WAVE-SETUP chunk lists).

## X44-0087-03 | xen/arch/x86/pv/emul-priv-op.c:197 | guest_io_okay() computes the #PF address from the I/O width instead of the 2-byte bitmap read

Code (r44): `guest_io_okay()` reads two bitmap bytes with `rc = __copy_from_guest_pv(&mask, addr, 2)` (190), where `rc` is the number of bytes not copied (1 or 2 on failure). On failure it reports the fault at `(unsigned long)addr + bytes - rc` (197), where `bytes` is the width of the I/O access (1, 2 or 4), not the 2 bytes that were read. The first byte that failed is `addr + 2 - rc`, so the address is right only for 2-byte accesses: it is one byte low for 1-byte accesses and two bytes high for 4-byte accesses.

Reach: any 64-bit PV vCPU whose virtual IOPL does not allow the port and which registered an I/O bitmap with `PHYSDEVOP_set_iobitmap` that covers the port (180) but points at unmapped guest memory, then executes IN, OUT, INS or OUTS (`read_io()`, `write_io()`, `rep_ins()`, `rep_outs()` all call it). Under Qubes defaults: dom0 and the PV stub domains.

Defect: real, an off-by-one or off-by-two in the reported fault address.

Effect: inside the calling vCPU only. `x86_emul_pagefault()` (x86_emulate.h:819-830) only records the value in `ctxt->event.cr2`, and `pv_inject_event()` delivers it as the guest's own CR2. The guest kernel sees a wrong CR2 for a fault on its own bitmap (for a page-aligned `addr` and a 1-byte access, an address in the previous page), which can make its fault handler act on the wrong page. Nothing in Xen or another domain is affected.

Newer code: unchanged in dev-qubes (line 198) and upstream staging 4d908c5ec8 (line 198). r43 has the same code (emul-priv-op.c:186, 193). No XSA (xsa-history.tsv).

Earlier reports: none; `guest_io_okay` appears only in commit and scope lists (EXP-U26/logs/07-staging-scope-commits.tsv, EXP-U56/src/logs/traps-pv.tsv).

## X44-0087-04 | xen/arch/x86/pv/emul-priv-op.c:766 | read_cr() indexes ctrlreg[] with the CR number without array_access_nospec()

Code (r44): `read_cr()` (753-794) handles `case 2: case 4:` with `*val = curr->arch.pv.ctrlreg[reg]` (764-767); `ctrlreg` is `unsigned long ctrlreg[8]` (include/asm/domain.h:547). Architecturally the index at 766 is always 2 or 4, so there is no out-of-bounds access. The HVM equivalent `hvm_mov_from_cr()` uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` in the same kind of switch (hvm/hvm.c:2231-2237).

Reach: a 64-bit PV vCPU in its kernel context executing MOV from a control register (x86_emulate.c:3553-3557 requires `mode_ring0()`). The decoder limits the number to 0-15, plus 8 with a LOCK prefix on CPUs with `cr8_legacy` (decode.c:782-787), so at most 23.

Defect: no architectural defect. The only gap is speculative: if the switch is mispredicted, a load of `ctrlreg[reg]` with `reg` up to 23 reads at most 128 bytes past the array, which are the same vCPU's own `struct pv_vcpu` fields that follow it (domain.h:549-608: callback addresses, selector values, FS and GS bases, `trap_bounce`, the I/O bitmap handle, `iopl`, `dr7_emul`, the start of `pending_system_time`). All of them are this guest's own settings or Xen's bookkeeping of this vCPU.

Effect: none outside the calling vCPU's own state. It is a consistency gap with Xen's hardening of the HVM path, not a way to read another domain's or Xen's data.

Newer code: unchanged in dev-qubes and upstream staging 4d908c5ec8 (line 767). r43 has the same line (emul-priv-op.c:761). No XSA.

Earlier reports: the reviewer of chunk X44-0032 listed this function as an out-of-chunk sibling of X44-0032-02 (`hvmemul_read_cr()`, tracker work/XF44-0032/SUMMARY.md:18, FINDINGS.md:172), which XV-004 judged code-note.

## X44-0088-01 | xen/arch/x86/pv/misc-hypercalls.c:60 | set_debugreg() adjusts DR6 and DR7 with the calling domain's CPU policy instead of the target vCPU's

Code (r44): `set_debugreg(struct vcpu *v, ...)` takes `p = curr->domain->arch.cpu_policy` (59-60) and uses it for `x86_adj_dr6_rsvd(p, value)` (91) and `x86_adj_dr7_rsvd(p, value)` (108). Those helpers (debug.c:54-89) decide from `p->feat.rtm` and `p->feat.bld` which reserved DR6 bits are forced to 1 and whether DR7.RTM is kept. When `v` belongs to another domain, the target vCPU's values are adjusted for the caller's CPU features. The HVM branch of `arch_set_info_guest()` uses the target's policy (domain.c:1323-1324).

Reach: three callers. `do_set_debugreg()` (misc-hypercalls.c:16-18) and the emulator's `x86emul_write_dr()` (x86_emulate/util-xen.c:214) pass `current`. `arch_set_info_guest()` (domain.c:1425-1428) passes the target `v`: from `VCPUOP_initialise` (common/domain.c:2159-2163, compat/domain.c:82) the target is a vCPU of the caller's own domain, so the policy is the same; only `XEN_DOMCTL_setvcpucontext` (common/domctl.c:602-645) gives a vCPU of another domain, and it refuses `d == current->domain` (609) and passes the dummy XSM check only for a privileged caller (domctl.c:550 `xsm_domctl(XSM_PRIV, ...)`, include/xsm/dummy.h:151-173). Under Qubes defaults that caller is dom0's toolstack, with values it chose itself, when it builds a PV domain (the stub domains).

Defect: real but narrow: the wrong policy is used on the toolstack path.

Effect: a PV vCPU set up by the toolstack can get DR6 reserved bits or the DR7.RTM bit handled according to dom0's CPU features instead of its own. Only dom0 can trigger it, with values it chose; the guest's own hypercall path uses the right policy.

Newer code: unchanged in dev-qubes (line 61) and upstream staging 4d908c5ec8 (line 61). r43 has the same line (misc-hypercalls.c:59). No XSA; the old XSA-12 on this hypercall is unrelated.

Earlier reports: none. EXP-U26/reachable-hypercalls.md:41 lists `set_debugreg` as reachable for the caller's own vCPU only.

## X44-0089-01 | xen/arch/x86/pv/traps.c:163 | set_guest_nmi_trapbounce() leaves TBF_INTERRUPT set in trap_bounce.flags when the NMI callback address is 0

Code (r44): `set_guest_nmi_trapbounce()` (157-166) calls `pv_inject_hw_exception(X86_EXC_NMI, ...)`, which sets `tb->flags = TBF_EXCEPTION` plus `TBF_INTERRUPT` when the trap entry has its IF flag set (pv_inject_event(), 54, 87-88), then clears only `TBF_EXCEPTION` (163) and returns `!null_trap_bounce(curr, tb)` (165; regs.h:22). When the callback address is 0 it returns false and the NMI path in entry.S goes back to `test_all_events` (process_nmi, 130-137) without calling `create_bounce_frame`, the only place that clears the flags after a delivery (entry.S:634-637). The vCPU then returns to the guest with `trap_bounce.flags == TBF_INTERRUPT`. `set_guest_machinecheck_trapbounce()` (142-151) has the same shape.

Reach: a PV vCPU can register its NMI callback at address 0: `register_guest_nmi_callback()` accepts any canonical address, 0 included, and sets IF (pv/callback.c:17-31), and the guest can make an NMI pending on its own vCPU with `VCPUOP_send_nmi` (domain.c:1683-1689). Under Qubes defaults: dom0 and the PV stub domains. The MCE variant needs a pending vMCE, which only hardware or dom0 (XEN_MC_inject) produces for a PV domain.

Defect: real, stale per-vCPU state.

Effect: in the build Qubes ships, none. The stale bit is read by C code only in `ASSERT(!curr->arch.pv.trap_bounce.flags)` after a successful privileged-op emulation (emul-priv-op.c:1411). The assembly readers test `TBF_EXCEPTION` (entry.S:78), or run inside `create_bounce_frame` (581, 602), whose callers always write fresh flags first (61, 97, 434, 505, or pv_inject_event() before .Lprocess_trapbounce). `pv_inject_event()` overwrites the field on the next injection (54). The Qubes hypervisor config has `# CONFIG_DEBUG is not set` (xen/.config:140), so the ASSERT is compiled out. Only a debug hypervisor would stop on that assertion, which a PV guest could then trigger on purpose.

Newer code: unchanged in dev-qubes and upstream staging 4d908c5ec8 (pv/traps.c:148, 163). r43 has the same code (pv/traps.c:107, 122; entry.S jumps to test_all_events at 123 and 138; the ASSERT at emul-priv-op.c:1384). No XSA.

Earlier reports: none found for `set_guest_nmi_trapbounce` or `TBF_INTERRUPT` in the tracker or lane records.

## X44-0090-01 | xen/arch/x86/traps.c:1222 | fixup_exception_return() matches the shadow-stack CS slot against the 16-bit regs->cs

Code (r44): with Xen shadow stacks active, `fixup_exception_return()` (1187-1290) scans the shadow stack for a slot pair with `ptr[0] == regs->rip && ptr[1] == regs->cs` (1222) and calls `BUG()` if none matches (1278-1283). `regs->cs` is the 16-bit selector. Under FRED the regular-stack CS slot also carries the interrupted context's stack level (`fred_cs.sl`) and wait-for-ENDBRANCH bit (`fred_cs.wfe`). The lead says FRED writes the same augmented value into the shadow-stack CS slot, so the match fails whenever `sl` or `wfe` is non-zero.

Reach: the comparison can only differ when the interrupted Xen context had `sl != 0` or `wfe != 0`. Xen uses stack levels only for #MC (SL2) and #DF (SL3) (traps-setup.c:281-283, 307-310); NMI, #DB and every guest-triggered fault run at SL0. A fault handled by `extable_fixup()` inside the #MC or #DF handler needs a machine check or a double fault in Xen first, which no guest-supplied value produces. `wfe` is set only when an event arrives between an indirect branch and its ENDBR64, and an instruction there that is not ENDBR64 raises #CP rather than reaching an extable fixup; the emulation stubs start with ENDBR64 (x86_emulate/private.h:698, pv/emul-priv-op.c:109). `handle_eretu_event()` (2584) runs for faults on ERETU at SL0. The lead itself found no guest path. FRED also exists only in r44 and is on by default only on AMD CPUs that have it (traps-setup.c:387-395).

Defect: whether the shadow-stack CS slot holds the augmented value is a property of the hardware's FRED shadow-stack frame, which the code alone can't settle. Upstream still compares the 16-bit selector after its later rework of this function (staging 4d908c5ec8: `BUG_ON(ptr[1] != regs->rip || ptr[2] != regs->cs)`, commits 08b7d5cfb2 and 204e45847d), and the comment in both versions says "%cs [== regs->cs]".

Effect: if the hardware does store the augmented CS, a recoverable fault inside the #MC or #DF handler would end in `BUG()` instead of recovery. That is a robustness question for machine-check handling on FRED hardware, not something a qube can trigger.

Newer code: reworked after 4.22.0 (08b7d5cfb2, 204e45847d) with the same 16-bit comparison, which dev-qubes 119f9b8f47 (traps.c:1211) and upstream staging both carry. r43 has no FRED, so the case does not arise there.

Earlier reports: EXP-U56/finding-01/report.md mentions `fixup_exception_return()` only as the callee of `handle_eretu_event()` (lead X44-0091-02), not this comparison.

## X44-0091-01 | xen/arch/x86/traps.c:2458 | entry_from_pv() clears IF in the guest frame for a FRED SYSENTER, and the FRED exit never sets it again

Code (r44): the FRED SYSENTER case of `entry_from_pv()` (2439-2467) rebuilds the legacy SYSENTER state and does `regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF)` (2458) before injecting the SYSENTER callback or #GP. In IDT mode every return to a PV guest forces IF on (entry.S:234-236 on the SYSRET path, 267-269 on the IRET path). In FRED mode `restore_all_guest` jumps to `eretu_exit_to_guest` first (entry.S:184), and that path (entry-fred.S:35-54) and `create_bounce_frame` (entry.S:617-622 clears AC, VM, RF, NT and TF only) leave IF as it is.

Reach: a 64-bit PV vCPU executing SYSENTER, only with FRED on, which on Intel needs `fred=1` on the Xen command line (traps-setup.c:394-395; on AMD, SYSENTER in 64-bit mode raises #UD in hardware). r44 only; r43 has no FRED code.

Defect: real. The guest kernel's SYSENTER handler (or its #GP handler) starts with hardware IF clear.

Effect: the PV guest kernel runs with maskable interrupts off on that CPU until it enters Xen again, which delays timer and IPI handling on that CPU (a host-side availability problem, not access to other data); on a debug build the next emulated privileged instruction stops at `ASSERT(regs->eflags & X86_EFLAGS_IF)` (emul-priv-op.c:1382). Not reachable on a default Qubes install, which does not set `fred=1`.

Newer code: unchanged in dev-qubes (traps.c:2432) and upstream staging, per EXP-U71-ver, which tested staging and 4.22.0 in an emulated FRED CPU.

Earlier reports: EXP-U71-F01, verified on 17 Dec by EXP-U71-ver (emulator runs with a one-line test fix and a revert arm), rated `bug:low` and kept as a tracker note under the decision to send no non-security items. The exit-side view of the same bug is X44-0014-01, which XV verification already marked "duplicate tracker EXP-U71-F01". Nothing new.

## X44-0091-02 | xen/arch/x86/traps.c:2578 | handle_eretu_event() copies the FRED event data in the wrong direction

Code (r44): when ERETU to a PV guest faults, `handle_eretu_event()` prepares to re-enter `entry_FRED_R3` with the interrupted guest frame `gregs`. Its comment says it copies "the exception information from the current frame back onto the interrupted frame" (2574-2577), and the next lines do that for `ssx`, `csx`, `error_code` and `entry_vector` (2579-2582), but line 2578 is `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);`, which copies the old event data of the guest frame over the new fault's data. The guest frame keeps the event data (for a #PF, the fault address) of the previous ring 3 event on that CPU's FRED stack.

Reach: a 64-bit PV vCPU whose return to guest through ERETU takes #PF, #NP, #SS or a #GP with a good return state (2533-2553), with FRED on (r44 only; default on AMD CPUs with FRED, `fred=1` on Intel). Under Qubes defaults: the PV stub domains, or a qube set to `virt_mode=pv`.

Defect: real, a reversed structure assignment.

Effect: the PV guest's fault handler gets event data left by an earlier event on that CPU, which can belong to another domain (EXP-U56-ver showed fault addresses of dom0 and of other PV guests in an emulated FRED CPU). That is information from outside the calling domain, which is why EXP-U56-F01 went to the Xen security team.

Newer code: not fixed. The same line is in upstream staging (traps.c:2552), stable-4.22 and stable-4.21 (tracker work/XEN-RECHECK-20261221/RECHECK.tsv, row "FRED: a page fault on ERETU..."), and in dev-qubes 119f9b8f47 (traps.c:2552). r43 has no FRED.

Earlier reports: EXP-U56-F01, confirmed by EXP-U56-ver (15 Dec, 40 emulator runs on five Xen binaries); patchless report written by EXP-U56-F01-WRITER-A2 and sent to security@xenproject.org on 17 Dec; recorded as tracker advisory 79. Nothing new.

## X44-0092-01 | xen/arch/x86/hvm/grant_table.c:29 | create_grant_p2m_mapping() returns an error while the grant entry it added to the host p2m stays in place

Code (r44): `create_grant_p2m_mapping()` (15-35) calls `p2m_add_page()` (29-30) and returns `GNTST_general_error` on any error (31-32). `p2m_add_page()` (mm/p2m.c:622-800) calls `p2m_set_entry()` (758), and on error its comment says "The operation may have partially succeeded" (773-777), but its clean-up loop skips grant types (786-787) and never removes an entry. `p2m_set_entry()` can return an error after the leaf entry is written: in `ept_set_entry()` from `iommu_iotlb_flush()` (p2m-ept.c:977-981, shared page tables), `iommu_legacy_map()` (982-985) or `p2m_altp2m_propagate_change()` (997-1001); in `p2m_pt_set_entry()` from `iommu_legacy_map()` (p2m-pt.c:747-752). The caller `map_grant_ref()` then takes `undo_out` with `host_map_created == false` (common/grant_table.c:1224-1228, 1338-1343), so it drops the page type and reference counts and the pin (1345-1373) without removing the p2m entry.

Reach: any HVM or PVH domain mapping a grant with `GNTMAP_host_map` gets here (backends such as sys-net and sys-usb do it all the time), but the guest does not choose whether the step after the leaf write fails. Under Qubes defaults: `p2m_altp2m_propagate_change()` returns 0 at once because altp2m is not active (altp2m.c:585-586; libxl leaves altp2m disabled unless configured, libxl_create.c:485-492). The IOMMU steps run only for domains with IOMMU page tables (passthrough, such as sys-net and sys-usb), and fail only when Xen cannot allocate IOMMU page-table memory or the IOMMU flush fails. Intermediate p2m tables come from the domain's own paging pool and fail before the leaf is written, which leaves no entry behind.

Defect: real. On those failures the p2m keeps a mapping of a foreign frame whose grant pin and references were already released.

Effect: when the failure is in the IOMMU step, `iommu_map()` and `iommu_iotlb_flush()` crash any domain that is not the hardware domain (drivers/passthrough/iommu.c:367-368, 500-501), and dom0 in Qubes is PV and never uses this path. So the stale entry lives only in a domain that is already shutting down, until it is destroyed. A guest-driven case exists only with altp2m active, which Qubes does not use: there `p2m_altp2m_propagate_change()` can fail without crashing the domain, and the guest would keep a live mapping of a frame it no longer holds a grant for. That case deserves an upstream note, outside Qubes defaults.

Newer code: unchanged in dev-qubes and upstream staging 4d908c5ec8 (`create_grant_p2m_mapping()` still returns at `if ( rc )`, line 31; `p2m_add_page()`'s error branch still excludes grant types, staging p2m.c:775-788). r43 has the same `create_grant_p2m_mapping()` (hvm/grant_table.c:29-32). No XSA covers it; XSA-543 is the unmap side (X44-0092-02).

Earlier reports: none for this error path. EXP-U67/covered-clean.md:73 lists both functions as clean, and the pc-control chain proof (verification/pc-control-proofs/proofs/lane-21-chain-grant-p2m-dma-cross-qube.md) covers only the XSA-543 unmap case.

## X44-0092-02 | xen/arch/x86/hvm/grant_table.c:49 | replace_grant_p2m_mapping() accepts any grant type at the address it removes

Code (r44): `replace_grant_p2m_mapping()` (37-65) checks only `p2m_is_grant(type) && mfn_eq(old_mfn, frame)` (48-56) before `p2m_remove_page()` (57). It does not check that the entry is of the type the handle was mapped with (`p2m_grant_map_ro` for a read-only handle, `p2m_grant_map_rw` otherwise). An HVM or PVH domain that mapped the same frame twice, once writable and once read-only, can release the writable handle by naming the read-only address: the read-only entry is removed, the writable type count is dropped, and the writable entry stays.

Reach: any HVM or PVH domain that maps grants (GNTTABOP_unmap_grant_ref, unmap_and_replace).

Defect and effect: those of XSA-543 (CVE-2026-142564, QSB-126): the domain keeps write access to a frame the granting domain may reuse.

Newer code: fixed upstream by a1bb3efd35 "x86/hvm: check the type of grant mappings on unmap" (in staging after RELEASE-4.22.0, line 50 now `type != exp_type`) and in stable-4.22 (0dba024). r43 carries Qubes' `0510-xsa543.patch` (meta/r43/patches.tsv:23; r43 hvm/grant_table.c checks `type != exp_type`). r44, built from qubes-vmm-xen main 9b0525d (4.22.0-1), does not, and dev-qubes 119f9b8f47 still has the old check (line 49).

Earlier reports: our own 11327-01 (superseded by XSA-543, tracker work/N1-xen-fresh/xsa-mapping.md:12); the gap in the R4.4 package is EXP-U16-01, confirmed and rated `bug:low` by EXP-U16-ver (packaging lag in a development release). Nothing new.
