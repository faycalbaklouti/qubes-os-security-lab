# EXP-U56 covered-clean: Xen 4.19.6 to 4.22.0, guest-reachable code in the Qubes build

Internal lane ledger (not a tracker page). Line numbers are in the 4.22.0 tree unless a row says otherwise.

| Item | Value |
|---|---|
| Trees | `RELEASE-4.19.6` commit `54ee7c511ae7`, `RELEASE-4.22.0` commit `d45d5687f144`; after-release checks against `stable-4.22` `0de4c39a86` (11 Dec), `RELEASE-4.22.1` commit `fca4befacbcc`, `staging` `e1b61f9f54` (14 Dec; still the head at the 15 Dec 09:00Z fetch) |
| Build config | `qubes-vmm-xen` `main` `config` (head `9b0525d`) through `olddefconfig`: `PV32`, `HVM_FEP`, `SHADOW_PAGING`, `MEM_PAGING`, `MEM_SHARING` off; `ALTP2M`, `VM_EVENT`, `VIRIDIAN`, `VMTRACE`, `EVTCHN_FIFO` on; `XENOPROF` removed upstream (`69e8aaf9cc`) |
| Scope | every function changed between the two releases in an object the Qubes config builds: 1,337 functions in 194 files, +12,960 / -6,845 lines (`src/logs/changed-functions.tsv`, per file in `src/logs/scope-files.tsv`) |
| Attackers considered | HVM, PVH and PV qubes; a stub domain (PV, device model of its HVM) that a compromised HVM qube's QEMU controls |
| Not re-read | the 15 MSI, MSI-X and IOMMU files of EXP-U39 (14 of them changed in this range) |
| Evidence tiers | source reading (every row); libFuzzer + ASan harness (`tools/fuzz`: x86 instruction emulator, CPU policy); XTF on nested Qubes labs under KVM (KSM on at L0): 4.19.6-7 on a standing shared lab, 4.22.0-1.18 on a private overlay of the R4.4 base image; an emulated FRED CPU (Bochs) for finding-01; no bare-metal runs |
| Models | every row and every reading step: `anthropic/claude-opus-5-5`; the refusal fallback `ai-gateway/gemini/gemini-4-neon` answered one turn about finding-01's logs and did no source review (message counts per session in `SUMMARY.md`) |

## Verdict classes

Counted by the first words of each verdict in the table below:

| Class | Files |
|---|---|
| Diff read in full ("read in full", "read diff in full") | 64 |
| Changed hunks, commit list or gate read ("read hunks", "read commit list", "read new decode cases", "read:", "read diff:", "gate unchanged") | 68 |
| Not reachable from a qube or stub domain in the Qubes build ("not ...": not built, PVH dom0 only, nested HVM only, vm_event only, host or dom0 only) | 36 |
| EXP-U39 file (read there against staging) | 14 |
| Code moves and new internal helpers, compared with their 4.19.6 origin ("moved", "new") | 12 |

`scripts/gen_covered_clean.py` prints these counts when it builds the table. On 15 Dec 09:10-09:40Z the rows that had shared one grouped verdict (HVM device emulation, CPU set-up, schedulers, PV and arch helpers, common helpers) were re-read file by file and got their own verdicts: 30 more files are read in full, and 5 turned out to be reachable only through vm_event, nested HVM or a dom0 sysctl.

No result meets our claim bar for a public security claim. One finding is held private: finding-01, a defect in Xen's FRED code that is a possible Xen security issue. Xen's own rules for AI assistants send such issues to security@xenproject.org first and nowhere else, so its details stay in `finding-01/` and out of this ledger. One design gap in code that Qubes builds but can't reach (EPT paging-write with the `r_pw` access setting) has a tracker note: `notes/tracker-note-ept-paging-write.md`.

## Cross-file properties checked

| Property | Result | Where |
|---|---|---|
| Lazy FPU removed: no vCPU sees another's FPU registers or CR0.TS | holds. TS is set only by `stts()` for a PV vCPU whose virtual CR0.TS is set, cleared before every XSAVE at switch-out; the new #NM `domain_crash()` is unreachable. Only stale-TS case is VMX `HOST_CR0` at VMCS build, fixed after 4.22.1 (`ab1acd95f4`) | `i387.c` 175-200, `traps.c` 2026-2065, `pv/misc-hypercalls.c` 31-45, `xstate.c` 1002-1080, `hvm/vmx/vmcs.c` |
| Pages are scrubbed before another domain can map them | holds. Deferred scrub keeps pages unassigned until scrubbed; cold scrub ends with `sfence`; CLZERO stride from CPUID. XSA-511 (TLB flush order, old code) is in 4.22.1 | `common/memory.c` 170-224 and 340-396, `common/page_alloc.c` 1108-1145 and 2712-2734, `lib/clear-page.S`, `cpu/common.c` 349-375 |
| Domctls taken out of the domctl lock keep their own XSM checks | holds | `common/domctl.c` 376-590, `arch/x86/domctl.c` 334, 624, 662, 712-719 |
| PV PTE cache-attribute policy unchanged | holds. `l1_disallow_mask()` now uses `cache_flush_permitted()`, which equals the old caps-or-devices test | `mm.c`, `include/asm/iocap.h` 18-23 |
| Speculation-mitigation defaults not weakened | holds. Lazy-FPU option removed (eager forced); model lists keyed on `vfm` with the same model numbers; Xeon Phi cases now take the default "assume vulnerable" | `spec_ctrl.c`, `include/asm/cpufeature.h` 52-63, `include/asm/intel-family.h` |
| New XENVER sub-ops expose nothing new | holds. `commandline2` needs `XSM_PRIV` like `commandline` | `common/kernel.c`, `include/xsm/dummy.h` 752-776 |
| vPCI not reachable from domUs | holds. `X86_EMU_VPCI` only for PVH hwdom; Qubes dom0 is PV | `arch/x86/domain.c` 753-809 |
| FRED (on by default on AMD CPUs with FRED) | dispatch holds: a guest `INT n` is checked against the guest's trap table and never reaches Xen's NMI, #PF or #MC handlers. The ERETU fault path has a defect: finding-01, held private | `traps-setup.c` 387-395, `traps.c` 2275-2680, `x86_64/entry-fred.S` |
| EPT paging-write (`ff10aa9d8f`, new since 4.19.6) | design gap, not reachable in Qubes: `r_pw` grants paging-write without checking the p2m type. Needs altp2m (Tech Preview) or VM introspection (not security supported); neither is enabled for qubes. Xen on the R4.4 lab doesn't list EPT Paging-Write; the other labs run 4.19, which predates it | `mm/p2m-ept.c` 152-161, `mm/mem_access.c` 275-322, `hvm/hvm.c` 4557-4632, `xsm/dummy.h` 562-580 |

