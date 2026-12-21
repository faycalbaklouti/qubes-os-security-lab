# Summary — Chunk X44-0065 (`xen/arch/x86/i387.c:1-254`, tree `r44`)

## Counts
- Functions reviewed: 10
- `clean`: 7 (`fpu_xrstor`, `fpu_xsave`, `fpu_fxsave`, `vcpu_restore_fpu`, `vcpu_save_fpu`, `vcpu_reset_fpu`, `vcpu_setup_fpu`)
- `lead`: 1 (`fpu_fxrstor`)
- `unreachable`: 2 (`vcpu_init_fpu`, `vcpu_destroy_fpu` — dom0/boot vCPU creation and post-RCU domain teardown only)
- `not-built`: 0
- `ledger_check.py`: `OK X44-0065 rows=10`

## Leads by confidence
- **High defect / Low trigger under Qubes defaults:**
  - `LEAD X44-0065-01` (`xen/arch/x86/i387.c:50`, `fpu_fxrstor`): `#GP` `.fixup` handler zeroes `*fpu_ctxt` (`fsw = 0`, `fcw = 0`) and retries `fxrstor`/`fxrstorq` at label `1b` without rerunning the AMD `cpu_bug_fpu_ptrs` (`fnclex; ffree %st(7); fildl`) clearing sequence. A crafted `fpu_ctxt` with `fsw & ~fcw & 0x003f != 0` and reserved `mxcsr` bits bypasses XSA-52 / XSA-172 and leaks the previous vCPU's x87 `FIP`/`FDP`/`FOP`. Present identically in `r43` and upstream `HEAD` (`119f9b8f47`). Trigger under Qubes defaults is `low` because it requires both pre-Fam17h AMD hardware without XSAVE (or `xsave=0`) and a multi-vCPU PV domain (`VCPUOP_initialise` -> `vcpu_setup_fpu`), whereas Qubes defaults run AppVMs as PVH and PV64 stub domains with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`).

## Additional notes
- **Scope note (`scope.tsv`):** `xen/arch/x86/i387.c` is reached not only by every HVM and PVH qube (context switch, HVM FPU emulation, LAPIC INIT+SIPI), but also by PV64 stub domains (context switch including PV-only `CR0.TS` handling at `i387.c:185-186` and `clts()` at `i387.c:198`); `vcpu_init_fpu` and `vcpu_destroy_fpu` are dom0/boot/RCU-teardown only.
- **Non-security cross-file note (not filed as a security lead):** `fpu_xsave` (`i387.c:120`) ORs `XSTATE_FP_SSE` (`0x3`) into hardware XCR0 before `xsave(v, XSTATE_ALL)` (and `vcpu_setup_fpu` at `i387.c:234` sets `xstate_bv = 0x3`), so a guest that executes `XSETBV(0, X86_XCR0_X87)` (`xcr0_accum == 1`) with non-init SSE state ends up with `xstate_bv == 3` (`X87|SSE`), which `validate_xstate` (`xen/arch/x86/xstate.c:947`: `hdr->xstate_bv & ~xcr0_accum`) rejects with `-EINVAL` on domain restore. No security impact under the threat model; fix ownership sits in `xstate.c:validate_xstate`.
- **Proof folders:** None (source review only; no lab tests run, no credentials used).

## Model record (from session transcript)
- Source reading, caller/callee tracing, bug-class checklist, duplicate & variant checks, and internal lane notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks occurred).
