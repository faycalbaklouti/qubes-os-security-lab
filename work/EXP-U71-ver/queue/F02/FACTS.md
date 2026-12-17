# Fact sheet: FRED PV entry/exit skip the speculation controls; `spec-ctrl=ibpb-entry` leaves PV guests with no IBPB

Internal record for the judge, the council and any clean-context rewrite. Every line is backed by a file in this lane
(`EXP-U71-ver`), named in brackets. Verifier: Claude Opus 5.5 (this lane). Finder: Gemini 4 Neon (EXP-U71, finding-02).

## Symptom and who hits it
- With FRED event delivery in use, Xen runs none of the speculation-control actions it configures for entries from and
  exits to PV guests. [source: staging bc0508cfb96d `xen/arch/x86/x86_64/entry-fred.S` 13-54, `entry.S` 181-184;
  disassembly `logs/objdump-fred-paths.txt`; counts in `logs/runs-summary.txt`]
- With `spec-ctrl=ibpb-entry` (the plain boolean, which also covers dom0; docs: "If it is necessary to protect dom0 too,
  boot with `spec-ctrl=ibpb-entry`"), `ibpb_calculations()` also turns off IBPB on context switch
  (`opt_ibpb_ctxt_switch = !(opt_ibpb_entry_hvm && opt_ibpb_entry_pv)`, `spec_ctrl.c` 1138-1139), because entry IBPB is
  supposed to cover it. Under FRED the entry IBPB never runs, so a PV guest gets no IBPB at all: none on its entries to Xen,
  none when Xen switches to another vCPU (`domain.c` 2277: `if ( opt_ibpb_ctxt_switch ) spec_ctrl_new_guest_context();`).
- Boot log is the same with fred=0 and fred=1 and keeps advertising the PV actions:
  `Other: VERW BRANCH_HARDEN` (no `IBPB-ctxt`), `Support for PV VMs: MSR_SPEC_CTRL VERW IBPB-entry`. [runs `spec-entry-*-ibpb-entry`]

## Security grounds (four slots)
- Attacker: an unprivileged PV guest (its kernel or its user space): in Qubes OS a compromised stub domain or a qube the
  user switched to PV.
- Boundary: branch-predictor isolation between domains on one CPU. Xen's design issues IBPB on entry from PV guests or on
  context switch to keep one domain's branch training from steering the next domain (and Xen). Precedent class: XSA-479
  "x86: incomplete IBPB for vCPU isolation".
- Precondition: FRED in use (default on AMD CPUs with FRED in 4.22, documented "fully supported on AMD hardware"; opt-in
  fred=1 on Intel, tech preview, not security supported; off by default in 4.21.x) and `spec-ctrl=ibpb-entry` on the
  command line (not a default on any CPU we know of with FRED; see the AMD default below).
- Shown (emulated FRED CPU only): zero IBPB writes on PV entries under FRED against one per entry under IDT, on the same
  binary; context-switch IBPB disabled per the boot log. Not shown: any leak; real hardware; AMD.

## What the default configurations lose (by source, not run on real hardware)
- AMD with FRED (Zen 6 and later), default options: `ibpb_calculations()` selects IBPB-on-entry for PV only without
  BTC_NO, or without SRSO_NO and SRSO_US_NO (with IBPB_BRTYPE); upstream's comment in `spec_ctrl_asm.h` 253-257: "This is
  not needed on Zen5 and later parts when SRSO_U/S_NO is enumerated". RSB stuffing for PV is off with SMEP, PV32 off (FRED
  turns PV32 off) and a full-width RSB; MSR_SPEC_CTRL for PV and the BHB sequence are Intel-only. So by Xen's own logic a
  Zen-6-class CPU selects none of the PV entry actions and keeps IBPB-ctxt: nothing is lost by default. Real Zen 6 CPUID
  enumeration not checked.
- Intel with fred=1 (tech preview): PV MSR_SPEC_CTRL switching (`MSR_SPEC_CTRL` 2004 writes per 1000 hypercalls under IDT,
  0 under FRED) and VERW on exit to PV are skipped by default. Xen's own value (IBRS, STIBP, BHI_DIS_S on the emulated CPU)
  then stays loaded while the PV guest runs, so the guest's own MSR_SPEC_CTRL choice (for example SSBD) is never applied.
  Upstream: "Support on Intel is still not yet complete. Leave it as tech preview and not security supported."
  (commit 286059a3bbc7).
- `xpti=1`, `spec-ctrl=rsb=pv`, `verw=pv`, `bhb-entry=pv`: silently not executed under FRED. No impact where the hardware
  doesn't need them (every FRED CPU is RDCL_NO, so XPTI protects nothing there).

## Mechanism (staging bc0508cfb96d)
- `entry_FRED_R3` (`entry-fred.S` 13-33): PUSH_AND_CLEAR_GPRS, `call entry_from_pv`, then test_all_events; no
  SPEC_CTRL_ENTRY_FROM_PV (DO_COND_IBPB, DO_OVERWRITE_RSB, DO_SPEC_CTRL_ENTRY, BHB sequence, LFENCE).
