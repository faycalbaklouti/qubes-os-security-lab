# SUMMARY — XF44-0010 (Chunk X44-0010)

## Scope
- Chunk: `X44-0010` (`r44`, class `G`, `xen/arch/x86/lib/copy-guest.c:1-152`)
- Also checked `copy-guest.c` re-inclusion via `xen/arch/x86/lib/copy-unsafe.c`, `scope.tsv` reachability note, `r43` equivalent (`xen/arch/x86/usercopy.c`), newest upstream Xen (`dev-qubes`), and compiled `r44`/`r43` objects (`copy-guest.o`, `copy-unsafe.o`, `usercopy.o`).

## Counts
- Functions: `5`
- Clean: `3` (`copy_to_guest_ll`, `copy_to_guest_pv`, `copy_from_guest_pv`)
- Lead: `1` (`copy_from_guest_ll`)
- Unreachable: `1` (`clear_guest_pv` — only built callers are `paging_log_dirty_op()` behind `xsm_domctl(XSM_PRIV)` and boot-only `dom0_construct_pv()` via `elf_load_image()`)
- Not-built: `0`

## Leads by confidence
- **X44-0010-01** (`xen/arch/x86/lib/copy-guest.c:50`, `copy_from_guest_ll`): `defect: high`, `trigger under Qubes defaults: low`
  - `.fixup` saves/restores `%eax` around `xor %%eax, %%eax; rep stosb` using 32-bit `xchg %%eax, %[aux]` / `xchg %[aux], %%eax` (`unsigned dummy`, no `"rax"` clobber). On x86-64 this silently zeroes `%rax[63:32]` whenever the compiler allocates `[aux]` to a register other than `%eax`.
  - Present identically in `r43` (`xen/arch/x86/usercopy.c:50,53`), in `copy_from_unsafe_ll` (`copy-unsafe.c:9,12`), and unfixed in newest upstream `dev-qubes`.
  - Dormant in the shipped non-LTO Qubes release binaries (GCC 14.3.1 allocates `[aux]` to `%eax` in both `copy_from_guest_ll` and `copy_from_guest_pv`, and external callers treat `%rax` as caller-saved under SysV ABI); would cause silent `%rax` upper-half corruption under LTO or any register allocation where `%rax` is live across the inlined asm.

## Model and Steps
- Model used for all steps (source review, caller/config/disassembly checks, ledger, bug-class checklist, duplicate/variant analysis, findings, summary): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, from session environment `PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`; no refusal fallbacks occurred, and no patch/submitted code was written).
