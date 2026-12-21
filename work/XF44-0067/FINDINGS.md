# Findings — X44-0067

## LEAD X44-0067-01 | xen/arch/x86/include/asm/hvm/hvm.h:736 | altp2m_vcpu_emulate_ve discards bool return via alternative_vcall and unconditionally returns true

- **Path from attacker to line:**
  1. HVM guest triggers an EPT violation on a page with restricted access permissions in an altp2m view -> VM exit `EXIT_REASON_EPT_VIOLATION` in `vmx_vmexit_handler` (`xen/arch/x86/hvm/vmx/vmx.c:4769`)
  2. `ept_handle_violation` (`xen/arch/x86/hvm/vmx/vmx.c:3928`)
  3. `hvm_hap_nested_page_fault` (`xen/arch/x86/hvm/hvm.c:1966-1975`)
  4. `altp2m_vcpu_emulate_ve` (`xen/arch/x86/include/asm/hvm/hvm.h:732-740`) -> `vmx_vcpu_emulate_ve` (`xen/arch/x86/hvm/vmx/vmx.c:2529-2564`)

- **Attacker-controlled state and defect:**
  The `hvm_function_table` hook returns `bool`: `bool (*altp2m_vcpu_emulate_ve)(struct vcpu *v);` (`xen/arch/x86/include/asm/hvm/hvm.h:234`). Its sole implementation, `vmx_vcpu_emulate_ve()`, returns `false` without injecting `#VE` whenever `vcpu_altp2m(v).veinfo_pg == NULL` or the guest-writable `veinfo->semaphore != 0`:
  ```c
  /* xen/arch/x86/include/asm/hvm/hvm.h:732-740 */
  static inline bool altp2m_vcpu_emulate_ve(struct vcpu *v)
  {
      if ( hvm_funcs.altp2m_vcpu_emulate_ve )
      {
          alternative_vcall(hvm_funcs.altp2m_vcpu_emulate_ve, v);
          return true;
      }
      return false;
  }
  ```
  ```c
  /* xen/arch/x86/hvm/vmx/vmx.c:2535-2544 */
      if ( !pg )
          return rc; /* false */

      veinfo = __map_domain_page(pg);

      if ( veinfo->semaphore != 0 )
          goto out; /* returns false without injecting #VE */
  ```
  ```c
  /* xen/arch/x86/hvm/hvm.c:1966-1978 */
              if ( p2m_is_altp2m(p2m) && !cpu_has_vmx_virt_exceptions )
              {
                  bool sve;

                  p2m->get_entry(p2m, _gfn(gfn), &p2mt, &p2ma, 0, NULL, &sve);

                  if ( !sve && altp2m_vcpu_emulate_ve(curr) )
                  {
                      rc = 1;
                      goto out_put_gfn;
                  }
              }

              sync = p2m_mem_access_check(gpa, gla, npfec, &req_ptr);
  ```
  Consequences:
  - `shown`: `altp2m_vcpu_emulate_ve()` calls `alternative_vcall` (discarding the `bool` return value) and always returns `true` on VMX, so `hvm_hap_nested_page_fault()` sets `rc = 1` and jumps to `out_put_gfn`, bypassing `p2m_mem_access_check()` even when `vmx_vcpu_emulate_ve()` returned `false` and injected no `#VE`.
  - `inferred`: When a guest keeps `veinfo->semaphore != 0` in guest RAM (or has no `veinfo_pg` registered), an EPT mem_access violation on a `!sve` page produces neither a `#VE` exception nor a `vm_event` notification, causing repeated VM-exit re-execution of the faulting instruction (guest vCPU hang / spin) and bypassing synchronous `p2m_mem_access_check()` introspection.

- **Preconditions under Qubes defaults:**
  Requires an Intel VMX host without hardware `#VE` (`!cpu_has_vmx_virt_exceptions`), `CONFIG_ALTP2M=y` (true in `r44`), and a domain with altp2m explicitly enabled by dom0 (`d->nr_altp2m > 0`, `HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled`, `altp2m_active(d) == true`, a non-host altp2m active on the vCPU, and a page with `!sve` and restricted mem_access). Under Qubes defaults, `altp2m` is disabled for all qubes and XSM is off (dummy policy restricts `HVM_PARAM_ALTP2M` to dom0 via `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` at `hvm.c:4287`). Could not establish whether any custom Qubes introspection add-on enables altp2m on pre-Broadwell / nested VMX CPUs.

