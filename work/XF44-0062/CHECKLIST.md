# Bug-Class Checklist — X44-0062 (`xen/arch/x86/hvm/vmx/vvmx.c:1-1492`)

Reachability note check against `scope.tsv`: `scope.tsv` notes that nested virtualization is off by default. Under Qubes OS defaults (`qubes-core-admin/templates/libvirt/xen.xml` disables `vmx`/`svm`; `tools/libs/light/libxl_create.c:468` defaults `nested_hvm` to `false`; `HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `hvm.c:4166,4442`), `nestedhvm_enabled(d)` is false and cannot be enabled by guests. However, `nvmx_eptp_update` (via `entry.S:86 -> nvmx_switch_guest`), `nvmx_domain_relinquish_resources` (`-> nvmx_purge_vvmcs -> __clear_current_vvmcs`, `unmap_io_bitmap`, `unmap_msr_bitmap`, `vcpu_relinquish_resources`), and `nvmx_vcpu_destroy` still execute unconditionally on every HVM/PVH qube VM entry or teardown, where all nested pointers/addresses remain zero/`NULL`/`INVALID_PADDR`.

## a. Sizes, counts, and indices from a guest
- Checked `vvmcs_offset` (236-246): `index & 0x1f`, 2-bit `type << 5`, 2-bit `width << 7` bound `offset` to `1..511` within the 4 KB vVMCS page (`512 * 8` bytes).
- Checked `reg_read` / `reg_write` (362-373): delegate to `decode_gpr` (`x86_emulate.h:720`), which masks register index to `0..15`.
- Checked `decode_vmx_inst` (431-459): `size = 1 << (info.fields.addr_size + 1)` conflates address size (2/4/8) with operand size, leaves `offset` untruncated for 16/32-bit address sizes, and copies only `size` bytes into `*poperandS` without zeroing upper bytes.
- Checked `vvmcs_to_shadow_bulk` (992) and `shadow_to_vvmcs_bulk` (1032): `n > VMCS_BUF_SIZE` (100) guards per-CPU buffer copies; all static field arrays (`vmcs_gstate_field` 47, `vmcs_ro_field` 11, `gpdpte_fields` 4, `vmentry_fields` 3) are below 100.
- Checked `nvmx_intercepts_exception` (514-517): `vector < 32` asserted; `1 << vector` uses signed shift (`1` instead of `1U`).
- Checked `nvmx_update_apicv` (1391): `vector = intr_info & INTR_INFO_VECTOR_MASK` bounds index to `0..255`.
- Checked `_map_io_bitmap` (816-828) vs `_map_msr_bitmap` (789-803): `_map_msr_bitmap` checks `IS_ALIGNED(gpa, PAGE_SIZE)` while `_map_io_bitmap` omits alignment check.
- Leads produced: `X44-0062-02`.

## b. Guest-controlled array indices without nospec barriers
- Checked `get_vvmcs_virtual` (257) and `set_vvmcs_virtual` (311, 335): `offset` is bit-masked into `1..511` inside the guest's own 4 KB vVMCS page.
- Checked `reg_read` / `reg_write` (365, 372): `decode_gpr` masks with `ARRAY_SIZE - 1`, documented as a nospec stand-in (`x86_emulate.h:715-720`).
- Checked `_shadow_io_bitmap` (554-555), `unmap_io_bitmap` (809-812), `vvmcs_to_shadow_bulk` / `shadow_to_vvmcs_bulk` (1001-1006, 1040-1045), `load_vvmcs_host_state` (1301-1305): all array indices are compile-time constants or static table lengths.
- Leads produced: none.

## c. Guest memory double-fetch, TOCTOU, and guest copies
- Checked `decode_vmx_inst` (447-457): uses `hvm_copy_from_guest_linear` with canonical/limit check; partial-size copy leaves upper bytes of caller's `*poperandS` uninitialized.
- Checked non-shadowing `get_vvmcs` paths reading live guest RAM (`nvcpu->nv_vvmcx`): `nvmx_vmresume` (1658-1671) maps `iobitmap`/`msrbitmap` based on an initial read of `CPU_BASED_VM_EXEC_CONTROL`, while `nvmx_update_exec_control` (599, 629, 635) re-reads `CPU_BASED_VM_EXEC_CONTROL` later; a concurrent vCPU write to `nv_vvmcx` reaches `_shadow_io_bitmap` with `nvmx->iobitmap[0] == NULL` or bypasses `update_msrbitmap` x2APIC trapping.
- Checked `nvmx_set_vmcs_pointer` (1166-1179): exposes guest-writable RAM directly as hardware shadow VMCS (`vmcs_shadow_maddr`), so guest modification of `revision_id` triggers `__vmptrld` failure (`BUG()`) in `virtual_vmcs_enter`.
- Checked `nvmx_update_apicv` (1379-1380): re-reads `VM_EXIT_REASON` and `VM_EXIT_INTR_INFO` from `vvmcs` (guest RAM in non-shadowing mode); concurrent modification only reaches `WARN_ON` (1401) since `vector` is masked to `0..255`.
- Leads produced: `X44-0062-02`, `X44-0062-06`, `X44-0062-07`.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `nvmx_vcpu_destroy` (156-164) and `__clear_current_vvmcs` (765-771): execute `__vmpclear(nv_n2vmcx_pa)` on the destroying/relinquishing pCPU without IPI to `v->arch.hvm.vmx.active_cpu` and without clearing `this_cpu(current_vmcs)`, and `nvmx_vcpu_destroy` overwrites `vmx.vmcs_pa` and frees `nv_n2vmcx_pa` before `vmx_destroy_vmcs` -> `vmx_clear_vmcs` runs.
- Checked `nvmx_purge_vvmcs` (836-852): unmaps `nv_vvmcx` and clears `vmcs_shadow_maddr = 0` without calling `nvmx_clear_vmcs_pointer` on `VMXOFF`, failed `VMPTRLD`, and domain teardown, leaving L1's VMCS with active shadowing and stale `VMCS_LINK_POINTER` pointing at an unreferenced/un-VMCLEARed physical page.
- Checked `nvmx_set_vmcs_pointer` (1166-1179): allows two vCPUs to bind the same guest page as `vmcs_shadow_maddr` simultaneously without exclusion.
- Checked `nvmx_update_apic_access_address` (717-720) and `nvmx_update_virtual_apic_address` (738-741): drop page references immediately while leaving MFNs programmed into active hardware VMCS fields.
- Checked `nvmx_eptp_update` (1474-1492): clears `stale_np2m` before writing `EPT_POINTER` as documented.
- Leads produced: `X44-0062-01`, `X44-0062-03`, `X44-0062-05`, `X44-0062-06`.

## e. Reference counts
- Checked `nvmx_update_apic_access_address` (717-720) and `nvmx_update_virtual_apic_address` (738-741): `get_page_from_gfn` refcount is dropped immediately via `put_page` before L2 runs (UAF), and `put_page(NULL)` is called if `get_page_from_gfn` fails.
- Checked `_map_msr_bitmap` / `unmap_msr_bitmap` (773-803) and `_map_io_bitmap` / `unmap_io_bitmap` (805-828): permanent `hvm_map_guest_frame_ro` refs are released before remap and during `nvmx_purge_vvmcs` on domain teardown.
- Checked `nvmx_purge_vvmcs` (842-845): releases `nv_vvmcx` mapping via `hvm_unmap_guest_frame` before domain destroy, though before clearing hardware shadow-VMCS pointers.
- Leads produced: `X44-0062-03`, `X44-0062-05`.

## f. Error paths leaving state half-updated
- Checked `nvmx_vcpu_initialise` (75-128): OOM at lines 92, 102, or 127 returns `-ENOMEM` without freeing earlier `nv_n2vmcx_pa` / `vmread_bitmap` / `vmwrite_bitmap` allocations (dom0-only domain creation under `nestedhvm_enabled(d)`; `hvm_vcpu_initialise` jumps to `fail5:` skipping `nestedhvm_vcpu_destroy`).
- Checked `vvmcs_to_shadow_bulk` (986-1006) and `shadow_to_vvmcs_bulk` (1026-1046): do not check `this_cpu(vvmcs_buf) == NULL` despite `vmcs.c:692` allowing CPU bringup to continue if `nvmx_cpu_up_prepare` failed on OOM.
- Checked `nvmx_update_exec_control` (610-638) + `update_msrbitmap` (565-590): early return on `!nvmx->msrbitmap` leaves `CPU_BASED_ACTIVATE_MSR_BITMAP` set with L1's `MSR_BITMAP`.
- Leads produced: `X44-0062-06`, `X44-0062-07`.

## g. Hypercall continuations and preemption
- Checked all loops in chunk: `nvmx_domain_relinquish_resources` (`for_each_vcpu`, 197), `nvmx_vcpu_destroy` (`launched_list` walk, 168), `nvmx_purge_vvmcs` (`i < 2`, 848), `vvmcs_to_shadow_bulk` / `shadow_to_vvmcs_bulk` (`n <= 47`), `load_vvmcs_host_state` (`ARRAY_SIZE(vmcs_h2g_field) == 15`). None are hypercall continuations; note `launched_list` length is bounded only by guest `VMLAUNCH` count on distinct GFNs (checked in chunk 2 `set_vvmcs_launched`, outside this range).
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `nvmx_update_secondary_exec_control` (655): `ASSERT(!(shadow_cntrl & apicv_bit))` on unvalidated guest `SECONDARY_VM_EXEC_CONTROL` (debug host crash; release builds load unmasked guest controls into hardware VMCS).
- Checked `nvmx_update_pin_control` (670): `ASSERT(!(shadow_cntrl & PIN_BASED_POSTED_INTERRUPT))` on unvalidated guest `PIN_BASED_VM_EXEC_CONTROL`.
- Checked `nvmx_update_apic_access_address` (718) and `nvmx_update_virtual_apic_address` (739): `ASSERT(apic_pg && !p2m_is_paging(p2mt))` / `ASSERT(vapic_pg && !p2m_is_paging(p2mt))` on guest-controlled GFN lookup (debug `ASSERT` crash; release `put_page(NULL)` panic).
- Checked `vmfail_valid` (481) and `vmfail_invalid` (492): `ASSERT(vvmcx_valid(v))` / `ASSERT(!vvmcx_valid(v))`; `vmfail` (502) routes `VMX_INSN_FAIL_INVALID` with valid `vvmcx` to `vmfail_invalid`.
- Checked `virtual_vmcs_enter` called from `get_vvmcs_real*`, `set_vvmcs_real*`, `vvmcs_to_shadow_bulk` (1000), `shadow_to_vvmcs_bulk` (1043): invokes `__vmptrld` (`vmx.h:306` `BUG()`) on guest-writable shadow VMCS page.
- Leads produced: `X44-0062-03`, `X44-0062-04`, `X44-0062-06`.

## i. Uninitialized data copied to a guest
- Checked `decode_vmx_inst` (435, 450) called by `nvmx_handle_vmwrite` (1971): copies `size` (2 or 4 bytes) into uninitialized 8-byte `unsigned long operand`, which `set_vvmcs_safe` writes into the guest-readable vVMCS page, disclosing 4-6 bytes of Xen stack memory.
- Checked `get_vvmcs_virtual` / `shadow_to_vvmcs*` / `sync_vvmcs_*`: copy defined register/VMCS values with no uninitialized struct padding written to guest memory.
- Leads produced: `X44-0062-02`.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `decode_vmx_inst` (416-459): handles 64-bit vs non-64-bit mode (`mode_64bit`), where 32-bit mode or `0x67` address-size override triggers `size == 4` or `size == 2` partial writes into `*poperandS` and omits address wrap truncation.
- Checked PV vs HVM/PVH: `vvmx.c` is VMX-only (HVM/PVH); PV stub domains never enter `vvmx.c`.
- Checked cross-vCPU effects: sibling L1 vCPU modifying shared `nv_vvmcx` RAM (LEAD `X44-0062-07`), sibling vCPU binding the same shadow VMCS page (LEAD `X44-0062-06`), and teardown on a different pCPU than `active_cpu` (LEAD `X44-0062-01`).
- Leads produced: `X44-0062-01`, `X44-0062-02`, `X44-0062-06`, `X44-0062-07`.

## k. XSM checks
- Checked all entry points into `vvmx.c:1-1492`: none are hypercall handlers; all guest-facing entries are VMX instruction/MSR exits or VM-entry/teardown hooks gated by `XEN_DOMCTL_CDF_nested_virt` (set only at dom0 domain creation). No missing XSM check for stub or driver domains.
- Leads produced: none.

## l. Chunk XSA history (`XSA-75`, `XSA-156`, `XSA-173`, `XSA-278`, `XSA-304`)
- `XSA-75` (`4e87bc5b03e0`): VMLAUNCH/VMRESUME permission check before using uninitialized nested state; checks remain intact at `nvmx_handle_vmx_insn:2071-2085`.
- `XSA-156` (`573279cde1c4`): Notify VM Exit handling (`EXIT_REASON_NOTIFY` routed to L0 in chunk 2); no regression in lines 1-1492.
- `XSA-173` (`5dbd60e16a1f`): `gfn_valid()` maxphysaddr enforcement; note `nvmx_update_apic_access_address` (716-718) and `nvmx_update_virtual_apic_address` (737-739) still pass unchecked guest GFNs directly to `get_page_from_gfn()` without handling `NULL`.
- `XSA-278` (`35cd5ba36751`): disallow VT-x instructions when `!nestedhvm_enabled(d)` in `nvmx_handle_vmx_insn:2072`; fix holds (non-nested domains cannot enter VMX emulation, though teardown/vmentry hooks `nvmx_vcpu_destroy`, `nvmx_domain_relinquish_resources`, and `nvmx_eptp_update` still run as no-ops).
- `XSA-304` (`183f354e1430`): `nvmx_vcpu_initialise` (69-73) disables NX EPT superpage mitigation (`d->arch.hvm.vmx.exec_sp = true`) when nested HVM is enabled, as documented.
- Leads produced: `X44-0062-03` (related to missing guest GFN validation).
