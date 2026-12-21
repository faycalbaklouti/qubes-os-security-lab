# Summary — XF43-0055 (Chunk X43-0055, tree r43)

## Chunk Scope
- Tree: `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9 patch queue)
- Files: `xen/arch/x86/include/asm/processor.h:1-521` (26 functions; Qubes patch `1018-x86-Use-Linux-s-PAT.patch` on lines 68-78) and `xen/arch/x86/include/asm/regs.h:1-33` (1 function)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0055 LEDGER.tsv` -> `OK X43-0055 rows=27`

## Verdict Counts
- Functions reviewed: 27
- `clean`: 14
- `lead`: 1
- `unreachable`: 10
- `not-built`: 2 (`cpuid_count_edx`, `cr3_pcid` — unused static inline helpers not compiled into `xen-syms`)

## Leads by Confidence
- **High defect / Medium trigger under Qubes defaults:**
  - `X43-0055-01` (`xen/arch/x86/include/asm/processor.h:289`, `write_cr4()`): XSA-293's lockless two-step `info->cr4` update around `mov %[val], %%cr4` (lines 289-295) runs with hardware IRQs enabled when called from `pv/emul-priv-op.c:write_cr:840` on a 64-bit PV guest kernel (`MOV CR4`). On a `CR4.FSGSBASE` `0 -> 1` transition, a nested interrupt calling `do_tlb_flush()` (`flushtlb.c:100-104`, via `invalidate_interrupt()` IPI when `!use_invpcid && (cr4 & X86_CR4_PGE)`, default on bare-metal AMD Zen 1/Zen+/Zen 2 Qubes hosts) or `mtrr/generic.c:prepare_set`/`post_set` (`464-466,494`) between line 291 and line 295 reads stale `info->cr4` (`FSGSBASE=0`), restores hardware `%cr4` with `FSGSBASE=0`, and returns to line 295 where `info->cr4 = val` sets `info->cr4.FSGSBASE = 1`. The next `{rd,wr}{fs,gs}{base,shadow}()` or `save_segments()`/`load_segments()` executes an FSGSBASE instruction in ring 0 with hardware `CR4.FSGSBASE == 0`, triggering an unhandled `#UD` and `panic("FATAL TRAP: vector = 6 (invalid opcode)\n")` (`traps.c:1232`). Identical code is present in `r44` and newest upstream Xen (`dev-qubes` HEAD, Xen 4.23-unstable). No duplicate found in tracker, `submissions.md`, `JUDGE-QUEUE`, or XSA history.

## Scope Note Verification
- `processor.h` is correctly class `G`, though `scope.tsv`'s example compile units (`cpu/amd.c`, `cpu/common.c`, `cpu/mtrr/generic.c`) primarily invoke `processor.h` inlines during boot/bringup or dom0 MTRR IPIs rather than direct guest entry paths; direct guest-reachable call sites live in `pv/emul-priv-op.c`, `pv/misc-hypercalls.c`, `pv/domain.c`, `xstate.c`, `i387.c`, `domain.c`, `flushtlb.c`, `cpuid.c`, `traps.c`, `hvm/vmx/vmx.c`, `hvm/vmx/vmcs.c`, `hvm/svm/svm.c`, `hvm/emulate.c`, and `hvm/ioreq.c`.
- `regs.h` matches `scope.tsv` (`domain.c`, `x86_64/traps.c` for `read_sregs`; macros `guest_mode` and `read_sreg` also used across guest trap/emulation paths).
- Qubes patch `1018-x86-Use-Linux-s-PAT.patch` (`XEN_MSR_PAT`, `processor.h:68-78`) was verified consistent with `mm.c:955`, `mm.c:6702-6765` (`BUILD_BUG_ON` assertions), `hvm/mtrr.c:79`, and `pv/emul-priv-op.c:929`.

## Model Record (from session transcript)
- Source review, caller/input tracing, bug-class checklist, duplicate/variant checks, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks). No submitted patches or public prose were written (internal audit deliverables only).
