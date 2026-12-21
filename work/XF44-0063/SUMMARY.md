# Summary — Lane XF44-0063 (Chunk X44-0063)

Chunk: `X44-0063` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` (`G02 HVM emulation`) | File: `xen/arch/x86/hvm/vmx/vvmx.c:1493-2828` (1,336 lines, 23 functions).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 23 |
| `clean` | 9 |
| `lead` | 13 |
| `unreachable` | 1 |
| `not-built` | 0 |

`ledger_check.py`: `OK X44-0063 rows=23`.

## Reachability Under Qubes OS Defaults

`scope.tsv` notes that `vvmx.c` is class `G` with nested virtualization off by default. Source verification confirms:
- Three entry points in this chunk run for HVM/PVH qubes under Qubes defaults (`nvmx_switch_guest`, `nvmx_handle_vmx_insn`, `nvmx_msr_read_intercept`), and all three fail closed immediately when `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled(d)`) is false.
- Under Qubes OS defaults, nested virtualization is disabled (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `tools/libs/light/libxl_create.c:468`), and guests cannot enable it (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` at `xen/arch/x86/hvm/hvm.c:4166`).
- Therefore, **no lead in this chunk is triggerable under Qubes OS defaults** (`trigger under Qubes defaults: low` for all 13 leads). All 13 leads require an Intel VMX host with `nested_virt` explicitly enabled by dom0 for the attacking domain.
- `start_nested_vmx` (`vvmx.c:2813`) is `__init` (boot-only, verdict `unreachable`).

## Leads by Defect Rating

### Defect: High (4 leads — all `trigger under Qubes defaults: low`)
- **X44-0063-01** (`xen/arch/x86/hvm/vmx/vvmx.c:1588`, also `:1785` / `:199`): `nvmx_handle_vmxoff` and failing `nvmx_handle_vmptrld` switch-away call `nvmx_purge_vvmcs` without calling `nvmx_clear_vmcs_pointer`, leaving `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` set and hardware `VMCS_LINK_POINTER` pointing to an un-`VMCLEAR`ed, unpinned guest MFN (physical page UAF / cross-domain memory corruption once freed via `XENMEM_decrease_reservation` and reallocated).
- **X44-0063-02** (`xen/arch/x86/hvm/vmx/vvmx.c:1971`): `nvmx_handle_vmwrite` leaves local `unsigned long operand;` uninitialized; a `0x67` address-size override (or 32-bit/16-bit protected mode) causes `decode_vmx_inst` to copy only 2 or 4 bytes into `operand`, writing 4-6 uninitialized Xen hypervisor stack bytes into a 64-bit vVMCS field (`IO_BITMAP_A`/`B`/`MSR_BITMAP`, trapped even with VMCS shadowing enabled) that L1 reads back with `VMREAD`.
- **X44-0063-03** (`xen/arch/x86/hvm/vmx/vvmx.c:2530`): `nvmx_n2_vmexit_handler` (`EXIT_REASON_IO_INSTRUCTION`) dereferences `nvmx->iobitmap[port >> 15]` without a NULL check (unlike the adjacent `nvmx->msrbitmap` NULL check at line `2510`), allowing a 2-vCPU L1 guest sharing a vVMCS to cause a ring-0 NULL pointer dereference / host panic (DoS).
- **X44-0063-05** (`xen/arch/x86/hvm/vmx/vvmx.c:1623`): `set_vvmcs_launched` allocates an uncharged Xen heap `struct vvmcs_list` per distinct MFN `VMLAUNCH`ed with no cap, no cleanup on `VMXOFF` or page removal, and unpreempted O(N) linear walks in `vvmcs_launched`/`clear_vvmcs_launched` (Xen heap exhaustion / host DoS).

### Defect: Medium (4 leads — all `trigger under Qubes defaults: low`)
- **X44-0063-04** (`xen/arch/x86/hvm/vmx/vvmx.c:1986`): 64-bit `vmcs_encoding` is truncated to `u32` in `set_vvmcs_safe`/`get_vvmcs_safe` while `nvmx_handle_vmwrite` switches on the full 64-bit `vmcs_encoding`, letting non-zero upper 32 bits bypass `unmap_io_bitmap`/`unmap_msr_bitmap` cache invalidation.
- **X44-0063-06** (`xen/arch/x86/hvm/vmx/vvmx.c:1573`): `nvmx_handle_vmxon` executes `__vmpclear`, `copy_domain_page`, and `__vmptrld` on current's VMCS with interrupts enabled, without `vmcs_lock`, and while `this_cpu(current_vmcs)` still points to `vmcs_pa`.
- **X44-0063-08** (`xen/arch/x86/hvm/vmx/vvmx.c:2480`): `case VMX_EXIT_REASONS_FAILED_VMENTRY:` in `nvmx_n2_vmexit_handler` is unreachable dead code because hardware ORs bit 31 with the basic exit reason, causing any failed L2 vmentry to hit `default: domain_crash(v->domain)` (plus missing handlers for `PML_FULL`, `VMFUNC`, `XSAVES`, `XRSTORS`, `INVPCID`, etc.).
- **X44-0063-09** (`xen/arch/x86/hvm/vmx/vvmx.c:1845`): `nvmx_handle_vmptrst` and `nvmx_handle_vmread` use address-size-derived `decode.len` (2/4/8) instead of architectural operand size, truncating memory writes under `0x67` or 32-bit mode (and `VMPTRST` unnecessarily reads its destination operand).

### Defect: Low (5 leads — all `trigger under Qubes defaults: low`)
- **X44-0063-07** (`xen/arch/x86/hvm/vmx/vvmx.c:1751`): `nvmx_handle_vmlaunch` leaves `nvcpu->nv_vmentry_pending = 1` when `set_vvmcs_launched` returns `-ENOMEM`, entering L2 without advancing L1 RIP or recording launch state.
- **X44-0063-10** (`xen/arch/x86/hvm/vmx/vvmx.c:2030`): `nvmx_handle_invept` runs host-wide `__invept(INVEPT_ALL_CONTEXT, 0)` (cross-domain TLB flush), leaves `eptp` uninitialized on short `addr_size`, and fails to read the 16-byte descriptor.
- **X44-0063-11** (`xen/arch/x86/hvm/vmx/vvmx.c:2738`): `nvmx_n2_vmexit_handler` clears bits `63:4` of `GUEST_CR0` on L2 `LMSW` when unmasked in `CR0_GUEST_HOST_MASK`, and unconditionally adds `TSC_OFFSET` on `RDTSC`/`RDTSCP` (`vvmx.c:2589`).
- **X44-0063-12** (`xen/arch/x86/hvm/vmx/vvmx.c:2214`): `nvmx_msr_read_intercept` exposes unmasked host bits in `MSR_IA32_VMX_BASIC[63:32]` and `MSR_IA32_VMX_MISC`, and performs an unused host `rdmsrl` for `MSR_IA32_VMX_VMFUNC`.
- **X44-0063-13** (`xen/arch/x86/hvm/vmx/vvmx.c:2355`): `nvmx_hap_walk_L1_p2m` reads active VMCS `EXIT_QUALIFICATION` and clobbers `nvmx->ept.exit_reason`/`exit_qual` even when invoked via `paging_gva_to_gfn` outside an EPT violation exit.

## Model Record

- Source review, ledger generation, bug-class pass, duplicate/variant checks, and report writing (all turns in this session transcript): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; no refusal fallback triggered; no submitted code or public prose written, per Gemini-internal-only rule).
