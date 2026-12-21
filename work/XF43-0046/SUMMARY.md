# Summary: XF43-0046 (Chunk X43-0046, `xen/common/memory.c:1-1394`, tree `r43`)

## Scope and Function Counts

- **Chunk:** `X43-0046` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9, patches 507 and 511) | class `G` | `xen/common/memory.c:1-1394`
- **Functions total:** 20 (all `built=yes`)
  - `clean`: 13 (`max_order`, `__copy_mfn_to_guest_offset`, `guest_remove_page`, `decrease_reservation`, `propagate_node`, `xenmem_add_to_physmap`, `xenmem_add_to_physmap_batch`, `xatp_permission_check`, `ioreq_server_max_frames`, `resource_max_frames`, `acquire_ioreq_server`, `acquire_vmtrace_buf`, `_acquire_resource`)
  - `lead`: 6 functions producing 7 distinct leads (`increase_reservation`, `populate_physmap`, `memory_exchange` [2 leads], `construct_memop_from_reservation`, `get_reserved_device_memory`, `acquire_resource`)
  - `unreachable`: 1 (`parse_max_order`, `__init` boot parameter parser)
  - `not-built`: 0
- **Gate check (`ledger_check.py`):** `OK X43-0046 rows=20` (exit 0)
- **Timestamps (`LEDGER.times`):** 20 entries in source order (`2026-12-21T05:47:57Z` to `2026-12-21T06:07:46Z`)
- **Qubes patches verified in chunk:**
  - Patch 507 (`0507-xsa535-1.patch`, `guest_remove_page:317, 437-449`): verified intact and balanced on all paths.
  - Patch 511 (`0511-xsa537.patch`, `xenmem_add_to_physmap:933-945`): verified intact (unconditional `iommu_iotlb_flush_all()` before `put_page()`).

## `scope.tsv` Reachability Check

Class `G` is accurate, but the `scope.tsv` note for `xen/common/memory.c` has inaccuracies against `r43`:
1. "PoD ... are off unless configured" is incorrect: PoD is compiled in under `CONFIG_HVM=y`, and `populate_physmap()` checks only `d == curr_d`, letting a PV64 stub domain invoke `guest_physmap_mark_populate_on_demand()` at `MAX_ORDER` (18) on a non-passthrough HVM qube (`X43-0046-02`).
2. `XENMEM_reserved_device_memory_map` (`get_reserved_device_memory()`) lacks any XSM or privilege check, so every unprivileged qube reaches it (`X43-0046-03`).
3. `xen/common/memory.c` implements `XENMEM_*` memory ops, not MMU hypercalls (`arch/x86/mm.c`).
4. Any 64-bit HVM/PVH qube can issue 32-bit compat hypercalls via `hvm_hypercall()` -> `compat_memory_op()` -> `do_memory_op()` (`CONFIG_COMPAT=y`), exposing `increase_reservation()` (`X43-0046-01`).

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **X43-0046-01** (`xen/common/memory.c:144`, with `xen/common/compat/memory.c:122,509-516`): `increase_reservation()` skips populating `a->extent_list` for translated (HVM/PVH) domains while `compat_memory_op()` leaves `COMPAT_ARG_XLAT` uninitialized and hits `BUG_ON(pfn != nat.rsrv->extent_start.p[start_extent])`, crashing the host from any default HVM or PVH qube using 32-bit compat hypercalls. **Duplicate of XSA-550** (2026-12-11, upstream `5bbc5247c3`, stable-4.19 `272fc1e923`, tracker `11327-03` / `X44-0130-01`), **still absent from `r43` (4.19.6-9)** and `r44` (4.22.0-1).

### High defect / Medium trigger under Qubes defaults
- **X43-0046-02** (`xen/common/memory.c:171,212`): `populate_physmap()` omits a control-domain check on `MEMF_populate_on_demand` (checking only `d == curr_d`) and raises the order cap to `MAX_ORDER` (18), allowing a PV64 stub domain targeting a non-passthrough HVM qube to execute 262,144 unpreempted `mark_populate_on_demand(order=0)` iterations per extent with an odd `gpfn`. Same in `r44` and upstream `119f9b8f47`; matches tracker `X44-0132-02` / `X44-0133-02` / `EXP-U4-04`.

