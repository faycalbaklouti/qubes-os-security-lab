# Summary — XF44-0099 (`X44-0099`)

Chunk: `X44-0099` (`r44`, class `G`, `xen/common/grant_table.c:4074-4471`, 398 lines, 13 functions).

## Scope & Reachability Check

`scope.tsv` marks `xen/common/grant_table.c` as class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"). Within lines `4074-4471`, that classification holds for `gnttab_map_frame_begin`/`end` and `gnttab_get_shared_frame_mfn` (reachable by HVM/PVH guests via `XENMEM_add_to_physmap[_batch]`) and for `gnttab_resource_max_frames`/`gnttab_acquire_resource` (reachable by PV64 stubdomains via `XENMEM_acquire_resource` with `XSM_DM_PRIV`). Two functions (`mem_sharing_gref_to_gfn`, `gnttab_seed_entry`) are compiled out in Qubes `xen/.config`, `gnttab_get_status_frame_mfn` is unreachable under Qubes defaults due to patch 1015 (`GNTTAB_MAX_VERSION=1`), and the remaining 4 (`grant_table_init_vcpu`, `gnttab_usage_print`, `gnttab_usage_print_all`, `gnttab_usage_init`) are dom0/boot/console-only.

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 13 | All 13 functions in `chunks/X44-0099.tsv` |
| `clean` | 5 | `grant_table_destroy`, `gnttab_get_shared_frame_mfn`, `gnttab_resource_max_frames`, `gnttab_map_frame_begin`, `gnttab_map_frame_end` |
| `lead` | 1 | `gnttab_acquire_resource` (2 distinct defects: `X44-0099-01`, `X44-0099-02`) |
| `unreachable` | 5 | `grant_table_init_vcpu`, `gnttab_get_status_frame_mfn`, `gnttab_usage_print`, `gnttab_usage_print_all`, `gnttab_usage_init` |
| `not-built` | 2 | `mem_sharing_gref_to_gfn` (`CONFIG_MEM_SHARING` unset), `gnttab_seed_entry` (`CONFIG_DOM0LESS_BOOT` unset) |

Ledger gate result: `OK X44-0099 rows=13` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0099 LEDGER.tsv`).

## Leads by Confidence

1. **LEAD X44-0099-01** (`xen/common/grant_table.c:4306`) — `defect: medium`, `trigger under Qubes defaults: medium`
   - `gnttab_acquire_resource()` discards the `array_index_nospec`-clamped `tmp` returned by `gnttab_get_shared_frame_mfn()` and directly indexes `vaddrs[frame + i]` after `if ( rc ) goto out;` without `array_index_nospec()` or `block_speculation()`. Reachable on default Qubes OS (grant tables v1) from any compromised HVM PV64 stubdomain with 32-bit control over `frame`. Present identically in `r43` and upstream `dev-qubes` `HEAD` (`119f9b8f47`); not a duplicate.
2. **LEAD X44-0099-02** (`xen/common/grant_table.c:4312`) — `defect: medium`, `trigger under Qubes defaults: low`
   - `gnttab_acquire_resource()` releases `grant_write_lock(gt)` without pinning returned v2 status-frame MFNs, creating the `XSA-384`/`XSA-486` race against `gnttab_unpopulate_status_frames()` paired with x86 `set_foreign_p2m_entry()` ignoring `fd`. Unreachable on Qubes `r44`/`r43` builds (even with `gnttab=max-ver:2`) because Qubes patch 1015 sets compile-time `GNTTAB_MAX_VERSION=1` (causing `gnttab_resource_max_frames()` to return `0`) and Qubes stubdomains are PV64 (`!paging_mode_translate`); also closed upstream by `XSA-540` (`d2cb35d1b1cc`, already tracked in tracker advisory `82`).

## Minor Non-Security Notes (not leads)

- `gnttab_map_frame_begin()` (`4317-4355`): takes `unsigned long idx` and passes it to `gnttab_get_{status,shared}_frame_mfn(struct domain *, unsigned int idx, ...)`, silently truncating upper 32 bits instead of rejecting non-zero upper bits with `-EINVAL`. Truncation occurs prior to bounds checking, so no out-of-bounds access or privilege escalation results.
- `gnttab_resource_max_frames()` (`4244`): checks compile-time `GNTTAB_MAX_VERSION < 2` rather than runtime `opt_gnttab_max_version < 2`. With Qubes patch 1015 (`GNTTAB_MAX_VERSION=1`), `XENMEM_acquire_resource` for `id_status` fails closed even if booted with `gnttab=max-ver:2`.

## Models Used

- Source review, call-path analysis, bug-class checklist, duplicate checks, variant checks, and report authoring (internal audit deliverables only; no submitted code or public prose): `ai-gateway/gemini/gemini-4-neon` (from session transcript `2026-12-21T01-35-45-092Z_01a2963d-89c4-75c4-b546-f06733c0bf8a.jsonl`).
