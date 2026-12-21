# Summary for XF44-0205 (Chunk X44-0205, tree r44)

## Chunk Scope
- Chunk: `X44-0205` (tree `r44`, class `G`, priority `G10 other guest-reachable core code`, 1,255 lines, 49 functions)
- Files reviewed in source order:
  - `xen/include/xen/list.h:1-982` (38 functions)
  - `xen/include/xen/livepatch.h:1-180` (5 functions)
  - `xen/include/xen/llc-coloring.h:1-67` (5 functions)
  - `xen/include/xen/muldiv64.h:1-26` (1 function)

## Function Verdict Counts
- Total functions: 49
- `clean`: 21
- `lead`: 0
- `unreachable`: 5
- `not-built`: 23

Per-file breakdown:
- `xen/include/xen/list.h`: 38 total (`clean`: 17, `lead`: 0, `unreachable`: 1, `not-built`: 20)
- `xen/include/xen/livepatch.h`: 5 total (`clean`: 2, `lead`: 0, `unreachable`: 1, `not-built`: 2)
- `xen/include/xen/llc-coloring.h`: 5 total (`clean`: 1, `lead`: 0, `unreachable`: 3, `not-built`: 1)
- `xen/include/xen/muldiv64.h`: 1 total (`clean`: 1, `lead`: 0, `unreachable`: 0, `not-built`: 0)

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

No defects triggerable by an untrusted qube, stub domain, or driver domain under Qubes OS defaults were found in this chunk.

## `scope.tsv` Reachability Check
- `xen/include/xen/list.h` (`G`): Accurate; 17 compiled list primitives are guest/stubdom/driver-domain reachable, while 20 functions are not built on Qubes x86_64 and `list_is_last` is dom0-only (`do_hypfs_op`).
- `xen/include/xen/livepatch.h` (`G`): Overstates effective surface; `CONFIG_LIVEPATCH` is unset, so the two non-trivial helpers are not built, `livepatch_op` sits behind dom0-only `xsm_sysctl(XSM_PRIV)`, and the two guest-reachable stubs (`check_for_livepatch_work`, `is_patch`) are no-op / return-0.
- `xen/include/xen/llc-coloring.h` (`G`): Misclassified (`D0` / empty stubs in practice); `CONFIG_LLC_COLORING` is ARM64-only (`xen/arch/arm/Kconfig:85`), `llc_coloring_init` is not built on x86, and the four compiled empty `{}` stubs are only called from debug keyhandlers or `XSM_PRIV` domctls.
- `xen/include/xen/muldiv64.h` (`G`): Accurate; `muldiv64` is reached by HVM/PVH guests via `get_count` (`xen/arch/x86/emul-i8254.c:64`), where constant `PIT_FREQ < SYSTEM_TIME_HZ` ensures `arch_muldiv64` cannot raise `#DE`.

## Verification
- `ledger_check.py`: `OK X44-0205 rows=49`
- Incremental timestamps recorded in `LEDGER.times` (49 entries in source order, `2026-12-21T03:53:16Z` to `2026-12-21T03:58:44Z`).
- Bug-class audit (a-l) documented in `CHECKLIST.md`; details and XSA-273 (`b76ec3946bf6`) verification recorded in `CHECKLIST.md` and `FINDINGS.md`.

## Model Record (from session transcript)
- All steps (source review, caller tracing, ledger construction, bug-class pass, checklist, findings, summary, and ledger validation): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallbacks occurred).
