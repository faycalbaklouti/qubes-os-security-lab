# Summary — Lane XF44-0052 (Chunk X44-0052)

Chunk: `X44-0052` | tree `r44` | class `G` | `xen/arch/x86/hvm/viridian/viridian.c:1-1232` (1,232 lines, 32 functions)

## Function Counts (`LEDGER.tsv`)
- Total functions: **32**
- `clean`: **21**
- `lead`: **2** (`guest_wrmsr_viridian`, `guest_rdmsr_viridian` — both part of `LEAD X44-0052-01`)
- `unreachable`: **9** (`viridian_vcpu_init`, `viridian_domain_init`, `viridian_save_domain_ctxt`, `viridian_load_domain_ctxt`, `__hvm_register_VIRIDIAN_DOMAIN_save_and_restore`, `viridian_save_vcpu_ctxt`, `viridian_load_vcpu_ctxt`, `__hvm_register_VIRIDIAN_VCPU_save_and_restore`, `parse_viridian_version`)
- `not-built`: **0** (`CONFIG_VIRIDIAN` defaults to `y` and all 32 functions are compiled in `xen-syms`)

## Leads by Confidence
- **Low defect / High trigger under Qubes defaults (1 lead):**
  - `LEAD X44-0052-01` (`xen/arch/x86/hvm/viridian/viridian.c:442`, also `:359`): `guest_rdmsr_viridian()` and `guest_wrmsr_viridian()` index `vv->crash_param[idx]` using guest-controlled MSR index `idx - HV_X64_MSR_CRASH_P0` without `array_access_nospec()` / `array_index_nospec()`, unlike sibling Viridian MSR handlers (`synic.c:154,264`, `time.c:366,391,471,495`) and `hvm.c`/`msr.c` under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Present identically in `r43` and newest upstream `QubesOS/xen` (`119f9b8f47`).

## Reachability Note Check (`scope.tsv`)
- `scope.tsv` states: *"reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"*.
- **Correction from source verification:** Under Qubes OS defaults, `viridian.c` runtime handlers (`cpuid_viridian_leaves`, `guest_wrmsr_viridian`, `guest_rdmsr_viridian`, `viridian_hypercall`) are reached by **every HVM qube** (`sys-net`, `sys-usb`, HVM AppVMs/Standalones), **not PVH qubes**. Although `qubes-core-admin/templates/libvirt/xen.xml:79-84` emits `<viridian/>` whenever `vm.virt_mode != 'pv'`, `tools/libs/light/libxl_x86.c:471-474` calls `hvm_set_viridian_features()` only when `info->type == LIBXL_DOMAIN_TYPE_HVM`, leaving `HVM_PARAM_VIRIDIAN == 0` (`is_viridian_domain(d) == false`) on PVH qubes, and `hvm_allow_set_param()` (`xen/arch/x86/hvm/hvm.c:4180`) denies a guest (`d == current->domain`) from setting `HVM_PARAM_VIRIDIAN` on itself. For PVH qubes, only `viridian_{domain,vcpu}_{init,deinit}` execute during domain lifecycle.

## Non-Lead Observations
- `vpmask_set()` (`viridian.c:565-567`): `__set_bit(vp, vpmask->mask)` follows `if ( vp >= HVM_MAX_VCPUS ) break;` without `array_index_nospec()`; not promoted to a lead because `vp` is bounded to `0..4095` (+511 bytes into per-CPU `.bss.percpu`), `__set_bit` is a bit-set store with no return value, and Xen does not wrap `set_bit`/`__set_bit` in `array_index_nospec` elsewhere.
- `enable_hypercall_page()` (`viridian.c:275`) and `viridian_map_guest_page()` (`viridian.c:1055`): pass `NULL` for `p2m_type_t *t`, allowing writes to guest-owned `p2m_ram_ro` pages and omitting `paging_mark_dirty()`; grant mappings return `NULL` from `get_page_from_mfn_and_type()`, and `CONFIG_MEM_SHARING`/`CONFIG_MEM_PAGING` are disabled in Qubes.
- `guest_wrmsr_viridian()` (`viridian.c:350-380`) and `viridian_hypercall()` (`viridian.c:948-984`): do not gate `HV_X64_MSR_CRASH_*` on `HVMPV_crash_ctl` or flush/IPI hypercalls on `HVMPV_hcall_remote_tlb_flush` / `HVMPV_hcall_ipi` / `HVMPV_ex_processor_masks`; all operate solely on `current->domain`.
- `viridian_save_domain_ctxt()` (`viridian.c:1106`): comma operator instead of semicolon (`ctxt.guest_os_id = vd->guest_os_id.raw,`), benign syntax quirk in dom0-only save path.
- `parse_viridian_version()` (`viridian.c:1197-1212`): `simple_strtoul()` result stored into `unsigned int n[i]` silently truncates values `> UINT_MAX` before the `typeof(viridian_build)` check; boot-only `__init` command-line parser.

## Model Record
- All steps (source reading, caller/config tracing, bug-class audit, duplicate search, variant analysis, and deliverable authoring): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript.
