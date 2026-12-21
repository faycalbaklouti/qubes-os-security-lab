# Summary — Lane XF44-0066 (Chunk X44-0066)

## Scope Reviewed
- **Chunk:** `X44-0066` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` queue) | class `G` (`G02 HVM emulation`)
- **File & Range:** `xen/arch/x86/include/asm/guest_pt.h:1-455` (all 455 lines, including macros, typedefs, `struct guest_pagetable_walk`, and all 43 inline functions across `GUEST_PAGING_LEVELS` 2, 3, and 4)
- **Comparison Tree:** `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) and newest upstream Xen (`QubesOS/xen` `119f9b8f47` on `aws`)

## Function Counts (`LEDGER.tsv`)
| Metric | Count |
|---|---:|
| Total functions in chunk (`chunks/X44-0066.tsv`) | 43 |
| `clean` | 31 |
| `lead` (function rows) | 0 |
| `unreachable` | 0 |
| `not-built` | 12 |
| Macro leads in chunk line range (`FINDINGS.md`) | 1 |

`ledger_check.py` result: `OK X44-0066 rows=43` (exit 0). All 43 rows were recorded sequentially in `LEDGER.tsv` with per-pass UTC timestamps in `LEDGER.times`.

*(Note: All 31 compiled static inline functions in `guest_pt.h` are `clean` and 12 unreferenced/shadow-only static inline functions are `not-built` (`built=no` in `chunks/X44-0066.tsv`). The single defect found in `guest_pt.h:1-455` sits in the preprocessor macro `#define guest_l3_table_offset(a) l3_table_offset(a)` at line 174, which is not a ctags function row in `chunks/X44-0066.tsv` and is reported as `LEAD X44-0066-01` in `FINDINGS.md`.)*

## Leads by Confidence (`FINDINGS.md`)
1. **`X44-0066-01`** (`xen/arch/x86/include/asm/guest_pt.h:174`) — `defect: high`, `trigger under Qubes defaults: high`
   - **Summary:** In 3-level PAE builds (`GUEST_PAGING_LEVELS == 3`), `guest_pt.h:90` defines `GUEST_L3_PAGETABLE_ENTRIES` as `4`, but `guest_pt.h:174` defines `#define guest_l3_table_offset(a) l3_table_offset(a)`, masking `va >> 30` with `L3_PAGETABLE_ENTRIES - 1` (`511`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`). When `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:221-226`) receives a 64-bit `unsigned long va` with bits `38:32` non-zero (reachable by any HVM or PVH qube switching a vCPU into 32-bit PAE mode via multi-page/page-straddling instruction emulation in `emulate.c:910,1276,1347`, `hvm_task_switch` in `hvm.c:3126,3183`, or 32-bit HVM hypercall linear copies advancing across `0x100000000UL` in `__hvm_copy` at `hvm.c:3401`), `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` indexes `4..511` (up to `4088` bytes past `top_map`), reading 8 bytes past the mapped 4 KiB guest `CR3` frame `top_mfn` into adjacent host physical memory `mfn_x(top_mfn) + 1`, caching them in `hvmemul_cache` under GPA `top_gfn + 1`, branching on their present/reserved bits in `gw->pfec`, or faulting Xen if `mfn_x(top_mfn) + 1` is unmapped in the directmap.
   - **Trees affected:** `r44`, `r43`, and upstream Xen `119f9b8f47`.
   - **Cross-reference:** No public or queued submission in `submissions.md` or `JUDGE-QUEUE`; overlaps with parallel xenwave finder lane `XF44-0020` (`xen/common/sched/compat.c`, `compat_poll` caller path), while documenting the root macro definition in `guest_pt.h:174` and additional HVM instruction-emulation / `hvmemul_cache` / task-switch / `do_hvm_op` paths.

## `scope.tsv` Reachability Check
- `scope.tsv` classifies `xen/arch/x86/include/asm/guest_pt.h` as `G` (*"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"*).
- Verified accurate: every built inline helper in `guest_pt.h` is compiled into `hap/guest_walk_{2,3,4}.o` and `mm/guest_walk_{2,3,4}.o` and reached by every HVM and PVH qube via `paging_gva_to_gfn()` during both HVM instruction emulation and HVM hypercall linear-address copies (`copy_from_user_hvm` / `copy_to_user_hvm`), except `guest_walk_to_page_order()` whose `page_order != NULL` caller (`nsvm_hap_walk_L1_p2m`, `nestedsvm.c:1135`) is gated on nested SVM (`nested_hvm = false` by default).

## Models Used (from Session Transcript)
- **Chunk setup, sequential audit of all 43 functions (`LEDGER.tsv`, `LEDGER.times`), caller/input tracing, XSA-173 & `r43`/upstream history checks, duplicate search, and `xenidx.py` variant search:** `ai-gateway/gemini/gemini-4-neon` (43 assistant turns before a provider refusal-fallback stop while preparing findings output).
- **Refusal-fallback verification of `LEDGER.tsv`, Qubes default config verification (`libxl` / `qubes-core-admin`), bug-class `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `ledger_check.py` gate verification, and delivery to `aws`:** `ai-gateway/gemini/gemini-4-carbon`.