## Per-file verdicts

| File | Lines | Reached from | Verdict (4.22.0 line numbers) |
|---|---|---|---|
| `xen/arch/x86/cpu/amd.c` | +188 / -226 | host CPU set-up; guests see it through the policy and mitigations | read commit list and mitigation hunks: AMD-SN-7052 (XSA-490) and AMD-SN-7053/FP-DSS (XSA-488) mitigations, also backported to 4.19.6 (8056c4032f, 60a2c34900); DE_CFG edits folded into amd_init_de_cfg() with the race fix (d0c75dc4c0, f49bbd301b; the XSA-515 Zenbleed fix is Qubes patch 0500 in rdevel); Zenbleed bit set once at boot (5cd1ac1575); SRSO_U/S_NO and SRSO_MSR_FIX (a1746cd443); cpuid_mask_* options dropped |
| `xen/arch/x86/cpu/centaur.c` | +8 / -6 | host CPU set-up | read in full: renames and header order; hygon.c shares the DE_CFG race fix of amd.c |
| `xen/arch/x86/cpu/common.c` | +131 / -262 | host CPU set-up; guests see it through the policy | read commit list: host policy set up earlier; CR0.TS handling (1792bb9a99, the lazy-FPU property above); hot and cold page clearing with the CLZERO stride from CPUID (349-375); CPUID 0x80000021.ecx; per-CPU IDT |
| `xen/arch/x86/cpu/hygon.c` | +4 / -3 | host CPU set-up | read in full: renames and header order; hygon.c shares the DE_CFG race fix of amd.c |
| `xen/arch/x86/cpuid.c` | +143 / -3 | guest CPUID | read in full: hypervisor leaves moved from traps.c unchanged |
| `xen/arch/x86/cpu/intel.c` | +80 / -91 | host CPU set-up; guests see it through the policy and mitigations | read commit list: PB-OPT support (5873740e41); ERMS hidden from Xen's own use when FAST_STRING is off; MONITOR/MWAIT errata workarounds; ARAT from the host policy; constant_tsc model list limited; model checks keyed on VFM; cpuid_mask_* dropped |
| `xen/arch/x86/cpu/intel_cacheinfo.c` | +3 / -3 | host CPU set-up | read in full: CPUID leaf 0x2 EDX output validated (a47b44a8f0) |
| `xen/arch/x86/cpu/mcheck/intel-nonfatal.c` | +1 / -1 | host MCE handling | not guest-reachable |
| `xen/arch/x86/cpu/mcheck/mce_amd.c` | +4 / -3 | host MCE handling | not guest-reachable |
| `xen/arch/x86/cpu/mcheck/mce-apei.c` | +1 / -1 | host MCE handling | not guest-reachable |
| `xen/arch/x86/cpu/mcheck/mce.c` | +34 / -36 | host MCE handling | not guest-reachable |
| `xen/arch/x86/cpu/mcheck/mce_intel.c` | +40 / -40 | host MCE handling | not guest-reachable |
| `xen/arch/x86/cpu/mcheck/mctelem.c` | +18 / -20 | host MCE handling | not guest-reachable |
| `xen/arch/x86/cpu/mcheck/vmce.c` | +1 / -1 | guest vMCE MSRs | read: one line, equivalent with SHADOW_PAGING=n |
| `xen/arch/x86/cpu/microcode/amd.c` | +87 / -69 | dom0 microcode loading | not guest-reachable |
| `xen/arch/x86/cpu/microcode/core.c` | +352 / -317 | dom0 microcode loading | not guest-reachable |
| `xen/arch/x86/cpu/microcode/intel.c` | +35 / -28 | dom0 microcode loading | not guest-reachable |
| `xen/arch/x86/cpu/mtrr/generic.c` | +2 / -3 | host MTRR | not guest-reachable |
| `xen/arch/x86/cpu/mtrr/main.c` | +7 / -5 | host MTRR | not guest-reachable |
| `xen/arch/x86/cpu/mwait-idle.c` | +365 / -220 | host idle | not guest-reachable |
| `xen/arch/x86/cpu-policy.c` | +47 / -24 | guest CPUID policy | read diff in full: OSXSAVE/OSPKE cleared from the raw policy (353-354); ERMS max/default (516-519, 609-613); AMX xstate sizing (220). Fixed after 4.22.0: 0f978ed374 (XSAVES hidden), XSA-525 (TSA-Fill) |
| `xen/arch/x86/cpu/vpmu_amd.c` | +13 / -18 | vPMU | not reachable by default: vpmu off |
| `xen/arch/x86/cpu/vpmu.c` | +9 / -4 | vPMU | not reachable by default: vpmu off |
| `xen/arch/x86/cpu/vpmu_intel.c` | +19 / -21 | vPMU | not reachable by default: vpmu off |
| `xen/arch/x86/domain.c` | +349 / -246 | context switch, PV segments, toolstack vCPU setup | read hunks: __context_switch() saves/restores FPU per vCPU; segment state now in v->arch.pv; FRED GS swap; arch_set_info_guest() rflags & X86_EFLAGS_ALL | MBS (1275, 1299); X86_EMU_VPCI only for PVH hwdom (753-809) |
| `xen/arch/x86/domctl.c` | +177 / -34 | dom0 domctls; device-model sub-ops | read hunks: getpageframeinfo3 xsm_domctl(XSM_PRIV) (334); bind/unbind_pt_irq XSM_DM_PRIV (624, 662); ioport_mapping XSM_DM_PRIV (712) plus ioports_access_permitted(currd) under the caps lock (717-719) |
| `xen/arch/x86/emul-i8254.c` | +6 / -6 | HVM PIT port I/O | read in full: include order only |
| `xen/arch/x86/hvm/asid.c` | +8 / -6 | HVM ASID set-up (host) | read in full: boot-time only (per-CPU enable message, unsigned ASID count); not guest input |
| `xen/arch/x86/hvm/dm.c` | +18 / -13 | stub domain dm_op | read diff in full: XSA-506 buffer-count checks present; set_mem_type array_access_nospec; relocate_memory resume |
| `xen/arch/x86/hvm/dom0_build.c` | +44 / -41 | PVH dom0 only | not reachable: Qubes dom0 is PV |
| `xen/arch/x86/hvm/domain.c` | +4 / -5 | VCPUOP_initialise from HVM/PVH guests, toolstack vCPU set-up | read in full: arch_set_info_hvm_guest() keeps only defined rflags bits plus MBS (197, 248); the shadow CR3 branch is keyed on paging_mode_shadow() (290), never taken with SHADOW_PAGING=n, as before; TSC offset set without the dropped sync flag (315) |
| `xen/arch/x86/hvm/emulate.c` | +125 / -187 | HVM MMIO/PIO emulation | read diff in full: hvmemul_phys_mmio_access() page-span, cache->space and cache->skip checks (1033-1110); linear_read()/linear_write() split at page boundaries; get/put_fpu call vcpu_save_fpu() (2513-2573). Fixed after 4.22.0: XSA-510 (RETRY from internal handlers) |
| `xen/arch/x86/hvm/hvm.c` | +189 / -185 | HVM: CR/MSR intercepts, HVMOPs, nested page faults | read hunks: LASS only with its policy bit; r/o MMIO writes go to handle_mmio; HVM_PARAM_IDENT_PT not guest-settable (4176-4180); HVM_PARAM_ALTP2M read-only (4155); altp2m ops need a mode and nr_altp2m (4619-4632) |
| `xen/arch/x86/hvm/hypercall.c` | +15 / -10 | HVM hypercalls | read in full: map_pirq for any HVM, but physdev_map_pirq() needs XSM_DM_PRIV on the target; setup_gsi (physdev.c 603) and pci_device_reset (drivers/pci/physdev.c 92) XSM_PRIV |
| `xen/arch/x86/hvm/intercept.c` | +3 / -22 | HVM MMIO and port I/O intercepts | read in full: the hvm_io_ops complete() hook had no user in 4.19.6 and is gone from hvm_io_intercept() and hvm_mmio_internal(); hvm_mmio_internal() probes as a write for stdvga (325). Fixed after 4.22.0: XSA-549 (7d42037581, last-byte check) |
| `xen/arch/x86/hvm/io.c` | +0 / -1 | HVM device emulation | read in full: one include removed |
| `xen/arch/x86/hvm/ioreq.c` | +5 / -2 | HVM ioreq servers (stub domain device model) | read in full: arch_vcpu_ioreq_completion() under CONFIG_ARCH_VCPU_IOREQ_COMPLETION, its unreachable default returns false; rdmsr_safe() pointer API (296) |
| `xen/arch/x86/hvm/irq.c` | +10 / -8 | HVM ISA and PCI interrupt routing | read in full: ISA bounds written as < NR_ISA_IRQS (16), the same values as <= 15 (212, 234, 269, 274, 331, 443, 468, 768); explicit break before default (285), no change |
| `xen/arch/x86/hvm/mmio.c` | +123 / -0 | HVM, only with dbgp=xhci share | read in full: length/alignment checks (39, 84); granule check in subpage_mmio_write_emulate() (mm.c) |
| `xen/arch/x86/hvm/monitor.c` | +6 / -1 | vm_event monitor (introspection) | not reachable in Qubes (no monitor ring is set up); read: altp2m index 0 when altp2m is off (267-268), r_pw handled like r for write faults (300) |
| `xen/arch/x86/hvm/mtrr.c` | +42 / -19 | HVM MTRR, pinned cache attributes | read hunks: type-change skipped without cache_flush_permitted while EPT still honours guest MTRRs when an IOMMU is on (p2m-ept.c 512-517): the guest's own memory types only, non-security |
| `xen/arch/x86/hvm/nestedhvm.c` | +3 / -3 | nested HVM only | not reachable in Qubes (nested HVM off); comment and using_vmx()/using_svm() only |
| `xen/arch/x86/hvm/pmtimer.c` | +1 / -0 | HVM ACPI PM1a port I/O | read in full: a break after the last default case (188), no behaviour change |
| `xen/arch/x86/hvm/quirks.c` | +1 / -1 | boot parameter | read in full: int8_t and __ro_after_init only |
| `xen/arch/x86/hvm/svm/asid.c` | +4 / -3 | HVM on AMD | read hunks: renames, X86_ET_* constants, header moves |
| `xen/arch/x86/hvm/svm/emulate.c` | +2 / -2 | HVM on AMD | read hunks: renames, X86_ET_* constants, header moves |
| `xen/arch/x86/hvm/svm/entry.S` | +0 / -1 | HVM on AMD | read hunks: renames, X86_ET_* constants, header moves |
| `xen/arch/x86/hvm/svm/intr.c` | +23 / -4 | HVM on AMD: interrupt injection | read in full: vNMI pending path; NMI-IRET blocking handled by hardware when vNMI is on |
| `xen/arch/x86/hvm/svm/nestedsvm.c` | +12 / -94 | nested HVM only | not reachable in Qubes: vmx/svm hidden from qubes (templates/libvirt/xen.xml), nested HVM off |
| `xen/arch/x86/hvm/svm/svm.c` | +183 / -190 | HVM on AMD: every VM exit | read hunks: vNMI blocking via VMCB fields (502-520); SYSENTER MSRs via VMCB; guest CR2 synced at exit; bus-lock exit credits one lock; lazy FPU removed. Fixed after 4.22.0: 161ee09903 (vNMI cleanbit), 1ad773747d (VMRUN INTR_SHADOW), 4976d036b8 (v8086 IOPL check for INT n), a84650f195 (emulated CR2 write) |
| `xen/arch/x86/hvm/svm/vmcb.c` | +187 / -7 | HVM on AMD: VMCB construction | read hunks: vnmi_enable = cpu_has_svm_vnmi (188); bus-lock intercept (73-74); SYSENTER MSR pass-through (100-102) |
| `xen/arch/x86/hvm/vioapic.c` | +0 / -1 | HVM device emulation | read in full: one include removed |
| `xen/arch/x86/hvm/viridian/viridian.c` | +10 / -10 | HVM qubes (<viridian/>) | read hunks: X86_MODE_* constants, vcpu_yield(), save-record init; XSA-472/475 fixes in both versions |
| `xen/arch/x86/hvm/vlapic.c` | +93 / -73 | HVM: LAPIC MMIO/MSR | read diff in full: lockless ESR (test_and_set_bit / xchg); APIC_VECTOR_VALID; save/restore checks |
| `xen/arch/x86/hvm/vmsi.c` | +3 / -45 | HVM MSI-X table emulation | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/arch/x86/hvm/vmx/entry.S` | +5 / -10 | HVM on Intel | read hunks: asm-goto VMCS accessors keep BUG() on VMfail; entry.S labels |
| `xen/arch/x86/hvm/vmx/intr.c` | +3 / -4 | HVM on Intel | read hunks: asm-goto VMCS accessors keep BUG() on VMfail; entry.S labels |
| `xen/arch/x86/hvm/vmx/vmcs.c` | +149 / -155 | HVM on Intel: VMCS construction | read hunks: EPT paging-write control optional (367), cleared without EPT (1156-1157); HOST_CR0 = read_cr0() at construct time (fixed after 4.22.1 by ab1acd95f4; needs CR0.TS set in the creating vCPU) |
| `xen/arch/x86/hvm/vmx/vmx.c` | +308 / -196 | HVM on Intel: every VM exit | read hunks: lazy FPU removed; vmx_sync_pir_to_irr() rewrite (xchg per PIR word); vmx_pi_update_irte() rc > 0 -> -EILSEQ (425-432); shadow cache-disable code moved (not built). Fixed after 4.22.0: 52d71fc560 (TDX exits) |
| `xen/arch/x86/hvm/vmx/vvmx.c` | +32 / -38 | nested HVM only | not reachable in Qubes (nested HVM off) |
| `xen/arch/x86/hvm/vpic.c` | +10 / -16 | HVM 8259 PIC port I/O | read in full: vpic_get_priority() uses __builtin_ctz(ror8()) instead of inline asm (59), the same result for the 3-bit priority_add a guest can set (153, 208, 276, 284). ror8() shifts left by 8 - shift, which is negative (undefined in C) for 9-15; only a toolstack restore record can carry such a value, because vpic_load() doesn't check the 4-bit field, and every use masks the result with & 7 (75, 266): dom0 input, non-security. The ICW1 EOI loop is for_each_set_bit (232) |
| `xen/arch/x86/hvm/vpt.c` | +3 / -4 | HVM periodic timers | read in full: static, fallthrough annotation, NR_ISA_IRQS rename (494) |
| `xen/arch/x86/hypercall.c` | +7 / -4 | hypercall continuations (all guests) | read in full: multicall continuation arguments bounded by ARRAY_SIZE with array_access_nospec (44-48); the sixth register slot is gone and an unknown index ends in bad_fmt, which crashes the domain (72, 88, 98-103); the format strings are Xen's own, not guest input |
| `xen/arch/x86/i387.c` | +36 / -179 | every vCPU context switch | read in full: eager FPU only. vcpu_restore_fpu() XRSTORs XSTATE_ALL and sets TS only for a PV vCPU with vCR0.TS (185-186); vcpu_save_fpu() clears TS before every XSAVE (198). No path carries TS or register state to another vCPU |
| `xen/arch/x86/irq.c` | +80 / -58 | pirq/MSI mapping | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/arch/x86/lib/clear-page.S` | +60 / -0 | page clearing and scrubbing | moved from arch/x86 (ebddf34aab); clear_page_cold ends with sfence on both paths; CLZERO stride from CPUID, capped at 128 (cpu/common.c 349-375) |
| `xen/arch/x86/lib/copy-guest.c` | +152 / -0 | every guest-memory copy | moved from usercopy.c (7370966d1c): differs from 4.19.6 only by asm_inline |
| `xen/arch/x86/lib/copy-page.S` | +62 / -0 | Xen internal | moved from arch/x86 (ebddf34aab) |
| `xen/arch/x86/lib/copy-unsafe.c` | +22 / -0 | Xen internal | moved out of usercopy.c (7370966d1c) |
| `xen/arch/x86/lib/cpu-policy/copy-from-buffer.c` | +238 / -0 | toolstack policy (de)serialisation | moved from xen/lib/x86 (copy_to/from_buffer identical; policy.c also compares vendor); 6 h libFuzzer per version |
| `xen/arch/x86/lib/cpu-policy/copy-to-buffer.c` | +204 / -0 | toolstack policy (de)serialisation | moved from xen/lib/x86 (copy_to/from_buffer identical; policy.c also compares vendor); 6 h libFuzzer per version |
| `xen/arch/x86/lib/cpu-policy/cpuid.c` | +333 / -0 | toolstack policy (de)serialisation | moved from xen/lib/x86 (copy_to/from_buffer identical; policy.c also compares vendor); 6 h libFuzzer per version |
| `xen/arch/x86/lib/cpu-policy/policy.c` | +57 / -0 | toolstack policy (de)serialisation | moved from xen/lib/x86 (copy_to/from_buffer identical; policy.c also compares vendor); 6 h libFuzzer per version |
| `xen/arch/x86/lib/generic-hweightl.c` | +75 / -0 | Xen internal | moved arch_generic_hweightl() (b85c5260ee) |
| `xen/arch/x86/lib/memcpy.S` | +20 / -0 | Xen internal | moved from arch/x86 (54ad9eb26a); memcpy avoids REP MOVSB on Zen3/4 (cb3ae9445a), a speed change |
| `xen/arch/x86/lib/memset.S` | +30 / -0 | Xen internal | moved from arch/x86 (54ad9eb26a); memcpy avoids REP MOVSB on Zen3/4 (cb3ae9445a), a speed change |
| `xen/arch/x86/lib/scrub-page.S` | +38 / -0 | page clearing and scrubbing | moved from arch/x86 (ebddf34aab); clear_page_cold ends with sfence on both paths; CLZERO stride from CPUID, capped at 128 (cpu/common.c 349-375) |
| `xen/arch/x86/mm/altp2m.c` | +41 / -34 | HVM p2m helpers | read hunks: CONFIG_ALTP2M/VM_EVENT guards, nr_altp2m bounds; altp2m and mem_access need toolstack setup; MEM_PAGING and MEM_SHARING not built |
| `xen/arch/x86/mm.c` | +343 / -159 | PV MMU, memory ops | read diff in full: l1_disallow_mask() now !cache_flush_permitted(d), equal to the old caps/pdevs test (iocap.h 18-23); l*e_read/l*e_write still read_atomic/write_atomic (page.h 19-35); validate_page() error path same outcomes; vcpumask_to_pcpumask() keeps the max_vcpus bound; sub-page r/o MMIO (dbgp=xhci only). After 4.22.0: XSA-516, 1014880cb6 (2019 code, PV with IOMMU = dom0 only) |
| `xen/arch/x86/mm/hap/hap.c` | +44 / -15 | HVM: HAP, dirty VRAM (stub domain) | read hunks: NPT flush deferral (e1604ea827) uses the EPT rule (flush on unlock, sync flush in p2m_free_ptp); hap_track_dirty_vram() logic unchanged |
| `xen/arch/x86/mm/hap/nested_hap.c` | +5 / -1 | nested HVM only | not reachable in Qubes |
| `xen/arch/x86/mm/mem_access.c` | +17 / -48 | HVM p2m helpers | read hunks: CONFIG_ALTP2M/VM_EVENT guards, nr_altp2m bounds; altp2m and mem_access need toolstack setup; MEM_PAGING and MEM_SHARING not built |
| `xen/arch/x86/mm/p2m-basic.c` | +7 / -6 | HVM p2m helpers | read hunks: CONFIG_ALTP2M/VM_EVENT guards, nr_altp2m bounds; altp2m and mem_access need toolstack setup; MEM_PAGING and MEM_SHARING not built |
| `xen/arch/x86/mm/p2m.c` | +106 / -11 | HVM p2m | read hunks: p2m_remove_entry() stricter; paging_mark_pfn_clean() when M2P entries are dropped (572, 1135, 1157); p2m_memory_type_changed() returns bool (135). Fixed after 4.22.0: XSA-535, 8d8d8662dd/4565af2182 |
| `xen/arch/x86/mm/p2m-ept.c` | +20 / -11 | HVM on Intel: EPT | read hunks: paging-write bit 58, access bits moved to 59-62 (vmx.h 37-38); pw set only for access r_pw (155-161), which no Qubes setup uses (design note in SUMMARY); EMT guards unchanged (495-517) |
| `xen/arch/x86/mm/p2m-pod.c` | +13 / -14 | HVM PoD (memory < maxmem) | read diff in full: has_arch_pdevs || has_arch_io_resources (341, 1405); p2m_tlb_flush_sync() before p2m_pod_cache_add() kept (660, 817, 984) |
| `xen/arch/x86/mm/p2m-pt.c` | +2 / -0 | HVM p2m helpers | read hunks: CONFIG_ALTP2M/VM_EVENT guards, nr_altp2m bounds; altp2m and mem_access need toolstack setup; MEM_PAGING and MEM_SHARING not built |
| `xen/arch/x86/mm/paging.c` | +33 / -55 | log-dirty | read diff in full: clean path never allocates; continuation XSM_PRIV |
| `xen/arch/x86/msr.c` | +83 / -11 | guest RDMSR/WRMSR | read diff in full: Xen hypercall-page MSR moved from traps.c with the same PGT_writable_page check |
| `xen/arch/x86/pci.c` | +16 / -0 | boot | read in full: pci_setup() runs at boot; not guest input |
| `xen/arch/x86/physdev.c` | +34 / -1 | PHYSDEVOPs (stub domains) | read hunks: setup_gsi XSM_PRIV (603); HVM map_pirq gated by XSM_DM_PRIV. Fixed after 4.22.0: ff96796d2e (PIRQ gating, 2017 code) |
| `xen/arch/x86/pv/callback.c` | +2 / -2 | PV set_trap_table | read in full: X86_NR_VECTORS renamed X86_IDT_VECTORS (256), same size (350, 396) |
| `xen/arch/x86/pv/descriptor-tables.c` | +5 / -7 | PV update_descriptor (GDT and LDT entries) | read in full: do_update_descriptor() takes the raw 64-bit value (288-291); 0xff000000U suffix in check_descriptor() (216); same checks |
| `xen/arch/x86/pv/dom0_build.c` | +71 / -52 | dom0 build only | not guest-reachable (boot) |
| `xen/arch/x86/pv/domain.c` | +32 / -14 | PV domain/vCPU setup | read hunks: per-domain L3 no longer pre-populated (toolstack-order bug fixed by df16b967d4, libxl unaffected); FRED toggle_guest_mode; physaddr_bitsize now d->arch.pv (289) |
| `xen/arch/x86/pv/emulate.c` | +11 / -3 | PV descriptor reads for emulation | read in full: get_unsafe() through a typed pointer (32-38), U suffix (47), break after domain_crash() (130); same results |
| `xen/arch/x86/pv/emul-inv-op.c` | +2 / -1 | PV forced invalid op | read in full: signature literal split into two strings, the same five bytes (30) |
| `xen/arch/x86/pv/emul-priv-op.c` | +89 / -62 | PV privileged-op emulation (stub domains) | read hunks: WBINVD/WBNOINVD ignored without cache_flush_permitted (1218-1235); soft_rdtsc() for vtsc (880, 940); FRED-aware GS MSRs; vPMU MSRs only with vpmu enabled (off by default) |
| `xen/arch/x86/pv/grant_table.c` | +1 / -0 | PV grant mappings | read in full: one include added |
| `xen/arch/x86/pv/hypercall.c` | +4 / -3 | PV hypercall entry | read in full: eax initialised for clang (24), asmlinkage, include moves |
| `xen/arch/x86/pv/iret.c` | +5 / -3 | PV IRET | read diff in full: rflags & X86_EFLAGS_ALL & ~IOPL | IF | MBS (83-85, 147-148); 4.19.6 masked only IOPL and VM |
| `xen/arch/x86/pv/misc-hypercalls.c` | +41 / -31 | PV segment-base and FPU hypercalls | read diff in full: canonical check for FS/GS bases (181); FRED GS swap (198); do_fpu_taskswitch() (31-45) |
| `xen/arch/x86/pv/mm.c` | +5 / -4 | PV LDT shadow mapping | read diff in full: pv_map_ldt_shadow_page() maps with __PAGE_HYPERVISOR_RW, not guest PTE flags (hardening) |
| `xen/arch/x86/pv/ro-page-fault.c` | +78 / -3 | PV r/o MMIO and MMCFG emulation | read diff in full: handlers moved from mm.c; natural alignment and CR2 match; sub-page writes via granule bitmap |
| `xen/arch/x86/pv/traps.c` | +51 / -20 | PV event injection | read diff in full: pv_inject_callback() for FRED SYSCALL/SYSENTER uses the guest's registered callbacks; int80/int82 gates moved to gen-idt.h |
| `xen/arch/x86/spec_ctrl.c` | +91 / -188 | every guest (mitigation defaults) | read diff in full: no default weakened; lazy-FPU option removed (eager forced); model switches on vfm with the same model numbers (cpufeature.h 52-63, intel-family.h). Fixed after 4.22.0: XSA-525 |
| `xen/arch/x86/time.c` | +290 / -144 | PV/HVM time | read hunks: stime2tsc() negative-delta skip; large positive delta still unsaturated (EXP-U19-ver-02) |
| `xen/arch/x86/traps.c` | +907 / -529 | every exception from guests | read hunks: #NM domain_crash only with vCR0.TS clear, unreachable by the TS bookkeeping (2048-2053). FRED entry_from_pv/entry_from_xen read line by line (2275-2490, 2591-2680): guest INT n checked against the guest trap table, event types not forgeable, fatal arms unreachable from PV64. The ERETU fault path has a defect: finding-01, held private for the Xen security team |
| `xen/arch/x86/traps-setup.c` | +526 / -0 | boot/AP bring-up | read in full: FRED only on FRED CPUs, default on only for AMD (387-395); IDT DPLs match 4.19.6 |
| `xen/arch/x86/vm_event.c` | +7 / -4 | vm_event (introspection) | not reachable in Qubes (no vm_event ring); CONFIG_ALTP2M and CONFIG_VMTRACE guards |
| `xen/arch/x86/x86_64/entry-fred.S` | +73 / -0 | every PV entry/exit under FRED | read in full (73 lines): R3/R0 entry points, eretu_exit_to_guest, eretu_error_dom_crash |
| `xen/arch/x86/x86_64/entry.S` | +126 / -81 | every PV entry/exit | read hunks: restore_all_guest switches to eretu_exit_to_guest under FRED; nmi_exit_to_guest factored out; exception_with_ints_disabled recovery keyed on iret_to_guest (953-966) |
| `xen/arch/x86/x86_64/mm.c` | +11 / -24 | boot, memory hotplug | read diff: trampoline mapping, physaddr_bitsize moved to pv/domain.c, node_present_pages on hotplug (dom0 only) |
| `xen/arch/x86/x86_emulate/0f01.c` | +18 / -17 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/0fc7.c` | +5 / -12 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/blk.c` | +4 / -21 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/decode.c` | +19 / -31 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/fpu.c` | +5 / -0 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/private.h` | +29 / -12 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/x86_emulate.c` | +175 / -224 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/x86_emulate/x86_emulate.h` | +10 / -20 | HVM/PV instruction emulation | read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes |
| `xen/arch/x86/xstate.c` | +70 / -49 | HVM/PV XSETBV, context switch | read in full: handle_xsetbv() XRSTORs newly enabled components from the vCPU's own area (init state), restores only the current vCPU's TS (1012-1080) |
| `xen/common/bitmap.c` | +43 / -34 | domctl and sysctl bitmaps (dom0) | read diff in full: bitmap_to_xenctl_bitmap() copies straight from the bitmap on little-endian, all but the last byte, then the masked last byte read inside the bitmap (cba90ddee0 fixes the over-read of the interim version); the only callers are domctls and sysctls (dom0) |
| `xen/common/bug.c` | +1 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/compat/memory.c` | +2 / -2 | compat hypercalls (32-bit HVM) | read diff in full: mechanical |
| `xen/common/compat/multicall.c` | +9 / -5 | compat hypercalls (32-bit HVM) | read diff in full: mechanical |
| `xen/common/core_parking.c` | +11 / -7 | dom0 sysctl, hypfs, platform ops, debug keys | read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks |
| `xen/common/cpu.c` | +1 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/domain.c` | +450 / -109 | domain lifecycle, VCPUOPs | read hunks: domain state bitmap (XSM_XS_PRIV, VIRQ_DOM_EXC handler only); stash refused at first unpause (1721-1731); struct allocators moved to common code (324-360). Fixed after 4.22.0: 1fd2880714 (runstate NULL) |
| `xen/common/domctl.c` | +127 / -137 | domctls (dom0; device-model sub-ops) | read diff in full: every sub-op handled before xsm_domctl() has its own XSM check (376-590) |
| `xen/common/domid.c` | +98 / -0 | toolstack | not guest-reachable: new domain ID allocator for XEN_DOMCTL_createdomain (XSM_PRIV) |
| `xen/common/event_channel.c` | +99 / -24 | EVTCHNOPs from all guests | read diff in full: global VIRQs bindable only by their handler (-EBUSY); XSA-496 fix present |
| `xen/common/grant_table.c` | +46 / -27 | GNTTABOPs from all guests | read diff in full: cache_flush not built on x86; set_version fix unreachable with max_version=1; xvmalloc. Fixed after 4.22.0: XSA-517, XSA-523 (Qubes patches 0501/0502 in rdevel) |
| `xen/common/hypfs.c` | +1 / -0 | dom0 sysctl, hypfs, platform ops, debug keys | read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks |
| `xen/common/irq.c` | +12 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/kernel.c` | +76 / -43 | XENVER from all guests | read diff in full: new *2 sub-ops; commandline2 needs XSM_PRIV like commandline (dummy.h 752-776); 64 KiB cap |
| `xen/common/keyhandler.c` | +13 / -6 | dom0 sysctl, hypfs, platform ops, debug keys | read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks |
| `xen/common/lzo.c` | +0 / -22 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/memory.c` | +171 / -13 | XENMEM_* from all guests and stub domains | read diff in full: deferred scrub with stash clean (170-224, 340-396); add_to_physmap backward overlap clean. Fixed after 4.22.0: XSA-535 (guest_remove_page order), XSA-511 |
| `xen/common/multicall.c` | +2 / -2 | multicall from all guests | read in full: nr_calls is unsigned long (d2bbb0d455), but the continuation still passes the remaining count with the 'i' format (124), so a count above 2^32 is cut to 32 bits at the first preemption: the caller's own batch only, for counts the commit calls bogus; non-security, no note |
| `xen/common/numa.c` | +47 / -9 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/page_alloc.c` | +306 / -75 | page allocation and scrubbing | read diff in full: need_scrub pages scrubbed unless MEMF_no_scrub; MEMF_keep_scrub pages not assigned before scrub (1108-1145, 2712-2734); dying domains' pages scrubbed. Fixed after 4.22.0: XSA-511 (old code) |
| `xen/common/pdx.c` | +380 / -35 | boot-time PDX setup | not guest-reachable; merge bug fixed in staging c161c11875 (compression disabled with a warning) |
| `xen/common/percpu.c` | +123 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/radix-tree.c` | +9 / -10 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/random.c` | +1 / -1 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/rangeset.c` | +13 / -1 | iomem and ioport permission sets | read in full: new rangeset_subtract() (400-410), used only by the dom0 IOMMU identity-map set-up (drivers/passthrough/x86/iommu.c 507) |
| `xen/common/rcupdate.c` | +1 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/sched/core.c` | +72 / -33 | SCHEDOPs from all guests, scheduler domctls | read hunks: watchdog id in the low bits of the page-aligned struct domain (BUILD_BUG_ONs); vcpu_runstate_get() under a sequence counter; exec-state barriers moved; the XSM scheduler_op hook dropped (3ba374d388: its dummy version was XSM_HOOK, which allows everything, and the domctl stays gated by xsm_domctl() with XSM_PRIV); getvcpuaffinity return value |
| `xen/common/sched/cpupool.c` | +10 / -1 | cpupool sysctl (dom0) | not guest-reachable: sysctl wrapping, warning fix |
| `xen/common/sched/credit2.c` | +27 / -16 | default scheduler | read diff in full: includes, a local cpu_nr_siblings() helper, burn_credits() made static, CONFIG_SYSCTL guards; the csched2_runtime() fix (ae648e9f80) is in 4.19.6 too (2400a17c67) |
| `xen/common/sched/credit.c` | +10 / -2 | credit scheduler (not the default) | read diff in full: csched_tick() returns early when its per-CPU data is gone, for the race with a scheduler switch (dca917bff4); CONFIG_SYSCTL guards |
| `xen/common/sched/null.c` | +0 / -2 | null scheduler (not the default) | read in full: header comment only; the failed-creation fix (54fe207f29) is in 4.19.6 too (f6b37861bc) |
| `xen/common/sched/rt.c` | +76 / -16 | RTDS scheduler (not the default; dom0 sets its parameters) | read diff in full: budget refill with extratime, replq assert, priority_level wraparound, putinfo period and budget checks (eec1a570c0) |
| `xen/common/shutdown.c` | +3 / -2 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/softirq.c` | +3 / -1 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/spinlock.c` | +3 / -0 | dom0 sysctl, hypfs, platform ops, debug keys | read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks |
| `xen/common/symbols.c` | +86 / -16 | dom0 sysctl, hypfs, platform ops, debug keys | read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks |
| `xen/common/sysctl.c` | +3 / -1 | dom0 sysctl, hypfs, platform ops, debug keys | read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks |
| `xen/common/time.c` | +4 / -9 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/timer.c` | +1 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/unlzma.c` | +2 / -2 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/unlzo.c` | +12 / -5 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/version.c` | +40 / -19 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/virtual_region.c` | +1 / -0 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/vmap.c` | +80 / -14 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/common/vm_event.c` | +4 / -2 | vm_event domctl (dom0) | not reachable in Qubes (no vm_event ring); invalid-domain check added (6a884750f3) |
| `xen/common/wait.c` | +9 / -13 | common helpers | read commit list: internal helpers, boot-time code or decompressors; no guest input |
| `xen/drivers/char/console.c` | +288 / -217 | console_io | gate unchanged: dummy xsm_console_io() is_console or XSM_PRIV |
| `xen/drivers/passthrough/amd/iommu_acpi.c` | +36 / -37 | host IOMMU setup (ACPI) | not guest-reachable at runtime. Fixed after 4.22.0: XSA-524 (device table size), 574bb7cc05 (IVMD read/write swap, 2011 code, no 4.19 backport) |
| `xen/drivers/passthrough/amd/iommu_cmd.c` | +6 / -6 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/amd/iommu_detect.c` | +13 / -14 | host IOMMU setup (ACPI) | not guest-reachable at runtime. Fixed after 4.22.0: XSA-524 (device table size), 574bb7cc05 (IVMD read/write swap, 2011 code, no 4.19 backport) |
| `xen/drivers/passthrough/amd/iommu_init.c` | +41 / -40 | host IOMMU setup (ACPI) | not guest-reachable at runtime. Fixed after 4.22.0: XSA-524 (device table size), 574bb7cc05 (IVMD read/write swap, 2011 code, no 4.19 backport) |
| `xen/drivers/passthrough/amd/iommu_intr.c` | +39 / -40 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/amd/iommu_map.c` | +17 / -31 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/amd/pci_amd_iommu.c` | +24 / -26 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/ats.c` | +5 / -7 | IOMMU core | read diff in full: equivalent ATS enable; keyhandler moved |
| `xen/drivers/passthrough/iommu.c` | +4 / -3 | IOMMU core | read diff in full: equivalent ATS enable; keyhandler moved |
| `xen/drivers/passthrough/msi.c` | +3 / -0 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/pci.c` | +120 / -34 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/vtd/intremap.c` | +54 / -95 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/vtd/iommu.c` | +68 / -96 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/vtd/qinval.c` | +103 / -6 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/vtd/quirks.c` | +8 / -9 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/x86/hvm.c` | +8 / -5 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/passthrough/x86/iommu.c` | +8 / -9 | passthrough | EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated |
| `xen/drivers/pci/pci.c` | +21 / -8 | PCI core | read diff in full: capability walks TTL-bounded; extended caps need ext_cfg |
| `xen/drivers/pci/physdev.c` | +57 / -2 | PHYSDEVOP_pci_device_reset | read in full: xsm_resource_setup_pci(XSM_PRIV) (92) |
| `xen/drivers/vpci/cap.c` | +421 / -0 | PVH dom0 only | not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809) |
| `xen/drivers/vpci/header.c` | +25 / -110 | PVH dom0 only | not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809) |
| `xen/drivers/vpci/msi.c` | +64 / -3 | PVH dom0 only | not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809) |
| `xen/drivers/vpci/msix.c` | +65 / -58 | PVH dom0 only | not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809) |
| `xen/drivers/vpci/rebar.c` | +176 / -0 | PVH dom0 only | not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809) |
| `xen/drivers/vpci/vpci.c` | +109 / -57 | PVH dom0 only | not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809) |

