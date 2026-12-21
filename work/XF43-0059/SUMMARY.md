# Summary — Lane XF43-0059 (Chunk X43-0059)

Chunk: `X43-0059` (`r43`, class `G`, 1,457 lines, 58 functions)
Files:
- `xen/include/xen/bitops.h:1-264` (15 functions)
- `xen/include/xen/lib.h:1-211` (5 functions)
- `xen/include/xen/list.h:1-982` (38 functions)

## Counts

| Scope | Functions | Clean | Lead | Unreachable | Not-built |
|---|---:|---:|---:|---:|---:|
| `xen/include/xen/bitops.h` | 15 | 8 | 0 | 3 | 4 |
| `xen/include/xen/lib.h` | 5 | 4 | 0 | 1 | 0 |
| `xen/include/xen/list.h` | 38 | 17 | 0 | 1 | 20 |
| **Total** | **58** | **29** | **0** | **5** | **24** |

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0
- Total leads: 0 (see `FINDINGS.md` and `CHECKLIST.md`)

## `scope.tsv` reachability check

- `xen/include/xen/bitops.h` (`G`): accurate for the header overall (8 compiled functions are guest-reachable; 3 are boot/dom0-only; 4 are not built).
- `xen/include/xen/lib.h` (`G`): DWARF inline attribution counts the 4 empty no-op release stubs (`debugtrace_dump`, `debugtrace_printk`, `dprintk`, `gdprintk`) in guest-reachable compile units, while the sole non-empty inline function (`bsearch`) is only called by boot/dom0 AMD microcode `check_digest` (`arch/x86/cpu/microcode/amd.c:135`). No non-empty function body in `lib.h` executes on guest input under Qubes defaults (only its macros expand into guest paths).
- `xen/include/xen/list.h` (`G`, Qubes patch `300`): accurate for the header overall (17 compiled functions are guest-reachable; `list_is_last` is dom0-only via `do_hypfs_op`; 20 functions are not built, including all 14 `hlist_*` helpers gated behind `CONFIG_XSM` or unused).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0059 LEDGER.tsv`: `OK X43-0059 rows=58` (exit 0).
- `LEDGER.times`: 58 incremental UTC timestamps recorded as each function was audited in source order.

## Model record (from transcript `out.jsonl`)

- Finding / exhaustive per-function audit (`LEDGER.tsv`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Bug-class checklist and `r43`/`r44`/XSA verification (`CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Refusal fallbacks triggered: none (100% of assistant turns on `ai-gateway/gemini/gemini-4-neon`)
