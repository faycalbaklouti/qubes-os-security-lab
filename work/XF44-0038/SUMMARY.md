# Summary — Lane XF44-0038 (Chunk X44-0038)

- **Chunk:** `X44-0038` | tree `r44` | class `G` | `xen/arch/x86/hvm/hvm.c:4457-5464` (1,008 lines)
- **Model used (all steps — source review, bug-class checklist, variant/duplicate analysis, deliverables):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session env and transcript with zero fallback switches). No fix code or public prose was written (source-review finder lane only).

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 12 | All 12 functions in `chunks/X44-0038.tsv` |
| `clean` | 5 | `hvm_get_param`, `hvmop_get_param`, `do_hvm_op`, `hvm_get_segment_register`, `hvm_set_segment_register` |
| `lead` | 3 | `do_altp2m_op` (5 leads), `compat_altp2m_op` (1 lead), `hvmop_get_mem_type` (1 lead) |
| `unreachable` | 3 | `hvm_debug_op`, `hvm_toggle_singlestep`, `hvm_fast_singlestep` |
| `not-built` | 1 | `hvm_copy_context_and_params` (`CONFIG_MEM_SHARING` not set) |

`ledger_check.py X44-0038 LEDGER.tsv`: `OK X44-0038 rows=12`.

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

### High defect, Medium trigger under Qubes defaults (1)
- **LEAD X44-0038-01** (`xen/arch/x86/hvm/hvm.c:5054`, `hvmop_get_mem_type`): calls `get_gfn_query_unlocked(d, a.pfn, &t)` with no `p2m_read_lock` and no `d->is_dying` check. Directly reachable by default Qubes HVM/PVH qubes and PV64 stubdoms:
  - On AMD NPT, `p2m_pt_get_entry` (`p2m-pt.c:873-906`) performs non-atomic multi-reads of `*l2e` while a live 2-vCPU qube can issue order-9 (`CONFIG_DOMU_MAX_ORDER = 9`) `XENMEM_populate_physmap` superpage updates.
  - On Intel EPT and AMD NPT, `p2m_teardown` -> `hap_free` (`hap.c:265-270`) immediately returns intermediate EPT/NPT pages to the global domheap via `free_domheap_page` on dying domains while `hvmop_get_mem_type` walks them unlocked (gated in normal `libxl__domain_destroy` by stubdom pause ordering unless target is torn down independently or stubdom pause is delayed).

### High defect, Low trigger under Qubes defaults (2)
- **LEAD X44-0038-02** (`xen/arch/x86/hvm/hvm.c:4600`, `do_altp2m_op`): `rcu_lock_domain_by_any_id(a.domain)` lacks a `d->is_dying` check; after `hap_teardown` frees and NULLs `d->arch.altp2m_eptp` and `d->arch.altp2m_visible_eptp` (without holding `altp2m_list_lock`), `HVMOP_altp2m_set_domain_state(state=1)` bypasses `!d->arch.altp2m_active` and dereferences NULL `d->arch.altp2m_eptp[0]` in `p2m_init_altp2m_by_id` (and concurrent altp2m ops UAF xenheap pages). Off by default in Qubes (`altp2m` disabled).
- **LEAD X44-0038-03** (`xen/arch/x86/hvm/hvm.c:4658`, `do_altp2m_op`): `HVMOP_altp2m_set_domain_state` mutates `d->arch.altp2m_active` using only `domain_pause_except_self(d)` with no lock serializing remote callers (such as two stubdom vCPUs), allowing a race with `HVMOP_altp2m_vcpu_enable_notify` that permanently leaks a `veinfo_pg` page ref (because `hap_teardown` skips `altp2m_vcpu_disable_ve` when `altp2m_active == false`), `p2m->active_vcpus` underflow, and stuck half-updated state. Off by default in Qubes (`altp2m` disabled).

### Medium defect, Low trigger under Qubes defaults (4)
- **LEAD X44-0038-04** (`xen/arch/x86/hvm/hvm.c:4700`, `do_altp2m_op`): `HVMOP_altp2m_vcpu_enable_notify` (`hvm.c:4700`) and `HVMOP_altp2m_vcpu_disable_notify` (`hvm.c:4722`) index `d->vcpu[a.u.enable_notify.vcpu_id]` directly instead of calling `domain_vcpu()`, omitting both `array_index_nospec()` (Spectre v1 OOB gadget in `XEN_ALTP2M_limited`/`mixed` mode) and a `v == NULL` check (NULL deref if `d->vcpu[vcpu_id]` is unallocated), plus wrong union member name at line 4722. Off by default in Qubes.
- **LEAD X44-0038-05** (`xen/arch/x86/hvm/hvm.c:4828`, `do_altp2m_op`): `int rc` truncates the `long` continuation index returned by `p2m_set_mem_access_multi()`, breaking continuation and returning a wrapped negative integer when `nr > INT_MAX` and preemption occurs at `start >= 0x80000000`. Off by default in Qubes.
- **LEAD X44-0038-06** (`xen/arch/x86/hvm/hvm.c:4757`, `do_altp2m_op`): `HVMOP_altp2m_set_suppress_ve_multi` computes `max_phys_addr = (1UL << d->arch.cpuid->extd.maxphysaddr) - 1` (bytes, missing `- PAGE_SHIFT`) and clamps `last_gfn` against it, 4096x above architectural GFN width. Off by default in Qubes.
- **LEAD X44-0038-07** (`xen/arch/x86/hvm/hvm.c:4991`, `compat_altp2m_op`): double-fetch TOCTOU between `hvm.c:4968` and `do_altp2m_op` (`hvm.c:4569`) via `default: return do_altp2m_op(arg);` allows a 32-bit/compat caller to flip `arg->cmd` to `HVMOP_altp2m_set_mem_access_multi` and pass untranslated 64-bit guest handles (including `COMPAT_ARG_XLAT_VIRT_BASE`, which `copy_from_user_hvm` reads via `memcpy` when `current->hcall_compat` is true). Off by default in Qubes.

## `scope.tsv` Reachability Note Check
- `scope.tsv` states `xen/arch/x86/hvm/hvm.c` is reached by every HVM or PVH qube with nested virtualisation and vPMU off by default.
- Discrepancy observed in this chunk: `do_hvm_op` (`__HYPERVISOR_hvm_op`) is also registered for **PV64** domains (`xen/include/hypercall-defs.c:272`), so **PV64 stub domains** reach `hvmop_get_param`, `hvmop_get_mem_type`, and `do_altp2m_op` on their target HVM domain (`XSM_TARGET`/`XSM_DM_PRIV`). In addition to nested virtualisation and vPMU, `altp2m` and `vm_event` are also off by default under Qubes defaults (and `CONFIG_MEM_SHARING`, `CONFIG_SHADOW_PAGING`, `CONFIG_TRACEBUFFER` are unset in `xen/.config`).

## Deliverables
- Local (`/srv/lanes/XF44-0038/`) and lab host (`aws:/srv/qubes-lab/runs/completion-20261212/XF44-0038/`):
  - `LEDGER.tsv`
  - `LEDGER.times`
  - `CHECKLIST.md`
  - `FINDINGS.md`
  - `SUMMARY.md`
  - `STATUS`
