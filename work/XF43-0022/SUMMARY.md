# Summary — Chunk X43-0022 (`xen/arch/x86/i387.c:1-397`, tree `r43`)

## Counts
- Total functions: 13
- Clean: 11
- Lead: 2
- Unreachable: 0
- Not-built: 0

`ledger_check.py X43-0022 LEDGER.tsv`: `OK X43-0022 rows=13`

## Scope and reachability note check
`scope.tsv` correctly classifies `r43:xen/arch/x86/i387.c` as class `G`, but its reachability note lists only HVM/PVH qubes. The file is also reached directly by PV64 domains (including Qubes PV64 stub domains `<vm>-dm` and dom0) via `__context_switch` (`vcpu_save_fpu`, `vcpu_restore_fpu_nonlazy` with PV `CR0.TS` handling at `i387.c:233`), `do_device_not_available` (`vcpu_restore_fpu_lazy`), and PV `VCPUOP_initialise` (`arch_set_info_guest` -> `vcpu_setup_fpu`). `vcpu_init_fpu` and `vcpu_destroy_fpu` are dom0/toolstack domain-lifecycle paths only.

## Leads by confidence

1. **`X43-0022-02`** (`xen/arch/x86/i387.c:209`, `vcpu_restore_fpu_nonlazy`) — **defect: high, trigger under Qubes defaults: high** (**duplicate of [QubesOS/qubes-issues#11369](https://github.com/QubesOS/qubes-issues/issues/11369)**; already tracked in `/srv/qubes-lab/tracker/work/EXP-11369-SIDECHAN/` and fixed in `r44` / upstream commit `70a6abd2cd`)
   - In `r43`, `vcpu_init_fpu()` sets `v->arch.fully_eager_fpu = opt_eager_fpu`, which `should_use_eager_fpu()` (`spec_ctrl.c:964-1037`) leaves `0` on all AMD CPUs (and listed Intel Atom/Knights). Because `XSTATE_XSAVES_ONLY` is `0`, `xstate_all(v)` is always `false`, so `vcpu_restore_fpu_nonlazy()` skips restoring lazy XSTATE even when `CR4.PKE=1` (`nonlazy_xstate_used == 1`). Unprivileged ring-3 code in any HVM/PVH/PV64 qube can read the previous domain's `XINUSE` bitmap via unintercepted `XGETBV(ECX=1)` before `#NM`. Do not open a duplicate submission.

2. **`X43-0022-01`** (`xen/arch/x86/i387.c:51`, `fpu_fxrstor`) — **defect: high, trigger under Qubes defaults: low** (new / unfixed in `r43`, `r44`, and upstream `dev-qubes`)
   - In `fpu_fxrstor()`, the `X86_BUG_FPU_PTRS` scrub (`fnclex; ffree %st(7); fildl %0`, XSA-52 / XSA-172 workaround) runs only once before the `fxrstor` inline asm, guarded by `!(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f)`. A crafted `fpu_ctxt` passed via PV `VCPUOP_initialise` (`VGCF_I387_VALID`) with an unmasked pending x87 exception (`fsw & ~fcw & 0x003f != 0`) and reserved bits in `mxcsr` skips the scrub, faults `#GP(0)` on `fxrstor`, zeroes `*fpu_ctxt` in `.fixup` (`fsw = 0`, `fcw = 0`, `mxcsr = 0`), and jumps directly back to `1: fxrstor` without running the scrub. On pre-Fam17h AMD CPUs without `RSTR_FP_ERR_PTRS` and without XSAVE (or booted with `xsave=0`), the retried `fxrstor` leaves the previous domain's `FIP`/`FDP`/`FOP` live in x87 registers. In the same asm blocks, `.fixup` overwrites `*fpu_ctxt` despite `fpu_ctxt` being `const` with only an input `"m"` operand. Trigger under Qubes defaults is `low` because modern CPUs have `XSAVE` and `RSTR_FP_ERR_PTRS`, Qubes AppVMs are PVH, and PV64 stub domains have `max_vcpus = 1`.

## Model record
- Source review, caller/input tracing, bug-class audit, upstream/r44/tracker duplicate checks, `xenidx.py` variant search, and internal lane reports (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallbacks occurred). No submitted code, submitted prose, or user-facing documentation was written.
