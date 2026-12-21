# Summary — Lane XF44-0020 (Chunk X44-0020)

- **Chunk**: `X44-0020` | tree `r44` | class `G` | `xen/common/sched/compat.c:1-56`
- **Counts**:
  - `functions`: 2
  - `clean`: 1 (`compat_set_timer_op`)
  - `lead`: 1 (`compat_poll`)
  - `unreachable`: 0
  - `not-built`: 0
- **Ledger gate**: `python3 /srv/lanes/xenwave/ledger_check.py X44-0020 LEDGER.tsv` -> `OK X44-0020 rows=2`

## Leads by Confidence

1. **`X44-0020-01`** (`xen/common/sched/compat.c:29`, `compat_poll`) — `defect: high`, `trigger under Qubes defaults: high`
   - `compat_poll()` zero-extends 32-bit `compat->ports` to a 64-bit guest handle without validating 32-bit address-space bounds (`< 4 GiB`). On HVM and PVH guests (`paging_mode_external` bypasses `guest_handle_okay`), `do_poll()` / `__copy_from_guest_offset()` / `__hvm_copy()` pass linear addresses `>= 0x100000000UL` to `guest_walk_tables_3_levels()` when the guest runs in 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`). Because `guest_l3_table_offset(va)` (`xen/arch/x86/include/asm/guest_pt.h:174`) expands to `l3_table_offset(va)` (mask `511`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`), `((guest_l3e_t *)top_map)[4]` reads 8 bytes at `mfn_to_virt(top_mfn) + 0x1000` (`top_mfn + 1`) when `CR3 & 0xfe0 == 0xfe0`, causing an out-of-bounds hypervisor read into adjacent host physical memory (host `#PF` crash if `top_mfn + 1` is unmapped in directmap, or cross-domain/Xen qword oracle via PDPTE validation and guest P2M lookup if mapped). Identical in `r43` and unfixed in upstream Xen `dev-qubes` (`119f9b8f47`).

## Reachability Note Check (`scope.tsv`)

- Class `G` is correct: HVM and PVH qubes (including HVM driver domains) reach both `compat_poll` and `compat_set_timer_op` via `hvm_hypercall()` / `hvm_do_multicall_call()` -> `call_handlers_hvm32()`.
- Note refinements: PV64 stub domains do not reach `xen/common/sched/compat.c` under Qubes defaults because `CONFIG_PV32` is unset (`xen/.config`), and `compat_set_timer_op` is reached via `__HYPERVISOR_set_timer_op` (15), which is not listed in the generic G01 reachability string.

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0020--/2026-12-21T00-05-19-613Z_01a295ea-c07d-7a14-aaa9-5475e335db57.jsonl`
- Model used for all steps (source review, caller/callee tracing, bug-class checklist, duplicate check, variant analysis, ledger verification): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks).