- **Decisive lab observation:**
  On an Intel VMX host with `#VE` unavailable (`!cpu_has_vmx_virt_exceptions`) and an HVM domain running in an altp2m view with a `!sve` mem_access-restricted page and either no `veinfo_pg` or `veinfo->semaphore = ~0`, observe whether the EPT violation falls through to `p2m_mem_access_check()` (`vm_event` ring receives a mem_access event) or instead returns `rc = 1` from `hvm_hap_nested_page_fault()` with no `#VE` injected and no `vm_event` emitted.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`): still unfixed (`xen/arch/x86/include/asm/hvm/hvm.h:732-740` is identical). Introduced in `fb8be95ca0` ("x86: altp2m cleanup work", 2016) when moving `altp2m_vcpu_emulate_ve` inline, and preserved by `27a63cdac3` (converting to `alternative_vcall`) and `8f694f789e`.
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior advisory or finding for `altp2m_vcpu_emulate_ve`.

- **Comparison with r43:**
  Identical bug exists in `r43` at `xen/arch/x86/include/asm/hvm/hvm.h:698-706`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/include/asm/hvm/hvm.h:altp2m_vcpu_emulate_ve` and query `"alternative_vcall wrapper returning boolean true ignoring callback return value"`: checked `altp2m_vcpu_update_vmfunc_ve` (`hvm.h:725`, `void` hook), `altp2m_vcpu_update_p2m` (`hvm.h:718`, `void` hook), `hvmemul_vmfunc` (`emulate.c:2678`, properly uses `rc = alternative_call(...)`), `vmx_vcpu_emulate_vmfunc` (`vmx.c:2516`, returns `rc`), and all 17 `alternative_vcall` sites in `hvm.h`; no other wrapper discards a non-void callback return value.

- **Optional features / parameters:**
  - `altp2m` (`HVM_PARAM_ALTP2M`, `nr_altp2m`): Qubes default is disabled (`LIBXL_ALTP2M_MODE_DISABLED` in `xen/tools/libs/light/libxl_x86.c:836-837`, `libxl_create.c:684`; neither `qubes-core-admin` nor `qubes-core-libvirt` sets altp2m). Guest cannot enable it (`xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` at `hvm.c:4287`).
  - Hardware `#VE` (`cpu_has_vmx_virt_exceptions`): host CPU capability; guest cannot change it.

- **Ratings:**
  - `defect: high` — unambiguous return-value bug in a security/introspection path (`alternative_vcall` drops `bool` return and hardcodes `true`), directly violating `vmx_vcpu_emulate_ve()`'s contract and bypassing `p2m_mem_access_check()`.
  - `trigger under Qubes defaults: low` — requires dom0-enabled `altp2m` (off by default in Qubes) and a host CPU without hardware `#VE`.

---

## LEAD X44-0067-02 | xen/arch/x86/include/asm/hvm/hvm.h:839 | hvm_pi_update_irte invokes hvm_funcs.pi_update_irte without null-check while AMD SVM never clears iommu_intpost

