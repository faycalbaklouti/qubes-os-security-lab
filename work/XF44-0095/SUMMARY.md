# Summary: XF44-0095 (Chunk X44-0095 — `xen/common/compat/grant_table.c:1-358`, r44)

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 1 |
| `clean` | 0 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |
| Total leads in `FINDINGS.md` | 2 |

## Reachability Note Check (`scope.tsv`)

`scope.tsv` marks `xen/common/compat/grant_table.c` as class `G` (`"grant table hypercalls, mapping and copy paths, used by every qube and by its backends"`). Class `G` is correct, because any HVM or PVH qube (including default PVH AppVMs and HVM driver domains) can execute a hypercall or `compat_multicall` in 32-bit, 16-bit, or real mode and reach `compat_grant_table_op()` via `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:63`). However, PV64 domains (dom0 and Qubes' PV64 `linux-stubdom` stubdomains) never call `compat_grant_table_op()` (`CONFIG_PV32` is disabled in Qubes `xen/.config`), 64-bit HVM/PVH calls use `do_grant_table_op()`, and `hvm_grant_table_op()`'s 8-command allowlist blocks `GNTTABOP_transfer` and `GNTTABOP_get_status_frames` while 6 allowed commands immediately forward to `do_grant_table_op()` at line 138; only `GNTTABOP_setup_table` and `GNTTABOP_copy` execute compat translation under Qubes defaults.

## Leads by Confidence

1. **`LEAD X44-0095-01`** (`xen/common/compat/grant_table.c:198`) — `defect: high`, `trigger under Qubes defaults: high` (functional/ABI bug, non-security; **new**, unfixed on `r43`, `r44`, and upstream HEAD `119f9b8f47`):
   - `XLAT_gnttab_setup_table(&cmp.setup, nat.setup)` copies `(_d_)->status = (_s_)->status` (`GNTST_okay`) **before** expanding `XLAT_gnttab_setup_table_HNDL_frame_list`, where lines 198 (`GNTST_address_too_big`) and 204 (`GNTST_bad_virt_addr`) assign to `(_s_)->status` (`nat.setup->status`, never read again) instead of `(_d_)->status` (`cmp.setup.status`). Line 212 copies `cmp.setup` with `status == GNTST_okay` back to the 32-bit caller and returns `rc = 0`, leaving `frame_list[i..nr_frames-1]` unwritten. Affects the calling guest only (not a guest-to-Xen breakout).

2. **`LEAD X44-0095-02`** (`xen/common/compat/grant_table.c:87`) — `defect: high`, `trigger under Qubes defaults: high` (security OOB read root cause is a **known duplicate** of `XF44-0066-01` in `guest_pt.h:174` and `XF44-0020-01` in `compat_poll`, plus `compat_grant_table_op`-specific wider reach and continuation truncation; unfixed on `r43`, `r44`, and upstream HEAD `119f9b8f47`):
   - `guest_handle_okay()` (line 87) and `compat_handle_okay()` (line 169) are bypassed by `paging_mode_external()` on HVM/PVH domains, and 64-bit guest-handle offset arithmetic (lines 201, 256, 287) advances linear addresses across `0x100000000UL` (up to ~52 GiB for `GNTTABOP_copy`). In 32-bit PAE mode this reaches `guest_walk_tables_3_levels()` -> `guest_l3_table_offset()` (`guest_pt.h:174`, masked by `511` instead of `3`), reading out of bounds past `top_map` into adjacent host physical page `top_mfn + 1` at indices `4..51` (up to 384 bytes past `top_map`, wider than `compat_poll`'s index `4`). Additionally, on preemption when `cnt_uop >= 0x100000000UL` in 32-bit compatibility mode, `hypercall_create_continuation()` (line 343) stores 64-bit `cnt_uop` whose upper 32 bits are silently truncated on 32-bit re-entry (`regs->ecx` / `xlat_multicall_entry`).

## Additional Non-Lead Observations (in `CHECKLIST.md`)
- Line 342 `ASSERT(!guest_handle_is_null(cnt_uop))`: reachable in `CONFIG_DEBUG=y` builds with grant v2 enabled if `uop == NULL` and `gnttab_copy_one` returns `ERESTART` on entry `0`; unreachable under Qubes defaults (`CONFIG_DEBUG` off, Qubes Patch 1015 sets `GNTTAB_MAX_VERSION 1`).
- Lines 333-335 `default: domain_crash(current->domain); break;`: unreachable dead code in `r44`/`r43`, though it would spin infinitely without preemption if a command mismatch ever reached it (XSA-24 class).
- `count == 0` on `GNTTABOP_setup_table` / `GNTTABOP_get_status_frames` returns `0` in compat vs `-EINVAL` in native `do_grant_table_op()`.

## Verification & Model Record
- `ledger_check.py`: `OK X44-0095 rows=1` (verified on both local `/srv/lanes/XF44-0095/LEDGER.tsv` and remote `/srv/qubes-lab/runs/completion-20261212/XF44-0095/LEDGER.tsv`).
- Model used (from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0095--/2026-12-21T01-35-34-052Z_01a2963d-5ea4-7515-bd79-d0e5d96fcbf5.jsonl`): `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns; no refusal fallbacks; source review only, no submitted code or public prose authored).
