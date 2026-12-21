# Summary — XF43-0020 (`X43-0020`, `xen/arch/x86/hvm/hvm.c:4247-5460`, tree `r43`)

## Counts

| Metric | Count | Functions |
|---|---:|---|
| Functions reviewed | 15 | All 15 functions in `chunks/X43-0020.tsv` (`xen/arch/x86/hvm/hvm.c:4247-5460`) |
| `clean` | 8 | `hvm_set_param`, `hvmop_set_param`, `hvm_allow_get_param`, `hvm_get_param`, `hvmop_get_param`, `do_hvm_op`, `hvm_get_segment_register`, `hvm_set_segment_register` |
| `lead` | 3 | `do_altp2m_op` (5 leads), `compat_altp2m_op` (1 lead), `hvmop_get_mem_type` (1 lead) |
| `unreachable` | 4 | `hvm_debug_op`, `hvm_toggle_singlestep`, `hvm_fast_singlestep`, `hvm_copy_context_and_params` |
| `not-built` | 0 | All 15 functions have `built=yes` in `r43` |

`ledger_check.py X43-0020 LEDGER.tsv`: `OK X43-0020 rows=15` (exit 0).

## Scope Note Correction

`scope.tsv` lists `xen/arch/x86/hvm/hvm.c` as reached by every HVM or PVH qube. In `r43`, `HYPERVISOR_hvm_op` (`xen/include/hypercall-defs.c:274`) also exposes `do_hvm_op` to PV64 stub domains, which hold `XSM_TARGET` / `XSM_DM_PRIV` permissions on their target HVM domain (`HVMOP_set_param`, `HVMOP_get_param`, `HVMOP_get_mem_type`, and `HVMOP_altp2m` when enabled).

## Leads by Confidence

### Highest priority (reachable under Qubes defaults)
1. **`X43-0020-01`** (`xen/arch/x86/hvm/hvm.c:5061`, `hvmop_get_mem_type`) — `defect: high`, `trigger under Qubes defaults: medium`
   - Calls `get_gfn_query_unlocked(d, a.pfn, &t)` with no p2m lock and no `d->is_dying` check, racing `p2m_teardown()` -> `hap_free()` -> `free_domheap_page()` on target destruction (stubdom caller) and racing non-atomic L2 PTE reads in `p2m_pt_get_entry()` against order-9 superpage replacement on AMD NPT (2-vCPU self-triggerable).
   - Unchanged in `r44` and newest upstream `4.23-unstable` (`119f9b8f47`). Previously recorded in tracker under `work/XF44-0038/FINDINGS.md` (`X44-0038-01`) and `work/XF44-0108/FINDINGS.md` (`X44-0108-01`).

### High defect, low trigger under Qubes defaults (`HVM_PARAM_ALTP2M` disabled by default)
2. **`X43-0020-02`** (`xen/arch/x86/hvm/hvm.c:4638`, `do_altp2m_op`) — `defect: high`, `trigger under Qubes defaults: low`
   - Missing `d->is_dying` check allows NULL pointer dereference and xenheap UAF on `d->arch.altp2m_eptp` / `altp2m_visible_eptp` freed without `altp2m_list_lock` by `hap_teardown()`. Same in `r44` and `4.23-unstable`; matches `X44-0038-02`.
3. **`X43-0020-03`** (`xen/arch/x86/hvm/hvm.c:4690`, `do_altp2m_op`) — `defect: high`, `trigger under Qubes defaults: low`
   - `HVMOP_altp2m_set_domain_state` mutates `d->arch.altp2m_active` and vCPU altp2m state without locking against concurrent foreign callers and publishes `altp2m_active = true` before initializing altp2m 0 / vCPUs (NULL deref in `altp2m_vcpu_initialise` or `BUG_ON(!orig)` in `p2m_set_altp2m`). Same in `r44` and `4.23-unstable`; matches `X44-0038-03`.

### Medium defect, low trigger under Qubes defaults (`HVM_PARAM_ALTP2M` disabled by default)
4. **`X43-0020-04`** (`xen/arch/x86/hvm/hvm.c:4732`, `do_altp2m_op`) — `defect: medium`, `trigger under Qubes defaults: low`
   - Raw `d->vcpu[a.u.enable_notify.vcpu_id]` at `4732` and `4754` omits `domain_vcpu()` (`array_index_nospec` + NULL check) and reads the wrong union field in `disable_notify`. Same in `r44` and `4.23-unstable`; matches `X44-0038-04`.
5. **`X43-0020-07`** (`xen/arch/x86/hvm/hvm.c:4977`, `compat_altp2m_op`) — `defect: medium`, `trigger under Qubes defaults: low`
   - Double-fetch TOCTOU between `compat_altp2m_op:4977` and `do_altp2m_op:4607` via `default: return do_altp2m_op(arg)` lets a 32-bit guest bypass compat handle translation for `HVMOP_altp2m_set_mem_access_multi` while `current->hcall_compat == true`. Same in `r44` and `4.23-unstable`; matches `X44-0038-07`.

### Low defect, low trigger under Qubes defaults (`HVM_PARAM_ALTP2M` disabled by default)
6. **`X43-0020-05`** (`xen/arch/x86/hvm/hvm.c:4848`, `do_altp2m_op`) — `defect: low`, `trigger under Qubes defaults: low`
   - Truncates `long` continuation index from `p2m_set_mem_access_multi()` into signed 32-bit `int rc`, sign-flipping indices `>= 0x80000000`. Same in `r44` and `4.23-unstable`; matches `X44-0038-05`.
7. **`X43-0020-06`** (`xen/arch/x86/hvm/hvm.c:4789`, `do_altp2m_op`) — `defect: low`, `trigger under Qubes defaults: low`
   - `HVMOP_altp2m_set_suppress_ve_multi` clamps `last_gfn` against byte-level `max_phys_addr` instead of max GFN (`>> PAGE_SHIFT`), over-bounding by 4096x. Same in `r44` and `4.23-unstable`; matches `X44-0038-06`.

## Model Record

- Source review, bug-class pass, variant analysis, duplicate checks, and internal lane reports (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallback triggered; no submitted code or public prose written).
