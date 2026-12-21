# Summary — XF44-0118 (Chunk X44-0118)

Chunk: `X44-0118` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | class `G` (priority `G06 memory ops`) | 249 lines | 4 functions in `xen/arch/x86/mm/hap/nested_hap.c:1-249`.

## Counts
- Total functions: 4
- `clean`: 0
- `lead`: 2 (`nestedhap_walk_L0_p2m`, `nestedhvm_hap_nested_page_fault`; 3 leads documented in `FINDINGS.md`)
- `unreachable`: 2 (`nestedp2m_write_p2m_entry_post`, `nestedhap_fix_p2m`)
- `not-built`: 0

Note: All 4 functions in this file are unreachable under Qubes OS defaults because nested virtualization is disabled; the 2 functions with `verdict=lead` carry concrete Xen hypervisor defects when nested HVM is enabled, while the other 2 functions are clean and marked `unreachable`.

`ledger_check.py X44-0118 LEDGER.tsv`: `OK X44-0118 rows=4`.

## Leads by confidence
1. **High defect / Low trigger under Qubes defaults** — `X44-0118-01` (`xen/arch/x86/mm/hap/nested_hap.c:139`, `nestedhap_walk_L0_p2m` + `nestedhvm_hap_nested_page_fault`): `nestedhap_walk_L0_p2m()` drops the host p2m lock (`p2m_put_gfn()` at line 139) without holding a page reference before `nestedhvm_hap_nested_page_fault()` locks `nested_p2m` (line 229) and calls `nestedhap_fix_p2m()` (line 230). A concurrent `XENMEM_decrease_reservation` on another vCPU of the same L1 domain can unmap `L1_gpa`, run `p2m_flush_nestedp2m()`, and free the backing MFN back to Xen/other domains before vCPU 0 inserts the stale `L0_gpa` as a writable `nested_p2m` entry. Present in `r43`, `r44`, and upstream `dev-qubes`. Requires non-default `XEN_DOMCTL_CDF_nested_virt`.
2. **High defect / Low trigger under Qubes defaults** — `X44-0118-03` (`xen/arch/x86/mm/hap/nested_hap.c:203`, `nestedhvm_hap_nested_page_fault`): commit `ff10aa9d8f` added `p2m_access_r_pw = 10` (`xen/include/xen/mem_access.h:63`) and `case p2m_access_r_pw:` (`nested_hap.c:216-218`), but did not update `ASSERT(p2ma_10 <= p2m_access_n2rwx)` at line 203 (`10 <= 9` fails, panicking debug builds). Additionally, the `default:` arm at lines 220-222 overwrites `p2ma_10 = p2m_access_n` before logging it. Stale `ASSERT` is `r44` and upstream `dev-qubes` only (not `r43`); requires debug build (`CONFIG_DEBUG=y`, off in Qubes), `XEN_DOMCTL_CDF_nested_virt`, and `vm_event` monitor setting `XENMEM_access_r_pw`.
3. **Medium defect / Low trigger under Qubes defaults** — `X44-0118-02` (`xen/arch/x86/mm/hap/nested_hap.c:119`, `nestedhap_walk_L0_p2m`): (a) `p2m_ioreq_server` passes `p2m_is_ram()` and `!p2m_is_readonly()` and is installed into `nested_p2m`, where `nested_p2m->ioreq.flags` is always `0` (`p2m_set_ioreq_server()` only updates `hostp2m`), so `ept_p2m_type_to_flags()` (`p2m-ept.c:100`) and `p2m_type_to_flags()` (`p2m-pt.c:76`) map the page writable and bypass ioreq write-trapping while leaking `nested_p2m->ioreq.entry_count` (same `ioreq.flags` variant also affects `altp2m`); (b) `p2m_mmio_direct` jumps to `direct_mmio_out` without checking `npfec.write_access` against `mmio_ro_ranges`, causing an infinite VM-exit loop when L2 writes to a read-only direct MMIO page. Present in `r43`, `r44`, and upstream `dev-qubes`. Requires non-default `XEN_DOMCTL_CDF_nested_virt`.

## `scope.tsv` reachability check
- `scope.tsv` classifies `xen/arch/x86/mm/hap/nested_hap.c` as `G` with the note: *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*.
- The qualifier *"nested p2m are off unless configured"* is accurate, and because this file contains **only** nested HAP/nested-p2m code (`nestedp2m_write_p2m_entry_post`, `nestedhap_fix_p2m`, `nestedhap_walk_L0_p2m`, `nestedhvm_hap_nested_page_fault`), **none** of its functions are reachable by an HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults:
  - `nestedhvm_enabled(d)` requires `d->options & XEN_DOMCTL_CDF_nested_virt` (`xen/arch/x86/include/asm/hvm/nestedhvm.h:28`), set only at domain creation (`xen/common/domain.c:898`).
  - `qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `vmx` and `svm` (`<!-- disable nested HVM -->`), and `libxl` defaults `nested_hvm` to `false` (`tools/libs/light/libxl_create.c:468`).
  - `HVM_PARAM_NESTEDHVM` is deprecated and rejected with `-EINVAL` (`xen/arch/x86/hvm/hvm.c:4166,4442`).
  - While `p2m_init_nestedp2m()` (`nested.c:41`) unconditionally allocates `d->arch.nested_p2m[]` and attaches `nestedp2m_write_p2m_entry_post` for every HVM domain, `p2m_teardown()` (`p2m-basic.c:148-194`) clears only the root page directly without calling `write_p2m_entry()`, and `p2m_flush_table_locked()` (`p2m.c:1403`) returns early when `np2m_base == P2M_BASE_EADDR`, so `nestedp2m_write_p2m_entry_post` is never invoked unless nested HVM is enabled.

## Model record
- Source review, caller/reachability tracing, bug-class checklist, duplicate/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session transcript: 85/85 assistant turns on `ai-gateway/gemini/gemini-4-neon`, no fallback models used).
- No fix code or public submission prose was written (defensive source-review lane only).
