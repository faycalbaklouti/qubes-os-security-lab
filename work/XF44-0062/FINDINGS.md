# Findings — X44-0062 (`xen/arch/x86/hvm/vmx/vvmx.c:1-1492`)

All seven defects below are genuine hypervisor bugs in nested VMX (`vvmx.c:1-1492`). Under Qubes OS defaults, nested virtualization is disabled (`qubes-core-admin/templates/libvirt/xen.xml:25-27` disables `vmx`/`svm`, `tools/libs/light/libxl_create.c:468` sets `nested_hvm` default `false`, and `HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `xen/arch/x86/hvm/hvm.c:4166,4442`), so guests cannot enable `XEN_DOMCTL_CDF_nested_virt`; all seven leads therefore carry `trigger under Qubes defaults: low`.

---

## LEAD X44-0062-01 | xen/arch/x86/hvm/vmx/vvmx.c:159 | Cross-pCPU `__vmpclear(nv_n2vmcx_pa)` and stale `current_vmcs` before freeing L2 VMCS page

- **Call chain:** L1 enters L2 via `nvmx_handle_vmx_insn` (`vvmx.c:2126/2130`) -> `nvmx_vmresume` (`vvmx.c:1673`) -> `entry.S:86` -> `nvmx_switch_guest` (`vvmx.c:1524`) -> `virtual_vmentry` (`vvmx.c:1202`) -> `vmx_vmcs_switch` (`vmcs.c:1011`). Domain teardown on another pCPU runs `arch_vcpu_destroy` (`domain.c:586`) -> `hvm_vcpu_destroy` (`hvm.c:1698`) -> `nestedhvm_vcpu_destroy` (`nestedhvm.c:71`) -> `nvmx_vcpu_destroy` (`vvmx.c:144-164`), BEFORE `vmx_vcpu_destroy` (`hvm.c:1703`) -> `vmx_destroy_vmcs` (`vmcs.c:1827`) -> `vmx_clear_vmcs` (`vmcs.c:647`). Same cross-pCPU `__vmpclear(nv_n2vmcx_pa)` occurs in `hvm_domain_relinquish_resources` (`hvm.c:750`) -> `nvmx_domain_relinquish_resources` (`vvmx.c:199`) -> `nvmx_purge_vvmcs` (`vvmx.c:841`) -> `__clear_current_vvmcs` (`vvmx.c:769-770`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:156-164
  if ( nvcpu->nv_n1vmcx_pa )
      v->arch.hvm.vmx.vmcs_pa = nvcpu->nv_n1vmcx_pa;

  if ( nvcpu->nv_n2vmcx_pa )
  {
      __vmpclear(nvcpu->nv_n2vmcx_pa);
      free_domheap_page(maddr_to_page(nvcpu->nv_n2vmcx_pa));
      nvcpu->nv_n2vmcx_pa = 0;
  }
  ```
  The guest controls whether a vCPU stops/crashes while in L2 mode (`vmx.vmcs_pa == nv_n2vmcx_pa`, `active_cpu == A`, `per_cpu(current_vmcs, A) == nv_n2vmcx_pa`).
  - `shown`: `nvmx_vcpu_destroy` overwrites `vmx.vmcs_pa` with `nv_n1vmcx_pa` before `vmx_clear_vmcs` runs, executes `__vmpclear(nv_n2vmcx_pa)` on the destroying pCPU instead of IPIing `active_cpu`, and frees `nv_n2vmcx_pa` back to domheap.
  - `shown`: Subsequent `__vmx_clear_vmcs` (`vmcs.c:633,642`) clears `nv_n1vmcx_pa` instead of `nv_n2vmcx_pa` and fails `vmx->vmcs_pa == this_cpu(current_vmcs)`, leaving `per_cpu(current_vmcs, A)` pointing to the freed `nv_n2vmcx_pa` physical address.
  - `inferred`: Hardware on pCPU A retains an un-VMCLEARed active VMCS cache entry for the freed page (risking asynchronous write-back into reallocated memory), and reusing that physical page as a VMCS on pCPU A causes `vmx_vmcs_reload` (`vmcs.c:683`) to skip `vmx_load_vmcs`, leaving `active_cpu == -1`.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled(d)`), Intel VMX, and an HVM/PVH domain destroyed while a vCPU is in L2 mode. Without `nestedhvm_enabled(d)`, `nv_n1vmcx_pa` and `nv_n2vmcx_pa` are 0 (safe no-op).
- **Decisive lab observation:** In a nested-VMX HVM domain, destroy/crash a vCPU while running in L2 on pCPU A from teardown on pCPU B; observe `per_cpu(current_vmcs, A)` still matching the freed `nv_n2vmcx_pa` after `hvm_vcpu_destroy`, or `ASSERT(active_cpu == smp_processor_id())` / VMCS fault when that page is reused on pCPU A.
- **Duplicate search:** `git log -L 144,184:xen/arch/x86/hvm/vmx/vvmx.c` in newest upstream (`dev-qubes` / 4.23-unstable) shows only `b158e72abe` and `342dcb6430`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical code in `r43`.
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_vcpu_destroy` hit `nsvm_vcpu_destroy` (`nestedsvm.c:85-123`, clean: SVM VMCBs have no per-pCPU hardware `VMCLEAR`/`current_vmcs` cache) and `vmx_destroy_vmcs` (`vmcs.c:1823`, clean: calls `vmx_clear_vmcs` first). `xenidx.py query` ("vmpclear or free VMCS page without clearing active_cpu or current_vmcs") hit `__clear_current_vvmcs` (`vvmx.c:765`, same defect class, covered here).
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` — Qubes default: off (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `tools/libs/light/libxl_create.c:468`), not guest-changeable (`hvm.c:4166,4442`).
- **Ratings:** `defect: high` (un-VMCLEARed active VMCS page freed and stale per-CPU `current_vmcs`); `trigger under Qubes defaults: low` (requires `nestedhvm_enabled(d)`, disabled by default and non-guest-settable).

---

## LEAD X44-0062-02 | xen/arch/x86/hvm/vmx/vvmx.c:435 | `decode_vmx_inst` uses `addr_size` as operand length and leaks uninitialized stack bytes via `*poperandS`

- **Call chain:** L1 executes `VMWRITE` with a memory operand -> `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2122`) -> `nvmx_handle_vmwrite` (`vvmx.c:1971,1976,1987`) -> `decode_vmx_inst` (`vvmx.c:395-469`). Also called with uninitialized stack variables by `nvmx_handle_invept` (`vvmx.c:2015,2018`) and `nvmx_handle_invvpid` (`vvmx.c:2043,2046`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:435,447-457
  size = 1 << (info.fields.addr_size + 1);
  ...
  if ( poperandS != NULL )
  {
      pagefault_info_t pfinfo;
      int rc = hvm_copy_from_guest_linear(poperandS, base, size,
                                          0, &pfinfo);
  ```
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:1971,1976,1987 (caller)
  unsigned long operand;
  rc = decode_vmx_inst(regs, &decode, &operand);
  ...
  err = set_vvmcs_safe(v, vmcs_encoding, operand);
  ```
  The L1 guest controls execution mode and the `0x67` address-size override prefix (setting `info.fields.addr_size` to `0` for 16-bit -> `size = 2`, or `1` for 32-bit -> `size = 4`).
  - `shown`: `decode_vmx_inst` derives `size` from `addr_size` instead of the VMX instruction's architectural operand size and writes only `size` (2 or 4) bytes into `*poperandS` without zero-initializing the 8-byte `unsigned long`.
  - `shown`: `nvmx_handle_vmwrite` passes uninitialized `operand` to `decode_vmx_inst` and writes the full 64-bit `operand` into the guest-readable vVMCS via `set_vvmcs_safe`, disclosing 4 or 6 bytes of uninitialized Xen hypervisor stack memory to the L1 guest.
  - `shown`: `nvmx_handle_invept` (`vvmx.c:2015`) similarly passes uninitialized `unsigned long eptp` into `np2m_flush_base(current, eptp)` with uninitialized upper bytes.
- **Preconditions under Qubes defaults:** Requires `nestedhvm_enabled(d)` and Intel VMX (`nvmx_handle_vmx_insn:2072`).
- **Decisive lab observation:** In a nested-VMX L1 guest, issue `VMWRITE` targeting a 64-bit/natural vVMCS field with a memory source operand and 32-bit address-size override (`0x67` in 64-bit mode, or 32-bit protected mode), then read back the full 64-bit vVMCS field; observe non-zero Xen stack bytes in bits 63:32 (or 63:16 with 16-bit address size).
- **Duplicate search:** `git log -L 395,469:xen/arch/x86/hvm/vmx/vvmx.c` in upstream `dev-qubes` shows only `dd05f7c8dd` and `881ba20eb0`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical logic in `r43` (only `X86_MODE_64BIT` constant rename differs).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:decode_vmx_inst` hit `nvmx_handle_vmwrite` (affected, uninitialized `operand`), `nvmx_handle_vmread` (initializes `u64 value = 0`, safe from leak but copies wrong byte count `decode.len`), `nvmx_handle_vmxon`/`vmptrld`/`vmptrst`/`vmclear` (initialize `gpa = 0`, wrong byte count `size`). `xenidx.py query` ("copy_from_guest_linear partial size into uninitialized stack variable") returned generic copy helpers only.
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` — Qubes default: off (`xen.xml:25-27`, `libxl_create.c:468`), not guest-changeable (`hvm.c:4166,4442`).
- **Ratings:** `defect: high` (direct hypervisor stack information leak to L1 guest); `trigger under Qubes defaults: low` (gated by `nestedhvm_enabled(d)`).

---

## LEAD X44-0062-03 | xen/arch/x86/hvm/vmx/vvmx.c:717 | Missing NULL/writability checks and premature `put_page()` for `APIC_ACCESS_ADDR` and `VIRTUAL_APIC_PAGE_ADDR`

- **Call chain:** L1 configures `vmcs12` and executes `VMLAUNCH`/`VMRESUME` -> `nvmx_handle_vmx_insn` (`vvmx.c:2126/2130`) -> `nvmx_vmresume` (`vvmx.c:1673`) -> `nvmx_switch_guest` (`vvmx.c:1524`) -> `virtual_vmentry` (`vvmx.c:1227`) -> `load_shadow_control` (`vvmx.c:1068-1069`) -> `nvmx_update_apic_access_address` (`vvmx.c:705-724`) and `nvmx_update_virtual_apic_address` (`vvmx.c:726-745`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:716-720 (identical pattern at 737-741)
  apic_gpfn = get_vvmcs(v, APIC_ACCESS_ADDR) >> PAGE_SHIFT;
  apic_pg = get_page_from_gfn(v->domain, apic_gpfn, &p2mt, P2M_ALLOC);
  ASSERT(apic_pg && !p2m_is_paging(p2mt));
  __vmwrite(APIC_ACCESS_ADDR, page_to_maddr(apic_pg));
  put_page(apic_pg);
  ```
  The L1 guest controls `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES`, `APIC_ACCESS_ADDR`, `CPU_BASED_TPR_SHADOW`, and `VIRTUAL_APIC_PAGE_ADDR` in `vmcs12`; `nvmx_vmresume` performs no validation on any of them.
  - `shown`: Passing an unmapped/invalid GFN makes `get_page_from_gfn()` return `NULL`. Only `ASSERT(apic_pg && ...)` / `ASSERT(vapic_pg && ...)` checks it; in debug builds Xen crashes on `ASSERT()`, and in release builds `page_to_maddr(NULL)` and `put_page(NULL)` cause an immediate hypervisor NULL pointer dereference (host panic).
  - `shown`: For a valid GFN, `put_page()` drops the page reference immediately while `APIC_ACCESS_ADDR` / `VIRTUAL_APIC_PAGE_ADDR` retains the raw MFN for L2 execution, and `p2mt` is never checked for `p2m_ram_rw`.
  - `inferred`: Releasing/ballooning that GFN from another vCPU while L2 runs leaves hardware VMX reading/writing (via TPR shadow) a freed/reallocated or read-only physical page (physical page UAF / RO-page overwrite).
- **Preconditions under Qubes defaults:** Requires `nestedhvm_enabled(d)` and Intel VMX.
- **Decisive lab observation:** In a nested-VMX L1 guest, set `CPU_BASED_TPR_SHADOW` (or `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES`) with an unmapped `VIRTUAL_APIC_PAGE_ADDR` (or `APIC_ACCESS_ADDR`) and invoke `VMLAUNCH`; observe Xen hypervisor crash in `put_page` (release) or `ASSERT` failure (debug).
- **Duplicate search:** `git log -L 705,745:xen/arch/x86/hvm/vmx/vvmx.c` in upstream `dev-qubes` shows only `825c6dddf5` / `234524a095`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical code in `r43`.
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_update_apic_access_address` hit `nvmx_update_virtual_apic_address` (same bug, covered here) and `vmx_install_vlapic_mapping` (`vmx.c:3589`, clean: uses Xen-owned `regs_page` and `apic_access_mfn`). `xenidx.py query` ("get_page_from_gfn checked only with ASSERT followed by put_page") returned core p2m helpers only.
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` — Qubes default: off (`xen.xml:25-27`, `libxl_create.c:468`), not guest-changeable (`hvm.c:4166,4442`).
- **Ratings:** `defect: high` (trivial host crash on invalid GFN plus physical page UAF/missing RO check); `trigger under Qubes defaults: low` (gated by `nestedhvm_enabled(d)`).

---

## LEAD X44-0062-04 | xen/arch/x86/hvm/vmx/vvmx.c:652 | Unsanitized guest VMCS control bits (APICv, posted interrupts, VMCS shadowing) and raw `VMCS_LINK_POINTER` loaded into N2 VMCS

- **Call chain:** L1 writes `vmcs12` controls and `VMCS_LINK_POINTER`, then executes `VMLAUNCH`/`VMRESUME` -> `nvmx_switch_guest` (`vvmx.c:1524`) -> `virtual_vmentry` (`vvmx.c:1227-1228`) -> `load_shadow_control` (`vvmx.c:1062-1066`) -> `nvmx_update_pin_control` (`vvmx.c:662-674`), `nvmx_update_exec_control` (`vvmx.c:592-639`), `nvmx_update_secondary_exec_control` (`vvmx.c:641-660`), `nvmx_update_exit_control` (`vvmx.c:676-687`), `nvmx_update_entry_control` (`vvmx.c:689-698`), and `load_shadow_guest_state` (`vvmx.c:1088-1089`, using `vmcs_gstate_field[]` at `vvmx.c:879`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:650-659
  host_cntrl &= ~apicv_bit;
  host_cntrl &= ~SECONDARY_EXEC_ENABLE_VMCS_SHADOWING;
  shadow_cntrl = get_vvmcs(v, SECONDARY_VM_EXEC_CONTROL);

  /* No vAPIC-v support, so it shouldn't be set in vmcs12. */
  ASSERT(!(shadow_cntrl & apicv_bit));

  nvmx->ept.enabled = !!(shadow_cntrl & SECONDARY_EXEC_ENABLE_EPT);
  shadow_cntrl |= host_cntrl;
  __vmwrite(SECONDARY_VM_EXEC_CONTROL, shadow_cntrl);
  ```
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:666-673
  host_cntrl &= ~PIN_BASED_POSTED_INTERRUPT;
  shadow_cntrl = get_vvmcs(v, PIN_BASED_VM_EXEC_CONTROL);
  ASSERT(!(shadow_cntrl & PIN_BASED_POSTED_INTERRUPT));
  shadow_cntrl |= host_cntrl;
  __vmwrite(PIN_BASED_VM_EXEC_CONTROL, shadow_cntrl);
  ```
  `nvmx_vmresume` performs no validation on `PIN_BASED`, `SECONDARY`, `VM_EXIT`, or `VM_ENTRY` controls or `VMCS_LINK_POINTER`.
  - `shown`: Setting `apicv_bit` in `vmcs12` `SECONDARY_VM_EXEC_CONTROL` or `PIN_BASED_POSTED_INTERRUPT` in `PIN_BASED_VM_EXEC_CONTROL` triggers debug `ASSERT()` host crashes at lines 655 and 670.
  - `shown`: In release builds, `nvmx_update_secondary_exec_control` strips `apicv_bit` and `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` only from `host_cntrl`, then ORs unmasked guest `shadow_cntrl` directly into hardware `SECONDARY_VM_EXEC_CONTROL` (same missing allow-list in `nvmx_update_pin_control`, `nvmx_update_exit_control`, `nvmx_update_entry_control`, and `nvmx_update_exec_control`).
  - `shown`: `load_shadow_guest_state` copies raw guest-controlled `VMCS_LINK_POINTER` (`vmcs_gstate_field[]` line 879) straight into hardware N2 VMCS without forcing `~0ULL` or translating GPA to HPA.
  - `inferred`: On hardware supporting VMCS shadowing, L1 can set `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` and an arbitrary host physical address in `VMCS_LINK_POINTER` (while `nv_n2vmcx_pa` inherits L1's cloned zeroed `VMREAD_BITMAP`/`VMWRITE_BITMAP` from `vvmx.c:1574`), allowing L2 hardware `VMREAD`/`VMWRITE` access to an arbitrary host physical address (or enabling unvalidated APICv/posted-interrupt/PML/VMFUNC/exit-load controls in hardware N2 VMCS).
- **Preconditions under Qubes defaults:** Requires `nestedhvm_enabled(d)` and Intel VMX (plus `cpu_has_vmx_vmcs_shadowing` for the `VMCS_LINK_POINTER` shadowing path).
- **Decisive lab observation:** In a nested-VMX L1 guest, set `SECONDARY_EXEC_VIRTUAL_INTR_DELIVERY` or `PIN_BASED_POSTED_INTERRUPT` in `vmcs12` and run `VMLAUNCH` (debug `ASSERT` crash), or set `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` with a non-`~0ULL` `VMCS_LINK_POINTER` and inspect the resulting hardware N2 VMCS fields / L2 `VMREAD` behavior on release builds.
- **Duplicate search:** `git log -L 547,660:xen/arch/x86/hvm/vmx/vvmx.c` in upstream `dev-qubes` shows only `900cc67377` and `7b2b93d30c`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical code in `r43`.
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_update_secondary_exec_control` and `xenidx.py query` ("shadow VMCS link pointer or secondary exec control from guest without validation") highlighted `nvmx_update_exec_control` (592, also lacks allow-list for tertiary controls etc.) and `vmx_update_secondary_exec_control` (`vmx.c:773`, clean: delegates to `nvmx_update_secondary_exec_control` in guestmode).
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` — Qubes default: off (`xen.xml:25-27`, `libxl_create.c:468`), not guest-changeable (`hvm.c:4166,4442`).
- **Ratings:** `defect: high` (debug host crash and release arbitrary host-physical-address `VMCS_LINK_POINTER` / privileged hardware VMCS control injection); `trigger under Qubes defaults: low` (gated by `nestedhvm_enabled(d)`).

---

## LEAD X44-0062-05 | xen/arch/x86/hvm/vmx/vvmx.c:842 | `nvmx_purge_vvmcs` unmaps `nv_vvmcx` and clears `vmcs_shadow_maddr` without clearing hardware VMCS shadowing state

- **Call chain:** L1 loads a vVMCS via `nvmx_handle_vmptrld` (`vvmx.c:1828` -> `nvmx_set_vmcs_pointer`), then invokes `VMXOFF` (`vvmx.c:1588`), `VMPTRLD` of another/failing GPA (`vvmx.c:1785`), or triggers domain teardown (`hvm.c:750` -> `nvmx_domain_relinquish_resources` `vvmx.c:199`) -> `nvmx_purge_vvmcs` (`vvmx.c:836-852`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:841-846
  __clear_current_vvmcs(v);
  if ( vvmcx_valid(v) )
      hvm_unmap_guest_frame(nvcpu->nv_vvmcx, 1);
  nvcpu->nv_vvmcx = NULL;
  nvcpu->nv_vvmcxaddr = INVALID_PADDR;
  v->arch.hvm.vmx.vmcs_shadow_maddr = 0;
  ```
  Of the four callers of `nvmx_purge_vvmcs`, only `nvmx_handle_vmclear` (`vvmx.c:1890`) calls `nvmx_clear_vmcs_pointer(v, nvcpu->nv_vvmcx)` beforehand.
  - `shown`: On `VMXOFF`, failed `VMPTRLD` switch, or domain teardown with `cpu_has_vmx_vmcs_shadowing`, `nvmx_purge_vvmcs` drops the guest page reference (`hvm_unmap_guest_frame`) and zeroes `vmcs_shadow_maddr` without executing `__vmpclear(vmcs_shadow_maddr)`, without clearing `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING`, and without resetting `VMCS_LINK_POINTER` to `~0ul` in L1's hardware VMCS.
  - `shown`: Zeroing `vmcs_shadow_maddr = 0` also prevents `__vmx_clear_vmcs` (`vmcs.c:634`: `if ( vmx->vmcs_shadow_maddr )`) from ever `VMCLEAR`ing that shadow VMCS page later.
  - `inferred`: After a failed second `VMPTRLD` (or `VMXOFF`), L1 can free/balloon the original vVMCS page (returning it to Xen or another domain) while hardware VMCS shadowing stays active with `VMCS_LINK_POINTER` still pointing to that freed physical page (allowing direct non-exiting hardware `VMREAD`/`VMWRITE` or un-VMCLEARed cache write-back to a freed page).
- **Preconditions under Qubes defaults:** Requires `nestedhvm_enabled(d)` and Intel VMX with `cpu_has_vmx_vmcs_shadowing`. Without `nestedhvm_enabled(d)`, `nvmx_purge_vvmcs` runs during domain teardown as a safe no-op (`vvmcx_valid` is false).
- **Decisive lab observation:** On a host with VMCS shadowing and a nested-VMX guest, issue `VMPTRLD(A)` followed by `VMPTRLD(bad_B)` or `VMXOFF`; inspect L1's hardware `SECONDARY_VM_EXEC_CONTROL` and `VMCS_LINK_POINTER` and observe `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` still set and `VMCS_LINK_POINTER == maddr(A)` after `A` is unmapped.
- **Duplicate search:** `git log -L 836,852:xen/arch/x86/hvm/vmx/vvmx.c` in upstream `dev-qubes` shows only `5dbbaa0fe1` and `006cf1093d`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical code in `r43`.
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_purge_vvmcs` hit `nvmx_handle_vmclear` (clean: calls `nvmx_clear_vmcs_pointer` at 1890) and `__clear_current_vvmcs` (covered in LEAD-01).
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` (Qubes default: off, `xen.xml:25-27`, `libxl_create.c:468`, not guest-changeable) and Intel VMCS shadowing (`cpu_has_vmx_vmcs_shadowing`, hardware feature enabled by default on Haswell+ CPUs).
- **Ratings:** `defect: high` (physical page UAF via live `VMCS_LINK_POINTER` and un-VMCLEARed shadow VMCS); `trigger under Qubes defaults: low` (gated by `nestedhvm_enabled(d)`).

---

## LEAD X44-0062-06 | xen/arch/x86/hvm/vmx/vvmx.c:1166 | Shadow VMCS bound directly to guest-writable RAM page enables `__vmptrld` `BUG()` host panic

- **Call chain:** L1 invokes `VMPTRLD(gpa)` -> `nvmx_handle_vmptrld` (`vvmx.c:1790,1828`) -> `nvmx_set_vmcs_pointer` (`vvmx.c:1166-1179`). L1 later overwrites `vvmcs->revision_id` in RAM and triggers any `get_vvmcs_real*`/`set_vvmcs_real*`/`vvmcs_to_shadow_bulk` (`vvmx.c:1000`)/`shadow_to_vvmcs_bulk` (`vvmx.c:1043`) -> `virtual_vmcs_enter` (`vmcs.c:1036`) -> `__vmptrld` (`vmx.h:295-307`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:1166-1179
  static void nvmx_set_vmcs_pointer(struct vcpu *v, struct vmcs_struct *vvmcs)
  {
      paddr_t vvmcs_maddr = v->arch.hvm.vmx.vmcs_shadow_maddr;
      __vmpclear(vvmcs_maddr);
      vvmcs->revision_id |= VMCS_RID_TYPE_MASK;
      ...
      __vmwrite(VMCS_LINK_POINTER, vvmcs_maddr);
  }
  ```
  ```c
  // xen/arch/x86/include/asm/hvm/vmx/vmx.h:295-307
  static always_inline void __vmptrld(u64 addr) {
      asm goto ( "vmptrld %[addr]\n\t" "jbe %l[vmfail]" ... : vmfail );
      return;
   vmfail:
      BUG();
  }
  ```
  - `shown`: `nvmx_handle_vmptrld` maps L1's guest RAM page (`hvm_map_guest_frame_rw`) and `nvmx_set_vmcs_pointer` passes its physical address directly to hardware `vmcs_shadow_maddr` / `VMCS_LINK_POINTER` without removing guest write permissions or preventing two vCPUs from binding the same page simultaneously.
  - `shown`: After `VMPTRLD`, the L1 guest can write an arbitrary 31-bit value into `vvmcs->revision_id` in RAM; the next `virtual_vmcs_enter` executes `__vmptrld(vmcs_shadow_maddr)`, which fails hardware revision-ID verification (`VMfailValid`, ZF=1) and hits `BUG()` (`vmx.h:306`), crashing the host.
  - `shown`: Secondary defect in `vvmcs_to_shadow_bulk` (`vvmx.c:986-1002`) and `shadow_to_vvmcs_bulk` (`vvmx.c:1026-1041`): neither checks `if ( !value ) goto fallback;` when `this_cpu(vvmcs_buf)` is `NULL` after an OOM failure in `nvmx_cpu_up_prepare` (contradicting the fallback comment in `vmcs.c:692`).
- **Preconditions under Qubes defaults:** Requires `nestedhvm_enabled(d)` and `cpu_has_vmx_vmcs_shadowing` (for the `BUG()` path; the `vvmcs_buf == NULL` path additionally requires host CPU-bringup OOM).
- **Decisive lab observation:** In a nested-VMX L1 guest on a VMCS-shadowing host, run `VMPTRLD(gpa)`, store a mismatched 32-bit value at offset 0 of `gpa`, and execute an intercepted `VMWRITE` (e.g. `IO_BITMAP_A`) or `VMLAUNCH`; observe Xen host panic at `BUG()` in `__vmptrld` via `virtual_vmcs_enter`.
- **Duplicate search:** `git log -L 1166,1194:xen/arch/x86/hvm/vmx/vvmx.c` in upstream `dev-qubes` shows only `b13f2a901c` and `75ce36eb72`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical logic in `r43` (only `vmcs_revision_id -> revision_id` rename differs).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_set_vmcs_pointer` hit `virtual_vmcs_enter` (`vmcs.c:1034`, part of this chain) and `vvmcs_to_shadow_bulk` / `shadow_to_vvmcs_bulk` (covered here).
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` (Qubes default: off, `xen.xml:25-27`, `libxl_create.c:468`, not guest-changeable) and `cpu_has_vmx_vmcs_shadowing` (hardware feature on Haswell+).
- **Ratings:** `defect: high` (trivial guest-triggered hypervisor `BUG()` host crash plus cross-vCPU shadow VMCS aliasing); `trigger under Qubes defaults: low` (gated by `nestedhvm_enabled(d)`).

---

## LEAD X44-0062-07 | xen/arch/x86/hvm/vmx/vvmx.c:553 | TOCTOU double-fetch of vVMCS `CPU_BASED_VM_EXEC_CONTROL` causes NULL dereference in `_shadow_io_bitmap` and x2APIC MSR-bitmap bypass

- **Call chain:** L1 enters L2 with `CPU_BASED_ACTIVATE_IO_BITMAP == 0` (so `nvmx_vmresume` at `vvmx.c:1660` skips `map_io_bitmap_all`, leaving `nvmx->iobitmap[0] == NULL`); while vCPU 0 is in L2 (or before `virtual_vmentry`), a sibling L1 vCPU sets `CPU_BASED_ACTIVATE_IO_BITMAP` (or `CPU_BASED_ACTIVATE_MSR_BITMAP`) in `nv_vvmcx` guest RAM (non-VMCS-shadowing mode). Next `load_shadow_control` (`vvmx.c:1063`) or `vmx_update_cpu_exec_control` (`vmx.c:768`) calls `nvmx_update_exec_control` (`vvmx.c:592-639`) -> `_shadow_io_bitmap` (`vvmx.c:547-558`) and `update_msrbitmap` (`vvmx.c:560-590`).
- **Defect and consequences:**
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:547-558
  unsigned long *_shadow_io_bitmap(struct vcpu *v)
  {
      struct nestedvmx *nvmx = &vcpu_2_nvmx(v);
      int port80, portED;
      u8 *bitmap;

      bitmap = nvmx->iobitmap[0];
      port80 = bitmap[0x80 >> 3] & (1 << (0x80 & 0x7)) ? 1 : 0;
      portED = bitmap[0xed >> 3] & (1 << (0xed & 0x7)) ? 1 : 0;

      return nestedhvm_vcpu_iomap_get(port80, portED);
  }
  ```
  ```c
  // xen/arch/x86/hvm/vmx/vvmx.c:565-567,635-638
  if ( !(shadow_ctrl & CPU_BASED_ACTIVATE_MSR_BITMAP) ||
       !nvmx->msrbitmap )
     return;
  ```
  - `shown`: `_shadow_io_bitmap` dereferences `nvmx->iobitmap[0]` without a `NULL` check; concurrent mutation of `CPU_BASED_VM_EXEC_CONTROL` in guest vVMCS RAM after `nvmx_vmresume` causes a hypervisor `NULL` pointer dereference (host panic).
  - `shown`: Under the same TOCTOU for `CPU_BASED_ACTIVATE_MSR_BITMAP` with `nvmx->msrbitmap == NULL`, `update_msrbitmap` returns early without changing hardware `MSR_BITMAP` while `nvmx_update_exec_control` still writes `CPU_BASED_ACTIVATE_MSR_BITMAP` into hardware `CPU_BASED_VM_EXEC_CONTROL`, leaving L1's `MSR_BITMAP` active in `nv_n2vmcx_pa` and bypassing lines 586-587's x2APIC MSR trapping.
- **Preconditions under Qubes defaults:** Requires `nestedhvm_enabled(d)`, >=2 vCPUs, and non-VMCS-shadowing mode (`!cpu_has_vmx_vmcs_shadowing`, e.g. older CPUs or nested hypervisor without VMCS shadowing exposed).
- **Decisive lab observation:** On a nested-VMX host without VMCS shadowing and a 2-vCPU L1 guest, launch L2 on vCPU 0 with `ACTIVATE_IO_BITMAP == 0`, set `CPU_BASED_ACTIVATE_IO_BITMAP` in vCPU 0's vVMCS page from vCPU 1, and trigger an interrupt/control update on vCPU 0; observe Xen NULL dereference in `_shadow_io_bitmap`.
- **Duplicate search:** `git log -L 547,660:xen/arch/x86/hvm/vmx/vvmx.c` in upstream `dev-qubes` shows only `900cc67377` and `7b2b93d30c`; unchanged vs r44. Not in `xsa-history.tsv`. Not in `/srv/qubes-lab/tracker`.
- **r43 status:** Identical code in `r43`.
- **Variants:** `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vvmx.c:_shadow_io_bitmap` hit `nestedhvm_vcpu_iomap_get` (`nestedhvm.c:168`, clean: static table lookup) and `nsvm_vmcb_guest_intercepts_ioio` (`nestedsvm.c:804`, SVM path).
- **Optional features:** `nested_hvm` / `XEN_DOMCTL_CDF_nested_virt` (Qubes default: off, `xen.xml:25-27`, `libxl_create.c:468`, not guest-changeable) and `!cpu_has_vmx_vmcs_shadowing`.
- **Ratings:** `defect: high` (host NULL dereference panic and x2APIC MSR-bitmap bypass); `trigger under Qubes defaults: low` (gated by `nestedhvm_enabled(d)`).
