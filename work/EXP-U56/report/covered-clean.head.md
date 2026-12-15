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