## After 4.22.0: what the R4.4 development build lacks

`xen-hypervisor-4.22.0-1.18` is 4.22.0 plus the Qubes queue and the XSA-515 and XSA-523 patches. 4.22.1 brings XSA-509, 510, 511, 516, 517, 518, 524, 525 and 535 and twelve non-advisory fixes; XSA-542, 543 and 548-551 and five non-advisory fixes are newer than 4.22.1. Details and the per-commit table: `notes/tracker-note-rdevel-xen-4.22.md`. Every XSA fix after 4.22.0 has a `stable-4.19` backport, except XSA-519/520 and 437/519 (Arm or grant cache flush, not built on x86) and XSA-514 (C xenstored live update). XSA-544 and XSA-546 (Qubes "Yes", QSB-129) are Linux driver advisories, not hypervisor fixes.

## XTF

Same runner on both versions (`scripts/xtf-run.py`): the four categories `xtf-runner` runs by default (functional, utility, special, xsa; in-development left out), one throwaway domain per test named `e2e-exp-u56-xtf-<env>-<test>`, result from `xl console` or, when the console attach lost the race, from the xenconsoled log. Qubes dom0 has no QEMU, so HVM-environment tests boot as PVH (the binaries carry `XEN_ELFNOTE_PHYS32_ENTRY`). A first run that booted them as HVM failed to create every HVM test ("device model did not start: -3"); its results are kept in `xtf-results/results-4.19.6-7-run1-hvm-as-hvm.json`.

