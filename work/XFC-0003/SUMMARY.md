# C-0003 Audit Summary (`calib/3/xen/arch/x86/hvm/viridian/viridian.c`)

## Counts
- Total functions: 32
- Clean: 22
- Lead: 3 (`vpmask_set`, `hv_vpset_to_vpmask`, `guest_rdmsr_viridian` — covering 2 leads)
- Unreachable: 7 (`viridian_{save,load}_{domain,vcpu}_ctxt`, `__hvm_register_VIRIDIAN_{DOMAIN,VCPU}_save_and_restore`, `parse_viridian_version`)
- Not-built: 0

## Leads by Confidence
- **High (1):**
  - `LEAD C-0003-01` (`calib/3/xen/arch/x86/hvm/viridian/viridian.c:566`, `:648`): Out-of-bounds per-CPU bitmap write (up to 496 bytes past `per_cpu(hypercall_vpmask)` on release builds; `ASSERT` host crash on debug builds) in `hv_vpset_to_vpmask()` / `vpmask_set()`, reachable via `HVCALL_FLUSH_VIRTUAL_ADDRESS_{SPACE,LIST}_EX` and `HVCALL_SEND_IPI_EX` from any Viridian-enabled HVM guest or stubdom-enabled HVM guest (even without `HVMPV_ex_processor_masks`).
- **Medium (0):** none
- **Low (1):**
  - `LEAD C-0003-02` (`calib/3/xen/arch/x86/hvm/viridian/viridian.c:442`, also `:359`): Missing `array_index_nospec()` / `array_access_nospec()` on guest-indexed `vv->crash_param[idx]` in `guest_rdmsr_viridian()` (and store in `guest_wrmsr_viridian()`), inconsistent with sibling `viridian/{synic,time}.c` and `hvm.c` MSR handlers.

## Reachability Note Check (`scope.tsv`)
`scope.tsv` states `viridian.c` is reached by every HVM or PVH qube. In code, only `viridian_{domain,vcpu}_{init,deinit}` run unconditionally; runtime traps (`cpuid_viridian_leaves`, `guest_{rd,wr}msr_viridian`, `viridian_hypercall`) require `is_viridian_domain(d)` (`HVM_PARAM_VIRIDIAN` with `HVMPV_base_freq`). Default Linux PVH AppVMs have `HVM_PARAM_VIRIDIAN == 0` and cannot set it on themselves (`hvm.c:4179-4181`). However, Viridian-enabled HVM qubes (e.g., Windows) reach it directly, and any HVM qube's stub domain can set `HVM_PARAM_VIRIDIAN` once via `HVMOP_set_param` (`XSM_DM_PRIV` under `# CONFIG_XSM is not set`).

## Gate Verification
- `ledger_check.py C-0003 LEDGER.tsv`: passed (`OK C-0003 rows=32`).

## Model Record
- Source audit, caller/callee tracing, ledger, checklist, findings, summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`).
