# Summary: XF44-0072 (Chunk X44-0072, r44)

## Chunk
- Chunk ID: `X44-0072`
- Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue)
- Class: `G` (`G02 HVM emulation`)
- Files reviewed (1135 lines total):
  - `xen/arch/x86/x86_emulate/0f01.c:1-358` (`x86emul_0f01`)
  - `xen/arch/x86/x86_emulate/0fae.c:1-213` (`x86emul_0fae`)
  - `xen/arch/x86/x86_emulate/0fc7.c:1-193` (`x86emul_0fc7`)
  - `xen/arch/x86/x86_emulate/blk.c:1-371` (`x86_emul_blk`)

## Counts
- Functions reviewed: 4
- `clean`: 0
- `lead`: 4 (5 distinct leads across the 4 functions)
- `unreachable`: 0
- `not-built`: 0
- `ledger_check.py`: `OK X44-0072 rows=4`

## Reachability check against `scope.tsv`
- `scope.tsv` lists HVM and PVH reachability for all four files.
- `blk.c` (`x86_emul_blk`) is indeed HVM/PVH-only (`hvmemul_blk` is its sole caller; PV ops leave `.blk = NULL`).
- `0f01.c`, `0fae.c`, and `0fc7.c` are also reachable from PV64 stub domains under Qubes defaults (`0f01.c` via `pv_emulate_privileged_op` for `xsetbv`/`rdtscp` and `pv_ro_page_fault` for `clzero`/`sgdt`/`sidt`/`smsw`; `0fae.c` via `pv_ro_page_fault` for `fxsave`/`stmxcsr`, failing cleanly on NULL `ops->blk`/`ops->get_fpu`; `0fc7.c` via `pv_ro_page_fault` `ptwr_emulate_ops` for `cmpxchg8b`).

## Leads by confidence

### High defect, medium trigger under Qubes defaults
- **X44-0072-04** (`xen/arch/x86/x86_emulate/blk.c:257`): `blk_fxrstor` and `blk_fxsave` alias `FXSAVE_AREA` directly to `current->arch.xsave_area->fpu_sse` and overwrite it in-place (including unvalidated `mxcsr` and zeroed `FPU_WORD_SIZE_OFFSET` at byte 511) before checking `mxcsr & ~mxcsr_mask`. On `#GP(0)`, hardware X87/SSE state stays unmodified (`XMODIFIED == 0`), so `XSAVEOPT`/`XSAVES` skips rewriting `fpu_sse` on context switch out; on schedule-in Xen's `xrstor()` traps `#GP(0)` and wipes all guest extended state (`xstate_bv &= ~XSTATE_ALL`). All required CPU features (`FXSR`, `XSAVEOPT`/`XSAVES`) and 2 vCPUs are default-on in Qubes (host crash prevented by `xrstor()` extable).

### High defect, low trigger under Qubes defaults
- **X44-0072-01** (`xen/arch/x86/x86_emulate/0f01.c:236`): `clzero` invokes `ops->rep_stos()` without clearing guest `EFLAGS.DF` or clipping `nr_reps`. On AMD hosts (`CLZERO` default-on), `DF = 1` with `base < 56` triggers `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `hvm/emulate.c:993` in debug builds, zeroes backwards (`[base - 56, base + 8)`) in release builds, and triggers `domain_crash(currd)` at `hvm/emulate.c:259` on QEMU MMIO replay at page offset `0x00` (and fallback `while (limit)` exhausts `hvio->mmio_cache[3]`). Overlaps with `XF44-0031` (`hvm/emulate.c:993`), adding the `0f01.c` root cause, 64-bit canonicality correction, and release-build `domain_crash` path.
- **X44-0072-02** (`xen/arch/x86/x86_emulate/0fae.c:190`): `decode_twobyte()` (`decode.c:826-842`) unconditionally overwrites `s->op_bytes = 4` and sets `SrcMem`/`DstMem` for `0F AE /2` and `/3` regardless of `F3` prefix. Consequently, 64-bit `wrfsbase` and `wrgsbase` truncate the base to 32 bits and skip canonicality `#GP(0)` (`0fae.c:190`), and `wrgsbase` leaves `dst->type = OP_REG` (`dst->bytes = 4`) so writeback zeroes the upper 32 bits of the guest source GPR. Register-only instructions are not emulated under Qubes defaults (`HVM_FEP` and `vm_event` off).
- **X44-0072-03** (`xen/arch/x86/x86_emulate/0fc7.c:37`): `rdrand` (`0fc7.c:37`) and `rdseed` (`0fc7.c:79`) assign `*dst = s->ea` without setting `dst->bytes` (left `0` by `ImplicitOps` decode). Writeback at `x86_emulate.c:8308` therefore drops the result while `EFLAGS.CF = 1` is still set, leaving the guest register unchanged with zero entropy. Register-only instructions are not emulated under Qubes defaults.

### Medium defect, low trigger under Qubes defaults
- **X44-0072-05** (`xen/arch/x86/x86_emulate/blk.c:358`): 16-bit `MOVDIRI` (`0F 38 F9` without `0x66`, `addr_size == 16`) leaves `s->op_bytes == 2` (`decode.c:912, 1848` only promotes on `66` prefix) and passes `bytes = 2` to `x86_emul_blk()`, hitting `ASSERT_UNREACHABLE()` at `blk.c:358` in debug builds and failing with `X86EMUL_UNHANDLEABLE` (`#GP(0)`) in release builds. `X86_FEATURE_MOVDIRI` is opt-in (`/*a`), off under Qubes defaults, and Qubes runs release builds.

## Model record
- Source review, ledger generation, bug-class audit, upstream/r43 duplicate check, `xenidx.py` variant analysis, and report drafting: `ai-gateway/gemini/gemini-4-neon` (verified from session transcript; no refusal fallbacks occurred, no fix code or public prose submitted).