| Version | Host | boot_id | Window (UTC) | SUCCESS | SKIP | CREATE-FAILED | FAILURE | ERROR | NO-RESULT |
|---|---|---|---|---|---|---|---|---|---|
| `xen-hypervisor-4.19.6-7` | standing shared lab | `bc0c5942-3438-4f30-a797-90a308f0e0b7` | 04:14:04-04:14:54 | 88 | 27 | 27 | 1 | 1 | 3 |
| `xen-hypervisor-4.22.0-1.18` | private R4.4 overlay on aws4 | `af9dff9f-c08a-490b-bf41-d0ad8647aa9f` | 04:14:04-04:16:15 | 88 | 27 | 27 | 1 | 1 | 3 |

All 147 test instances give the same result on both versions. The non-SUCCESS results have the same cause on both:

| Tests | Result | Cause |
|---|---|---|
| 13 `pv32pae-*` in the XSA set, 9 in the others | CREATE-FAILED | `CONFIG_PV32` off in the Qubes build |
| 3 `invlpg~shadow`, 2 `xsa-168~shadow`/`xsa-173~shadow` | CREATE-FAILED | `CONFIG_SHADOW_PAGING` off |
| `hvm32-fep` | FAILURE | the test checks for the forced-emulation prefix; `CONFIG_HVM_FEP` off |
| `pv64-xsa-255` | ERROR | needs grant table v2; Qubes caps the grant version at 1 |
| `hvm32-xsa-472-1/2/3` | NO-RESULT (#GP in the test) | Viridian MSRs, which a PVH guest doesn't have |
| 22 tests (`fep`-dependent parts of cpuid, cpuid-faulting, swint-emulation, umip, fpu-exception-emulation and similar) | SKIP | they print that the forced-emulation prefix isn't available, or end after their non-FEP part |
| 5 tests | SKIP | PV superpages not available, linear page tables disallowed, no HPET in a PVH guest, DBEXT not on this CPU, and xsa-462's own "probably not vulnerable" skip |

Every XSA that XTF probes (newest XSA-472) is fixed in `RELEASE-4.19.6` (git history checked before running the XSA set on the shared lab). finding-01 has three XTF tests of its own (`pv-ldt-return`, `pv-ldt-return-2vcpu`, and `pv-ldt-return-xdom` with `pv-pf-spin`), kept in `finding-01/poc/`. No other candidate needed one: the only design gap needs a CPU feature the labs don't expose and an altp2m or introspection setup Qubes doesn't use.

## Fuzzing

Xen's own harnesses from `tools/fuzz`, built with clang, libFuzzer and ASan (no UBSan) from the `RELEASE-4.19.6` and `RELEASE-4.22.0` trees (`fuzz/fuzz-build.sh`). The instruction-emulator harness is upstream's `libfuzzer-harness`, with its make rule added to 4.19.6, which predates it. The CPU-policy fuzzer is a small libFuzzer wrapper around `check_policy()` from upstream's AFL harness. Host aws3, boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, KSM on (it doesn't change a fuzzing result). Fork mode, 7 jobs for the emulator and 1 for the policy fuzzer per version, about 6 hours each; the emulator campaigns were restarted twice from their saved corpora (incidents in `SUMMARY.md`).

