# Summary - Lane XF43-0089 (Chunk X43-0089)

- Chunk: `X43-0089` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`)
- File: `xen/arch/x86/include/asm/byteorder.h:1-36` (36 lines, 2 functions, both `built=yes`)
- Initial class: `D0` -> Final class: `D0` (`0` class changes)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 2 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 2 |
| `not-built` | 0 |
| Class changes (`D0 -> G`) | 0 |
| Security leads | 0 |
| Dom0-only `code-note` leads | 0 |

## Key Findings

- Class check: Both `___arch__swab32` (`lines 7-11`) and `___arch__swab64` (`lines 13-24`) remain `D0`. Every built compile-unit use in `r43` is either boot-only `.init` dom0 kernel loading (`xen/common/libelf/libelf-tools.c`, `xen/common/unlzo.c`) or AMD microcode SHA-256 verification (`xen/lib/sha2-256.c` <- `xen/arch/x86/cpu/microcode/amd.c:check_digest()`), which at runtime is reached only through `do_platform_op(XENPF_microcode_update)` gated by `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain()` (dom0 only under Qubes OS defaults where `CONFIG_XSM` is unset). No G-class file invokes either function or any macro expanding to them.
- Code review: Both functions are pure register-only inline assembly (`bswap` for 32-bit, `bswapl`/`xchgl` over an 8-byte union with `-std=gnu99 -fno-strict-aliasing` for 64-bit) with no memory accesses, no `EFLAGS` side effects, and no memory-safety defects.
- Upstream status: `xen/arch/x86/include/asm/byteorder.h` is absent from `r44` (Xen 4.22.0) and newest upstream `dev-qubes` after non-security cleanups (`0d87ca0237`, `958581014b`, `209ab249bd`).

## Gate Check

`python3 /srv/lanes/xenwave/ledger_check.py X43-0089 LEDGER.tsv` -> `OK X43-0089 rows=2` (exit 0).

## Models Used (from session transcript)

- Source review, caller/class verification, memory-safety check, upstream/tracker duplicate check, ledger validation, and lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) - 100% of assistant turns in session transcript (no refusal fallbacks).