- `restore_all_guest` (`entry.S` 184): `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED` before the guest
  MSR_SPEC_CTRL load, the XPTI CR3 switch, SPEC_CTRL_EXIT_TO_PV and SPEC_CTRL_COND_VERW; `eretu_exit_to_guest`
  (`entry-fred.S` 35-54) pops the registers and executes ERETU.
- Disassembly of the staging build: `entry_FRED_R3` (0x70 bytes), `eretu_exit_to_guest` (0x30), `entry_FRED_R0` contain no
  WRMSR, VERW, LFENCE or CR3 write; `restore_all_guest` starts with the 5-byte NOP that becomes the jump.
- `git grep -i fred` finds nothing in `spec_ctrl.c` and `spec_ctrl_asm.h`; no check refuses or warns about PV options under FRED.
- Introduced by 0e9cc04453fc ("x86/traps: Introduce FRED entrypoints") and 87cfcbe9f0b5 ("x86/pv: Guest exception handling in
  FRED mode"); AMD default since 286059a3bbc7 ("x86/fred: Enable FRED by default on AMD systems").

## Affected versions
- staging bc0508cfb96d, stable-4.22 59e7e3917930, RELEASE-4.22.0, RELEASE-4.22.1: FRED default on AMD (`opt_fred = -1`).
- RELEASE-4.21.1 to 4.21.3 and stable-4.21 5304bfb1577b: same entry/exit code (backports), `opt_fred = 0`, docs "work in
  progress and disabled by default", so only with fred=1.
- Qubes OS R4.4 (development) builds Xen 4.22.0 (qubes-vmm-xen main 9b0525df4bcc) with `CONFIG_CMDLINE="ept=exec-sp
  spec-ctrl=unpriv-mmio"`; no `fred=` and no `ibpb-entry`, so a default R4.4 install isn't affected; dom0 and stub domains
  are PV there. R4.3 ships Xen 4.19.6, which has no FRED code.

## Workarounds
- `fred=0`.
- Keeping `ibpb-entry`: add `ibpb` (`spec-ctrl=ibpb-entry,ibpb`), which forces IBPB on context switch back on (the `-1`
  default is the only case `ibpb_calculations()` overrides). Shown by the boot log of run `spec-entry-staging-fred1-ibpb-entry-ibpb`.

## Verification (emulator)
- Bochs 7b1baa792be0, `cpu: model=wildcat_lake, count=1` (an Intel model with FRED), with an instrumentation build that
  counts WRMSR by MSR index and stamps the counts onto each COM1 line (`scripts/mk-msrcount-instrument.py`).
- Xen staging bc0508cfb96d and RELEASE-4.22.0, release builds with the qubes-vmm-xen main config; XTF 453490df6f65 with the
  test `pv-spec-entry-count` (1000 hypercalls, then 200 user-mode #UD, between console markers), booted as a PV dom0.
- Results: see `logs/runs-summary.txt` (table in the mail and the proof README).
- Not tested: real FRED hardware (AMD or Intel), Zen 6 enumeration, two domains (context-switch IBPB shown by the boot
  log and the code, not counted), VERW/RSB/BHB/LFENCE (no MSR write to count; source and disassembly only), any leak.

## Duplicates checked (17 Dec)
- Our side: tracker `docs/submissions.md` (no FRED, SYSENTER, IBPB or spec-ctrl entry), JUDGE-QUEUE items/claimed/done/held/
  verdicts (only EXP-U56-F01, a different FRED bug: stale event data on a faulting ERETU), tracker advisories and proofs.
- Upstream: xen-devel thread indexes Aug 2025 to Dec 2026 (FRED threads are the FRED series itself, SYSCALL compatibility,
  kexec, NMI EVENT_CHECK, AMD default, CI, triple-fault reboot, BSP rsp0; none on speculation controls), the XSA list to
  XSA-552 (no FRED entry), Xen GitLab issues ("FRED": only #148, the 2023 prototype item), staging and stable history.
- Qubes: qubes-issues search "FRED" and "SYSENTER" (nothing related).

## Correction (17 Dec, revision lane EXP-U71-F02-MAIL-REV, Claude Opus 5.5)
- "nothing is lost by default" (What the default configurations lose) holds only on AMD CPUs where Xen doesn't select
  IBPB-on-entry for both PV and HVM guests. Without BTC_NO, ibpb_calculations() selects it for both by default
  (spec_ctrl.c 1079-1080). In a build with PV and HVM, the default and the Qubes OS config (CONFIG_PV=y,
  CONFIG_HVM=y), lines 1138-1139 then turn IBPB on context switch off, as spec-ctrl=ibpb-entry does, and under FRED
  PV guests get no IBPB. The same holds with BTC_NO on a CPU without SRSO_NO and SRSO_US_NO that has IBPB_BRTYPE,
  when Xen doesn't use SRSO_MSR_FIX (lines 1088-1110). Real Zen 6 enumeration is unchecked, so the default case is
  open both ways. Code quotes: EXP-U71-F02-MAIL-REV/draft/EVIDENCE-code.md.
- "a default R4.4 install isn't affected" (Affected versions) holds only on such CPUs, for the same reason.
- The mail and the proof README were revised to say this (council rounds in COUNCIL/EXP-U71-ver-fred-pv-ibpb-entry).
