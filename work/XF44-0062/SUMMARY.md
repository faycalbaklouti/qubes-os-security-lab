# Summary — XF44-0062 (`xen/arch/x86/hvm/vmx/vvmx.c:1-1492`)

## Counts
- Chunk: `X44-0062` (`r44`, class `G`, `xen/arch/x86/hvm/vmx/vvmx.c:1-1492`)
- Functions reviewed: `71` (`ledger_check.py`: `OK X44-0062 rows=71`)
- `clean`: `5` (`vcpu_relinquish_resources`, `nvmx_domain_relinquish_resources`, `unmap_msr_bitmap`, `unmap_io_bitmap`, `nvmx_eptp_update`)
- `lead`: `17` function rows, grouped into `7` distinct defects (`X44-0062-01` through `X44-0062-07`)
- `unreachable`: `49`
- `not-built`: `0`

## Reachability under Qubes OS defaults
`scope.tsv` notes that nested virtualization is off by default. Verified against code and config: Qubes disables `vmx`/`svm` in `qubes-core-admin/templates/libvirt/xen.xml:25-27`, `tools/libs/light/libxl_create.c:468` defaults `nested_hvm` to `false`, and `HVM_PARAM_NESTEDHVM` returns `-EINVAL` (`xen/arch/x86/hvm/hvm.c:4166,4442`), so guests cannot enable `XEN_DOMCTL_CDF_nested_virt`. Five entry/teardown functions (`nvmx_eptp_update`, `nvmx_domain_relinquish_resources`, `nvmx_purge_vvmcs`, `vcpu_relinquish_resources`, `nvmx_vcpu_destroy`, plus `unmap_io_bitmap`, `unmap_msr_bitmap`, `__clear_current_vvmcs`) execute unconditionally on every HVM/PVH qube, but operate as safe no-ops when `nestedhvm_enabled(d)` is false. All 7 leads require `nestedhvm_enabled(d)`.

## Leads by rating

High defect / low trigger under Qubes defaults (all gated by `nestedhvm_enabled(d)`, present in `r44`, `r43`, and upstream `dev-qubes`):
- `X44-0062-01` (`vvmx.c:159`): Cross-pCPU `__vmpclear(nv_n2vmcx_pa)` and stale `current_vmcs` before freeing L2 VMCS page (`nvmx_vcpu_destroy`, `__clear_current_vvmcs`).
- `X44-0062-02` (`vvmx.c:435`): `decode_vmx_inst` uses `addr_size` as operand length and leaves upper bytes of `*poperandS` uninitialized, leaking 4-6 bytes of Xen stack via `nvmx_handle_vmwrite` (`vvmx.c:1971`).
- `X44-0062-03` (`vvmx.c:717`): `nvmx_update_apic_access_address` and `nvmx_update_virtual_apic_address` check `get_page_from_gfn()` only with `ASSERT()` (`put_page(NULL)` panic in release builds) and drop page references immediately while MFNs remain programmed in hardware VMCS (physical page UAF / missing RO check).
- `X44-0062-04` (`vvmx.c:652`): Unsanitized guest VMCS controls (`nvmx_update_secondary_exec_control`, `nvmx_update_pin_control`, `nvmx_update_exit_control`, `nvmx_update_entry_control`, `nvmx_update_exec_control`) hit debug `ASSERT()` crashes and load arbitrary controls plus raw guest `VMCS_LINK_POINTER` (`load_shadow_guest_state`, `vvmx.c:879`) into hardware N2 VMCS.
- `X44-0062-05` (`vvmx.c:842`): `nvmx_purge_vvmcs` unmaps `nv_vvmcx` and clears `vmcs_shadow_maddr` without calling `nvmx_clear_vmcs_pointer` on `VMXOFF`, failed `VMPTRLD`, or domain teardown (physical page UAF via live `VMCS_LINK_POINTER`).
- `X44-0062-06` (`vvmx.c:1166`): `nvmx_set_vmcs_pointer` binds hardware shadow VMCS directly to a guest-writable RAM page, enabling guest-triggered `__vmptrld` `BUG()` host panic on `revision_id` modification (plus missing `vvmcs_buf == NULL` fallback check in `vvmcs_to_shadow_bulk` / `shadow_to_vvmcs_bulk`).
- `X44-0062-07` (`vvmx.c:553`): TOCTOU double-fetch of vVMCS `CPU_BASED_VM_EXEC_CONTROL` in non-shadowing mode causes `NULL` dereference of `nvmx->iobitmap[0]` in `_shadow_io_bitmap` and x2APIC MSR-bitmap bypass in `update_msrbitmap`.

## Model record
- Source review, ledger, checklist, duplicate/variant checks, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, verified from session transcript; no refusal fallbacks).
- No patches, upstream prose, or user-facing docs were authored.
