# Summary — Chunk X44-0117 (`r44`, Lane `XF44-0117`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 43 |
| clean | 17 |
| lead | 2 |
| unreachable | 24 |
| not-built | 0 |
| Distinct leads in `FINDINGS.md` | 3 |

`ledger_check.py X44-0117 LEDGER.tsv`: `OK X44-0117 rows=43`.

## Leads by Confidence

### High defect / Medium trigger under Qubes defaults
1. **LEAD X44-0117-01** (`xen/arch/x86/mm/hap/guest_walk.c:69`, `hap_p2m_ga_to_gfn`): On `!top_page`, clears only `PFEC_page_present` (and `PFEC_insn_fetch` if `!NX && !SMEP`), leaving synthetic `PFEC_implicit` (`1U << 18`) set in `*pfec`. Reached via `hvmemul_linear_to_phys` (`emulate.c:896, 911`) without masking, causing a host panic on debug Xen builds (`vmx.c:2012` / `svm.c:1352` `ASSERT`) and VM-entry failure (`VMX_INSN_INVALID_CONTROL_STATE`) + VMCS console dump + self-`domain_crash()` on release Intel VMX builds. Present in `r43` and unfixed in upstream `dev-qubes`.
2. **LEAD X44-0117-02** (`xen/arch/x86/mm/hap/hap.c:72`, `hap_track_dirty_vram`): Missing `d->is_dying` check under `paging_lock(d)` (checked only unsynchronized at `dm.c:54` before `vzalloc`). A compromised stub domain racing `XEN_DMOP_track_dirty_vram` against `hap_teardown` (`hap.c:638`) reallocates `d->arch.hvm.dirty_vram.hap` after `total_pages` drops to 0; `paging_final_teardown` skips `hap_teardown` and `hap_final_teardown` does not free it, permanently leaking `struct hap_dirty_vram` in Xen heap and executing p2m ops on a torn-down domain. Present in `r43` and unfixed in upstream `dev-qubes` (same pattern in `shadow_track_dirty_vram`, off in Qubes).

### Medium defect / High trigger under Qubes defaults
3. **LEAD X44-0117-03** (`xen/arch/x86/mm/hap/hap.c:127`, `hap_track_dirty_vram`): Steady-state tracking calls `domain_pause(d)` and `p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap)` (`p2m.c:2192-2218`), looping up to 262,144 PFNs (`GB(1) >> PAGE_SHIFT`) under `p2m_lock(p2m)` without hypercall preemption (contrasting with 256-PFN preemption batches in sibling `dm_op` handlers `set_mem_type` and `XEN_DMOP_map_mem_type_to_ioreq_server`), amplifiable via 64 `XEN_DMOP_pin_memory_cacheattr` entries. Present in `r43` and unfixed in upstream `dev-qubes`.

## `scope.tsv` Reachability Check

- `guest_walk.c` / `guest_walk_{2,3,4}.c` (class `G`): accurate — reached by HVM and PVH qubes via `paging_gva_to_gfn`.
- `hap.c` (class `G`): accurate overall — 17 functions are guest- or stubdom-reachable (including `hap_track_dirty_vram` via `XEN_DMOP_track_dirty_vram`), while 14 functions are dom0-only (`do_domctl` / domain lifecycle).
- `nested_ept.c` (class `G` in `scope.tsv`): **overbroad under Qubes defaults** — all 10 functions are reachable only through `vvmx.c:2326` and `vvmx.c:2356`, both gated on `nestedhvm_enabled(d)` (`XEN_DOMCTL_CDF_nested_virt`, dom0-only at domain creation; explicitly disabled by `qubes-core-admin/templates/libvirt/xen.xml:25-27` and rejected via `HVM_PARAM_NESTEDHVM` at `hvm.c:4166`). All 10 functions are therefore `unreachable` under Qubes defaults.

## Model Record

- Model from session transcript (`PI_SESSION_FILE`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — used for 100% of assistant turns across all steps (source reading, caller/callee tracing, LEDGER generation, bug-class checklist, duplicate/`r43`/variant/Qubes-default checks, and report authoring). No refusal fallbacks occurred.