| Campaign | Fuzzing time (s) | Executions | Coverage (edges) | Features | Corpus | Crashes | Timeouts | OOMs |
|---|---|---|---|---|---|---|---|---|
| emulator, 4.19.6 | 21,570 | 301,589,323 | 17,567 | 18,260 | 9,396 | 0 | 3 | 0 |
| emulator, 4.22.0 | 21,570 | 360,715,999 | 18,381 | 18,662 | 9,703 | 0 | 4 | 0 |
| CPU policy, 4.19.6 | 21,620 | 3,782,575,727 | 367 | 289 | 47 | 0 | 0 | 10 |
| CPU policy, 4.22.0 | 21,656 | 3,710,613,219 | 354 | 274 | 48 | 0 | 0 | 6 |

No crash in either version. The 13 timeout artifacts that libFuzzer kept (5 and 8) each finish in under 0.031 s with exit code 0 and no sanitizer report when run alone on both builds (`fuzz/triage/final/summary.txt`), so they came from host load during the run. The OOMs come from the wrapper: upstream's `check_policy()` frees `leaves` but never `msrs` (48 bytes per call, `tools/fuzz/cpu-policy/afl-policy-fuzzer.c` 25 and 86, unchanged in staging). That doesn't matter under the AFL main it was written for, but a fork-mode job of about 32 million runs reaches the 2,560 MB RSS limit. The saved OOM artifact is the empty input, which runs cleanly alone. The 4.22.0 emulator harness reaches more edges, which fits the new decoder cases. Corpora, logs, statistics and triage: `fuzz/fuzz-pack.tgz` (sha256 `6288ffa71fa3d020155a2093c6d5e90258c23c4104b2b87d0cb09cedb1320d5e`) and `fuzz/stats.md`.