### Medium defect / High trigger under Qubes defaults
- **X43-0046-03** (`xen/common/memory.c:1079`, caller `memory.c:1838` and `compat/memory.c:382`): `XENMEM_reserved_device_memory_map` (toolstack-only `__XEN_TOOLS__`) has no XSM or privilege check, exposing host ACPI RMRR/IVMD physical ranges and PCI SBDF topology to any unprivileged qube and an unpreempted up-to-65,536-iteration `pcidevs_lock()` BDF walk on AMD-Vi hosts. Same in `r44` and upstream `119f9b8f47`; matches tracker `X44-0132-08` / `X44-0133-01`.

### High defect / Low trigger under Qubes defaults
- **X43-0046-04** (`xen/common/memory.c:1326,1356`): `_acquire_resource()` (`acquire_ioreq_server()`, `gnttab_acquire_resource()`, `acquire_vmtrace_buf()`) returns raw MFNs after dropping locks without page references, and x86 `set_foreign_p2m_entry()` ignores `fd` while `p2m_entry_modify()` checks only `page_get_owner_and_reference() != NULL`. Concurrent free (`XEN_DMOP_destroy_ioreq_server` or `GNTTABOP_set_version(1)`) and reallocation to another domain lets a translated (`paging_mode_translate`) `XSM_DM_PRIV` caller map a third-party domain's page RW. Low trigger in stock Qubes 4.3 because stubdoms and dom0 are PV64 (`!paging_mode_translate`); high on PVH stubdom or PVH dom0. Same in `r44` and upstream `119f9b8f47`; matches tracker `X44-0132-09` / `X44-0099-02`.

### Medium defect / Low trigger under Qubes defaults
- **X43-0046-05** (`xen/common/memory.c:596,655,673-674`): Incomplete XSA-212 fix — native `memory_exchange()` omits the `nr_exchanged` chunk-alignment check (present in `compat_memory_op:172`), validating `[nr_exchanged, in.nr_extents - 1]` with `guest_handle_subrange_okay()` while reading up to 511 entries earlier via unchecked `__copy_from_guest_offset()`. Mitigated from Xen memory reads in Qubes `r43` by `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` (`guest_access_mask_ptr`). Same in `r44` and upstream `119f9b8f47`; matches tracker `X44-0132-06`.
- **X43-0046-06** (`xen/common/memory.c:831`): `memory_exchange()` `fail:` path frees stolen ownerless input pages (`MEMF_no_refcount`) on a dying PV domain without decrementing `d->tot_pages` or calling `put_domain(d)`, leaking `d` permanently. Requires `current->domain != d` on a PV target concurrently with `domain_kill(d)` (dom0-only under Qubes defaults). Same in `r44` and upstream `119f9b8f47`; matches tracker `X44-0132-05`.

### Low defect / Low trigger under Qubes defaults
- **X43-0046-07** (`xen/common/memory.c:1057`): `construct_memop_from_reservation()` indexes `d->vnuma->vnode_to_pnode[vnode]` with guest-controlled `vnode` without `array_index_nospec()` (Spectre v1) and executes before `xsm_memory_adjust_reservation()` (`do_memory_op:1438`). Unreachable under Qubes defaults because `d->vnuma` is `NULL` unless dom0 explicitly configures vNUMA. Same in `r44` and upstream `119f9b8f47`; not previously listed in tracker (`XF44-0132` marked the function clean).

## Model Record (from Session Transcript)

- **Source review, per-function ledger (`LEDGER.tsv` / `LEDGER.times`), bug-class audit (`CHECKLIST.md`), duplicate/variant analysis (`FINDINGS.md`), and summary (`SUMMARY.md`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — 100% of assistant turns in session transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0046--/2026-12-21T05-39-01-173Z_01a2971c-41b5-7c48-87c6-d6bd8d4c0b24.jsonl` (including one refusal-fallback retry on the same model `ai-gateway/gemini/gemini-4-neon`).
- **Submitted code / public prose written:** none (defensive source review lane only).