- **Path from attacker to line:**
  1. HVM stub domain (or dom0) issues `HYPERVISOR_domctl` with `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_MSI` / `PT_IRQ_TYPE_MSI_TRANSLATE`) -> `do_domctl` (`xen/common/domctl.c:539-542`)
  2. `arch_do_domctl` (`xen/arch/x86/domctl.c:615-639`), passing `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (`domctl.c:624`)
  3. `pt_irq_create_bind` (`xen/drivers/passthrough/x86/hvm.c:384-386`) (and cleanup via `pt_irq_destroy_bind` at `xen/drivers/passthrough/x86/hvm.c:683-684`)
  4. `hvm_pi_update_irte` (`xen/arch/x86/include/asm/hvm/hvm.h:836-840`)

- **Attacker-controlled state and defect:**
  Unlike other optional VMX-only wrappers in `hvm.h` (`hvm_update_vlapic_mode`, `hvm_sync_pir_to_irr`, `hvm_update_host_cr3`), `hvm_pi_update_irte()` calls `alternative_call(hvm_funcs.pi_update_irte, ...)` without checking whether `hvm_funcs.pi_update_irte` is non-NULL:
  ```c
  /* xen/arch/x86/include/asm/hvm/hvm.h:836-840 */
  static inline int hvm_pi_update_irte(const struct vcpu *v,
                                       const struct pirq *pirq, uint8_t gvec)
  {
      return alternative_call(hvm_funcs.pi_update_irte, v, pirq, gvec);
  }
  ```
  ```c
  /* xen/drivers/passthrough/x86/hvm.c:383-387 */
          /* Use interrupt posting if it is supported. */
          if ( iommu_intpost )
          {
              rc = hvm_pi_update_irte(vcpu, info, pirq_dpci->gmsi.gvec);
  ```
  ```c
  /* xen/arch/x86/alternative.c:441-449 */
          else
          {
              /*
               * The function pointer is still NULL.  Seal the whole call, as
               * it's not used.
               */
              buf[0] = 0x0f;
              buf[1] = 0x0b;
              ...
  ```
  On AMD SVM hosts, `svm_function_table` (`xen/arch/x86/hvm/svm/svm.c:2376-2430`) leaves `.pi_update_irte` NULL, so `apply_alt_calls()` seals the call site with `ud2a` (`0x0f 0x0b`). While Intel VT-d (`xen/drivers/passthrough/vtd/iommu.c:2691`) and VMX (`xen/arch/x86/hvm/vmx/vmcs.c:471-476`) clear `iommu_intpost` when posted interrupts are unsupported, AMD IOMMU (`xen/drivers/passthrough/amd/`) and `acpi_iommu_init()` (`xen/drivers/passthrough/x86/iommu.c:66-92`) never clear `iommu_intpost` when `iommu=intpost` is passed on the Xen command line (`xen/drivers/passthrough/iommu.c:117`).
  Consequences:
  - `shown`: On an AMD host booted with `iommu=intpost` and interrupt remapping enabled, `iommu_intpost` remains `true` while `hvm_funcs.pi_update_irte` is `NULL` (patched to `ud2a`), so entering `pt_irq_create_bind()` for an MSI passthrough IRQ executes `ud2a` inside Xen and crashes the host with `#UD`.
  - `inferred`: Even if a stub domain triggers `XEN_DOMCTL_bind_pt_irq` (or dom0 binds a passthrough MSI for `sys-net`/`sys-usb`), the host panics immediately.

- **Preconditions under Qubes defaults:**
  Requires an AMD SVM host with AMD-Vi interrupt remapping enabled AND the non-default Xen boot option `iommu=intpost` set by the host administrator, plus an HVM domain with a passed-through PCI device (stub domain allowed via `XSM_DM_PRIV`, or dom0). Under Qubes defaults, `iommu=intpost` is not set.

- **Decisive lab observation:**
  Boot Xen on an AMD SVM/AMD-Vi host with `iommu=intpost` on the Xen command line and attach a PCI device using MSI to an HVM qube (`XEN_DOMCTL_bind_pt_irq`); observe whether Xen rejects/disables `iommu_intpost` at boot or hits `#UD` (`ud2a`) at `pt_irq_create_bind` -> `hvm_pi_update_irte`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`): still unfixed (`hvm.h:836-840` only dropped `gvec` in commit `c8f29e5e2e`; still omits null-check, and AMD IOMMU still does not clear `iommu_intpost`).
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U39/covered-clean.md:134` mentions commit `cb587f62` (checking `hvm_pi_update_irte` return code when binding) as off by default in Qubes, but does not report the AMD `iommu=intpost` NULL/UD2 defect.

- **Comparison with r43:**
  Identical code exists in `r43` at `xen/arch/x86/include/asm/hvm/hvm.h:789-793`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/include/asm/hvm/hvm.h:hvm_pi_update_irte` and query `"alternative_call hvm_funcs callback without checking function pointer for NULL"`: checked `hvm_sync_pir_to_irr` (`hvm.h:848`, null-checks), `hvm_update_vlapic_mode` (`hvm.h:842`, null-checks), `hvm_update_host_cr3` (`hvm.h:467`, null-checks), `hvmemul_vmfunc` (`emulate.c:2678`, null-checks), `hvm_init_hypercall_page` (`hvm.c:3954`, both VMX and SVM populate hook), and `cpu_callback` (`hvm.c:111`, both VMX and SVM populate `cpu_up_prepare`/`cpu_dead`). No other `hvm_funcs` wrapper lacks a guard for a VMX-only hook.

- **Optional features / parameters:**
  - `iommu=intpost` (`iommu_intpost`): Xen default is `false` (`xen/drivers/passthrough/x86/iommu.c:58`). Qubes default does not enable it (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779-783`, `xen/.config` `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`). A guest cannot change `iommu_intpost`.

- **Ratings:**
  - `defect: medium` — real hypervisor `#UD` crash bug on AMD hosts configured with `iommu=intpost` due to unguarded `alternative_call` on a VMX-only hook and missing `iommu_intpost = false` in AMD IOMMU/SVM init.
  - `trigger under Qubes defaults: low` — `iommu_intpost` is off by default in Xen and Qubes, and cannot be enabled by a guest.