## Live checks

The private overlay `u56x` of the R4.4 base image (aws4, 4 vCPU, 12 GiB, KSM on at L0, L0 boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`) was booted three times: for the 4.22.0 XTF run above (dom0 boot_id `af9dff9f-c08a-490b-bf41-d0ad8647aa9f`), at 05:36-05:38Z for the finding-01 probe `pv-ldt-return` (dom0 boot_id `4db99a0d-f687-440f-bfb2-7e1ef7bfe266`: SUCCESS with `Using IDT event delivery`), and at 07:10-07:12Z only to copy the R4.4 dom0 kernel `6.18.66-2.qubes.33.fc41`, its modules and the Xen 4.22 tools for the two-domain run in Bochs (dom0 boot_id `9f96bc69-d0e8-4cbd-a727-9783bcac3086`). The same probe passed on the shared 4.19.6-7 lab at 04:54Z. None of these CPUs has FRED, so finding-01's three arms (stock, line swapped, swapped back) and the IDT controls ran on an emulated FRED CPU instead: Bochs on aws3, results in `finding-01/report.md`.

On the R4.4 overlay, Xen doesn't list "EPT Paging-Write" among the supported VMX features (`xtf-results/u56x/vmx-features.txt`, filtered for EPT, HAP and paging-write lines; the string is printed by `vmcs.c` line 200 when present), so the `r_pw` path can't be exercised there. The other labs run Xen 4.19, which predates the feature.

## Cleanup

- `u56x`: dom0 powered off 04:20:24Z, QEMU gone, `/srv/e2e/u56x` removed; aws4 back to 3/5 private labs.
- Standing shared lab: `/root/e2e-exp-u56-xtf` removed, 0 `e2e-exp-u56-*` domains, the 120 xenconsoled logs with prefix `guest-e2e-exp-u56-xtf-` removed.
