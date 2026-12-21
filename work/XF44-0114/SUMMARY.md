# Summary — XF44-0114 (Chunk `X44-0114`)

- **Chunk:** `X44-0114` | tree `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue) | class `G` | `xen/arch/x86/mm.c:4364-5850` (1,487 lines)
- **Ledger gate:** `OK X44-0114 rows=26` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0114 LEDGER.tsv`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 26 |
| `clean` | 15 |
| `lead` | 2 |
| `unreachable` | 7 |
| `not-built` | 2 |

## Leads by Confidence

1. **`X44-0114-01`** (`xen/arch/x86/mm.c:4445`, `steal_page`) — `defect: high`, `trigger under Qubes defaults: low`
   - After XSA-287 (`3d4868a481`) moved `d->page_alloc_lock` acquisition to after dropping `page->count_info` to 0, `steal_page()` still calls `page_list_del(page, &d->page_list)` instead of `arch_free_heap_page(d, page)` (`page_list_del2` covering `d->arch.relmem_list`). If concurrent `relinquish_memory()` preempts after moving the zero-refcount page to `d->arch.relmem_list`, `page_list_del()` dereferences `pdx_to_page(PAGE_LIST_NULL)` and crashes Xen. Present in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`). Under Qubes defaults, only dom0 can pass `xsm_memory_exchange(XSM_TARGET, d)` on a dying PV domain (not reachable by untrusted guests, stubdomains, or driver domains). Not previously recorded in the tracker.
2. **`X44-0114-02`** (`xen/arch/x86/mm.c:4724`, `get_mfn_from_pfn`, Qubes patch `1200`) — `defect: high`, `trigger under Qubes defaults: low` (duplicate of tracker `C-02`)
   - Qubes out-of-tree hypercall `XENMEM_get_mfn_from_pfn` leaks the target domain's P2M write lock (`get_gfn_query()` without `put_gfn()` when `INVALID_MFN` jumps to `out:` at `mm.c:4739-4742`) and leaks `rcu_read_lock` (`rcu_unlock_domain(d)` skipped on early returns at `mm.c:4724,4728`). Present identically in `r43` and `r44`. Gated by `!is_hardware_domain(current->domain)` (dom0-only under Qubes defaults; experimental Intel GVT-g `xengt` is off by default). Already tracked as `C-02` in `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md`.

## `scope.tsv` Reachability Check

- `scope.tsv` classifies `xen/arch/x86/mm.c` as class `G`, which matches this chunk (`arch_memory_op()` is reachable by HVM/PVH/driver qubes and PV64 stubdomains; `do_update_va_mapping*`, `__do_update_va_mapping`, and `steal_page` are reachable by PV64 stubdomains).
- Nuances missing from `scope.tsv`'s summary note for this range:
  - `do_update_va_mapping()`, `do_update_va_mapping_otherdomain()`, `__do_update_va_mapping()`, and `steal_page()` are PV-only (`hypercall-defs.c` omits `update_va_mapping*` for HVM; `steal_page()` rejects `paging_mode_external(d)`), so only PV64 stubdomains and dom0 reach them, not HVM/PVH qubes.
  - `compat_update_va_mapping()` and `compat_update_va_mapping_otherdomain()` are compiled out (`# CONFIG_PV32 is not set`).
  - `XENMEM_machine_memory_map` (`_handle_iomem_range`, `handle_iomem_range`), `XENMEM_set/get_pod_target`, and Qubes patch `1200`'s `XENMEM_get_mfn_from_pfn` (`get_mfn_from_pfn`) are dom0-only (`XSM_PRIV` or `is_hardware_domain`).
  - `subpage_mmio_find_page()`, `subpage_mmio_map_page()`, and `subpage_mmio_write_emulate()` are only active for guests when `dbgp=xhci` registers a subpage-RO MMIO range at boot (off in default `CONFIG_CMDLINE`); `subpage_ro_active()`, `subpage_mmio_ro_add*()`, `subpage_mmio_ro_remove_page()`, and `populate_pt_range()` are boot/dom0-only.

## Model Disclosure

- Transcript source: `/root/.omo/agent/sessions/--srv-lanes-XF44-0114--/2026-12-21T01-52-42-623Z_01a2964d-107f-79b5-a533-c60eff6e5e58.jsonl`
- Model used for all steps (source review, ledger creation, bug-class audit, duplicate/r43/variant checks, and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 0 refusal fallbacks). No patches, upstream submissions, or public prose were written (source audit only).
