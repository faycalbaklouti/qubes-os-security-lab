# Findings: X44-0047

Chunk: `X44-0047` | tree `r44` | `xen/arch/x86/hvm/svm/svm.c:1464-2498` (29 functions)

## LEAD X44-0047-01 | xen/arch/x86/hvm/svm/svm.c:2144 | L2 VMLOAD/VMSAVE via nsvm_get_nvmcb_page clobbers or nulls nv->nv_vvmcx while in nested guestmode

- **Path from attacker to the line:**
  1. An HVM/PVH domain with nested SVM enabled (`nested_hvm=1`, `EFER.SVME=1`) runs an L2 guest via `VMRUN`, entering `vcpu_guestmode == 1`, with L1's virtual VMCB `ns_vmcb` leaving `GENERAL2_INTERCEPT_VMLOAD` or `GENERAL2_INTERCEPT_VMSAVE` clear while L0 (`n1vmcb`) keeps them set (which occurs whenever `!cpu_has_svm_vloadsave` or `!paging_mode_hap(v->domain)` in `svm_nested_features_on_efer_update()` at `xen/arch/x86/hvm/svm/nestedsvm.c:1539-1548`). Note `ns_vmcb->_efer` must have `EFER_SVME` set to pass `svm_vmcb_isvalid()` (`xen/arch/x86/hvm/svm/vmcb.c:340`), and `nsvm_vmcb_prepare4vmrun()` (`xen/arch/x86/hvm/svm/nestedsvm.c:464`) loads `v->arch.hvm.guest_efer = ns_vmcb->_efer`.
  2. Inside L2, guest code executes `VMLOAD` or `VMSAVE` with `%rax` set to an unmapped GPA (or any GPA different from L1's active `nv->nv_vvmcxaddr`).
  3. Hardware takes `VMEXIT_VMLOAD` or `VMEXIT_VMSAVE` into `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2500`, with `vcpu_guestmode == 1` at `svm.c:2523-2524`).
  4. `svm_vmexit_handler()` calls `nestedsvm_check_intercepts(v, regs, exit_reason)` (`svm.c:2565`) -> `nsvm_vmcb_guest_intercepts_exitcode()` (`xen/arch/x86/hvm/svm/nestedsvm.c:888-892`). Because L1 did not set `GENERAL2_INTERCEPT_VMLOAD` / `GENERAL2_INTERCEPT_VMSAVE` in `ns_vmcb->_general2_intercepts`, it returns `NESTEDHVM_VMEXIT_HOST`.
  5. `svm_vmexit_handler()` dispatches `case VMEXIT_VMLOAD` -> `svm_vmexit_do_vmload(vmcb, regs, v, regs->rax)` (`svm.c:2951-2952`) or `case VMEXIT_VMSAVE` -> `svm_vmexit_do_vmsave(vmcb, regs, v, regs->rax)` (`svm.c:2954-2955`) while `v` is still in `vcpu_guestmode == 1`.
  6. `svm_vmexit_do_vmload()` (`svm.c:2173-2179`) or `svm_vmexit_do_vmsave()` (`svm.c:2208-2214`) checks `nsvm_efer_svm_enabled(v)` (true because L2's `guest_efer` has `EFER_SVME` set) and calls `nsvm_get_nvmcb_page(v, vmcbaddr)` (`svm.c:2138`).
  7. `nsvm_get_nvmcb_page()` unconditionally calls `nestedsvm_vmcb_map(v, vmcbaddr)` (`svm.c:2144`) -> `xen/arch/x86/hvm/svm/nestedsvm.c:22-52`.

- **What the attacker controls and what goes wrong:**
  The attacker controls `vmcbaddr` (`regs->rax` in L2, and `ns_vmcb->_general2_intercepts` in L1). `nsvm_get_nvmcb_page()` calls `nestedsvm_vmcb_map(v, vmcbaddr)`, which manages the vCPU's active nested VMCB pointer `nv->nv_vvmcx` and `nv->nv_vvmcxaddr`, even though `nsvm_get_nvmcb_page()` never uses `nv->nv_vvmcx` and is invoked by `svm_vmexit_do_vmload()` / `svm_vmexit_do_vmsave()` without checking whether the vCPU is in nested guest mode (or checking `vmcb_get_cpl(vmcb) == 0`):

  ```c
  /* xen/arch/x86/hvm/svm/svm.c:2137-2160 */
  static struct page_info *
  nsvm_get_nvmcb_page(struct vcpu *v, uint64_t vmcbaddr)
  {
      p2m_type_t p2mt;
      struct page_info *page;
      struct nestedvcpu *nv = &vcpu_nestedhvm(v);

      if ( !nestedsvm_vmcb_map(v, vmcbaddr) )
          return NULL;

      /* Need to translate L1-GPA to MPA */
      page = get_page_from_gfn(v->domain, nv->nv_vvmcxaddr >> PAGE_SHIFT,
                               &p2mt, P2M_ALLOC | P2M_UNSHARE);
      if ( !page )
          return NULL;

      if ( !p2m_is_ram(p2mt) || p2m_is_readonly(p2mt) )
      {
          put_page(page);
          return NULL;
      }

      return  page;
  }
  ```

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:22-52 */
  int nestedsvm_vmcb_map(struct vcpu *v, uint64_t vmcbaddr)
  {
      struct nestedvcpu *nv = &vcpu_nestedhvm(v);

      if ( nv->nv_vvmcx != NULL && nv->nv_vvmcxaddr != vmcbaddr )
      {
          ASSERT(vvmcx_valid(v));
          hvm_unmap_guest_frame(nv->nv_vvmcx, 1);
          nv->nv_vvmcx = NULL;
          nv->nv_vvmcxaddr = INVALID_PADDR;
      }

      if ( !nv->nv_vvmcx )
      {
          bool writable;
          void *vvmcx = hvm_map_guest_frame_rw(paddr_to_pfn(vmcbaddr), 1,
                                               &writable);

          if ( !vvmcx )
              return 0;
          if ( !writable )
          {
              hvm_unmap_guest_frame(vvmcx, 1);
              return 0;
          }
          nv->nv_vvmcx = vvmcx;
          nv->nv_vvmcxaddr = vmcbaddr;
      }

      return 1;
  }
  ```

  Consequences:
  1. **Xen ring-0 NULL pointer dereference / host crash (`shown`):** When L2 executes `VMLOAD` or `VMSAVE` with an unmapped or non-writable `vmcbaddr != nv->nv_vvmcxaddr`, `nestedsvm_vmcb_map()` unmaps L1's active `nv->nv_vvmcx` and clears `nv->nv_vvmcx = NULL` and `nv->nv_vvmcxaddr = INVALID_PADDR`, then fails `hvm_map_guest_frame_rw()` and returns `0`. `svm_vmexit_do_vmload()` (`svm.c:2180-2185`) / `svm_vmexit_do_vmsave()` (`svm.c:2215-2220`) injects `#GP(0)` and returns while `v` remains in nested guest mode (`vcpu_guestmode == 1`). If L1 intercepts `#GP`, `hvm_inject_event()` (`hvm.c:1780-1788`) triggers `nestedsvm_vmexit_n2n1()` -> `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:947`), which dereferences `ns_vmcb` (`NULL`). Otherwise, on the very next VMEXIT from L2, `svm_vmexit_handler()` (`svm.c:2554-2564`) unconditionally executes `struct vmcb_struct *ns_vmcb = nv->nv_vvmcx; exitinfo1 = ns_vmcb->exitinfo1;`, dereferencing `NULL` in Xen ring 0 and panicking the host.
  2. **L2 bypass of L1 nested paging isolation and VMCB redirection (`shown`):** When L2 supplies a valid writable L1 GPA `vmcbaddr != nv->nv_vvmcxaddr`, `nestedsvm_vmcb_map()` and `nsvm_get_nvmcb_page()` look up `vmcbaddr` directly in L1's P2M (`v->domain`) instead of translating L2 GPA through L1's nested page tables (`nsvm_hap_walk_L1_p2m()`), allowing L2 to `VMLOAD`/`VMSAVE` arbitrary writable L1 RAM pages and simultaneously redirecting `nv->nv_vvmcx` so the next L2->L1 VMEXIT overwrites that L1 page with VMCB exit state instead of L1's VMCB.
  3. **Missing CPL==0 check on `VMLOAD`/`VMSAVE` (`inferred`):** Neither `svm_vmexit_do_vmload()` (`svm.c:2163-2195`) nor `svm_vmexit_do_vmsave()` (`svm.c:2198-2226`) checks `vmcb_get_cpl(vmcb) == 0` before executing `svm_vmload_pa()`/`svm_vmsave_pa()` (unlike `VMEXIT_XSETBV` at `svm.c:2965`). On AMD SVM, instruction intercepts for `VMLOAD`/`VMSAVE` take priority over the CPL!=0 `#GP` check when `EFER.SVME=1` in the hardware VMCB, so an unprivileged guest ring-3 process in an L1 (or L2) guest with `EFER.SVME=1` can invoke `svm_vmexit_do_vmload()`/`svm_vmexit_do_vmsave()` (only gated by `nsvm_efer_svm_enabled`). Whether AMD hardware suppresses the intercept at CPL!=0 on all steppings was not verified on live hardware (AMD APM Vol. 2 lists SVM instruction intercepts ahead of CPL checks for VMLOAD/VMSAVE).

- **Preconditions under Qubes defaults:**
  - **Requires nested virtualization (`nested_hvm=1` and CPUID `SVM` exposed to the guest)** so that `hvm_efer_valid()` (`xen/arch/x86/hvm/hvm.c:969`) permits setting `EFER.SVME`.
  - **Under Qubes OS defaults, nested virtualization is disabled** for all HVM and PVH qubes (`qubes-core-admin/templates/libvirt/xen.xml:25-27` emits `<feature name='vmx' policy='disable'/>` and `<feature name='svm' policy='disable'/>`; `tools/libs/light/libxl_create.c:468` sets `b_info->nested_hvm` default to `false`). Guests cannot enable `nested_hvm` themselves.
  - **Requires `!cpu_has_svm_vloadsave` (pre-Zen AMD CPUs without Virtual VMLOAD/VMSAVE, or virtualized SVM hosts without `SVM_FEATURE_VLOADSAVE`)** so `svm_nested_features_on_efer_update()` (`nestedsvm.c:1539-1548`) leaves `GENERAL2_INTERCEPT_VMLOAD | GENERAL2_INTERCEPT_VMSAVE` enabled on `n1vmcb` (and therefore merged onto `n2vmcb`). On Zen 1+ bare-metal AMD hosts with HAP and `cpu_has_svm_vloadsave=1`, `vloadsave_enable=1` and `GENERAL2_INTERCEPT_VMLOAD|VMSAVE` are cleared on `n1vmcb`, so L2 `VMLOAD`/`VMSAVE` without L1 intercepts execute in hardware without taking a VMEXIT to L0.
  - Could not verify on live hardware whether any Zen+ path can temporarily clear `vloadsave_enable` while keeping L2 `EFER.SVME=1` (source review of `nestedsvm.c:1537-1585` shows clearing `EFER.SVME` sets `vloadsave_enable=0` and intercepts, but then `nsvm_efer_svm_enabled(v)` is false).

- **Decisive observation for a lab test:**
  On an AMD host (or nested KVM AMD host) without `SVM_FEATURE_VLOADSAVE` running Xen with an HVM guest configured with `nestedhvm=1`: boot L1, enable `EFER.SVME`, enter L2 via `VMRUN` with `ns_vmcb->_general2_intercepts` having `GENERAL2_INTERCEPT_VMRUN` set and `GENERAL2_INTERCEPT_VMLOAD` clear, and execute `VMLOAD` in L2 with `%rax` set to an unmapped GPA followed by any VMEXIT-causing instruction. Observe a Xen hypervisor page fault (`CR2 == offsetof(struct vmcb_struct, exitinfo1)` = `0x78`, or `ns_vmcb` NULL dereference in `svm_vmexit_handler` / `nsvm_vmcb_prepare4vmexit`) and host panic on the Xen serial console.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, dev-qubes 4.23-unstable): `git log -L 2140,2163:xen/arch/x86/hvm/svm/svm.c` shows only `85fc517ec3` ("x86/AMD: Fix nested svm crash due to assertion in __virt_to_maddr") and `ffe4f0fe17` ("x86/svm: Misc coding style corrections"). Code at lines `2141-2229` in newest upstream is identical except `struct vmcb_struct` -> `struct vmcb` (`97bf370375`). **Not fixed upstream.**
  - `xsa-history.tsv`: no XSA covers `nsvm_get_nvmcb_page`, `svm_vmexit_do_vmload`, or `svm_vmexit_do_vmsave`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior advisory, proof, or lane finding references `nsvm_get_nvmcb_page`, `svm_vmexit_do_vmload`, or `svm_vmexit_do_vmsave`.

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/hvm/svm/svm.c:2185-2273`) has the **exact same code** for `nsvm_get_nvmcb_page()`, `svm_vmexit_do_vmload()`, and `svm_vmexit_do_vmsave()`, and the exact same `nestedsvm_vmcb_map()` in `r43/xen/arch/x86/hvm/svm/nestedsvm.c:39-69`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:nsvm_get_nvmcb_page -k 15`, `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_vmexit_do_vmload -k 15`, and `xenidx.py query --tree r44 "map or unmap nested VMCB or VMCS guest frame while in nested guest mode" -k 15`.
  - Checked top hits:
    - `xen/arch/x86/hvm/svm/svm.c:svm_vmexit_do_vmrun` (`2117-2135`): calls `nestedsvm_vmcb_map()`, but `svm_vmcb_isvalid()` (`vmcb.c:387`) requires `GENERAL2_INTERCEPT_VMRUN` in L1's `ns_vmcb`, so L2 `VMRUN` is always injected back to L1 (`NESTEDHVM_VMEXIT_INJECT`) rather than reaching `svm_vmexit_do_vmrun()` in `vcpu_guestmode == 1`. (Note: `svm_vmexit_do_vmrun` also has no `vmcb_get_cpl` check.)
    - `xen/arch/x86/hvm/svm/svm.c:svm_vmexit_do_vmload` (`2163-2195`) and `svm_vmexit_do_vmsave` (`2198-2226`): both call `nsvm_get_nvmcb_page()` and share the exact defect.
    - `xen/arch/x86/hvm/svm/nestedsvm.c:nestedsvm_vmcb_map` (`22-52`): the helper that unmaps `nv->nv_vvmcx` before attempting the new map.
    - `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmptrld` (`1760-1834`): calls `nvmx_purge_vvmcs()` when `nvcpu->nv_vvmcxaddr != gpa`, but VMX instructions executed in L2 are unconditionally intercepted to L1 by `nvmx_n2_vmexit_handler()` (`vvmx.c`), so `nvmx_handle_vmptrld()` is only invoked from L1.

- **Optional features / parameters:**
  - `nested_hvm`: Qubes default is **off** (`false`), configured in `qubes-core-admin/templates/libvirt/xen.xml:25-27` (`<feature name='svm' policy='disable'/>`) and `tools/libs/light/libxl_create.c:468` (`libxl_defbool_setdefault(&b_info->nested_hvm, false)`). Guest **cannot** change it.
  - `cpu_has_svm_vloadsave` (host CPU feature `CPUID 0x8000000A.EDX[15]`): hardware capability; off on pre-Zen AMD CPUs and some virtualized SVM environments, on on AMD Zen 1+ bare metal. Guest **cannot** change it.

- **Ratings:**
  - `defect: high` — Unconditional NULL pointer dereference in Xen ring 0 (`svm.c:2563` / `nestedsvm.c:947`) and L2->L1 P2M isolation break caused directly by `nsvm_get_nvmcb_page()` mutating `nv->nv_vvmcx` via `nestedsvm_vmcb_map()` during L2 `VMLOAD`/`VMSAVE`.
  - `trigger under Qubes defaults: low` — Requires `nested_hvm=1` (disabled by default in Qubes OS, guest cannot enable it) and a host CPU without `SVM_FEATURE_VLOADSAVE` (absent on pre-Zen AMD CPUs / some virtualized SVM hosts, present on modern Zen+ bare-metal AMD hosts).

---

## LEAD X44-0047-02 | xen/arch/x86/hvm/svm/svm.c:1831 | Guest-controlled MSR index into d->arch.hvm.svm.osvw.raw[] lacks array_index_nospec()

- **Path from attacker to the line:**
  1. An HVM or PVH guest on an AMD host executes `RDMSR` with arbitrary 32-bit `ECX` (or triggers HVM instruction emulation reading an MSR).
  2. `VMEXIT_MSR` -> `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2928-2929`) -> `svm_do_msr_access()` (`svm.c:2051`) -> `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3628`) -> `svm_msr_read_intercept(msr, msr_content)` (`svm.c:1662`).
  3. Inside `svm_msr_read_intercept()`, the `switch ( msr )` tests `msr - MSR_AMD_OSVW_ID_LENGTH <= 1` (`svm.c:1827-1828`), checks `if ( !d->arch.cpuid->extd.osvw ) goto gpf;` (`svm.c:1829-1830`), and loads `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]` (`svm.c:1831`).

- **What the attacker controls and what goes wrong:**
  The attacker directly controls the 32-bit unsigned integer `msr` (`regs->ecx`). Under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (enabled in Qubes `xen/.config`), `svm_msr_read_intercept()` indexes `d->arch.hvm.svm.osvw.raw[2]` using `msr - MSR_AMD_OSVW_ID_LENGTH` without `array_index_nospec()` or `array_access_nospec()`:

  ```c
  /* xen/arch/x86/hvm/svm/svm.c:1827-1832 */
  case MSR_AMD_OSVW_ID_LENGTH:
  case MSR_AMD_OSVW_STATUS:
      if ( !d->arch.cpuid->extd.osvw )
          goto gpf;
      *msr_content = d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH];
      break;
  ```

  Inspection of the Qubes `r44` compiled object (`build-r44/xen/arch/x86/hvm/svm/svm.o`, `objdump -d -l --disassemble=svm_msr_read_intercept`) confirms GCC emits an unmasked speculative indexed load directly from `msr - 0xc0010140U`:

  ```asm
  161f: lea    0x3ffefec0(%rcx),%eax
  1625: cmp    $0x1,%eax
  1628: ja     1760 <svm_msr_read_intercept+0x220>
  162e: mov    0x570(%r8),%rdx
  1635: testb  $0x2,0x599(%rdx)
  163c: je     1950 <svm_msr_read_intercept+0x410>
  1642: mov    0x3d8(%r8,%rax,8),%rax
  164a: mov    %rax,(%rsi)
  ```

  Consequences:
  1. **Speculative out-of-bounds read gadget in Xen (`shown`):** If the branch predictor mispredicts past `ja` (`1628`) and `je` (`163c`), `mov 0x3d8(%r8,%rax,8),%rax` speculatively loads from `((char *)d + 0x3d8 + (uint64_t)(uint32_t)(msr - 0xc0010140U) * 8)` (up to +32 GiB beyond `struct domain`) and stores the value to `*msr_content` without `array_index_nospec()` clamping. By contrast, Xen's own MSR read handlers in `xen/arch/x86/hvm/hvm.c:3595,3602,3612` (including the 2-element `case MSR_MTRRfix16K_80000: case MSR_MTRRfix16K_A0000:`) and `xen/arch/x86/msr.c:360` (`MSR_AMD64_DR0..3_ADDRESS_MASK`) apply `array_index_nospec()` to `msr - BASE`.
  2. **Practical speculative disclosure barrier (`inferred`):** Because `extd.osvw` is not exposed in default or max HVM CPUID policies (`cpufeatureset.h:166`), the `testb $0x2, 0x599(%rdx); je` branch is always taken architecturally for standard Qubes guests (limiting training of the second branch to mis-training / cross-branch aliasing), and no dependent secret-indexed memory load immediately follows `*msr_content = ...` before `svm_do_msr_access()` returns to the guest (`msr_split()` writes to `regs->eax`/`regs->edx`). Thus, while it is a clear missing `array_index_nospec()` / `array_access_nospec()` hardening bug under Xen's Spectre v1 conventions, practical end-to-end secret exfiltration under Qubes defaults is unconfirmed and likely difficult without an additional gadget or `osvw` enabled.

- **Preconditions under Qubes defaults:**
  - Any HVM or PVH guest on an AMD host reaches `svm_msr_read_intercept()` via `RDMSR` with any 32-bit `ECX` (including values `> 0xc0010117` that reach `161f: lea 0x3ffefec0(%rcx),%eax; cmp $0x1,%eax`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes `xen/.config`.
  - `d->arch.cpuid->extd.osvw` is `0` under Qubes defaults (not tagged `A`/`S`/`H` in `xen/include/public/arch-x86/cpufeatureset.h:166`); guests cannot enable it.

- **Decisive observation for a lab test:**
  Compare disassembly of `svm_msr_read_intercept()` before and after wrapping `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]` with `array_access_nospec(d->arch.hvm.svm.osvw.raw, msr - MSR_AMD_OSVW_ID_LENGTH)`: before the fix, `mov 0x3d8(%r8,%rax,8),%rax` executes without an intervening `cmp` + `sbb` + `and` nospec mask; after the fix, GCC emits the `array_index_mask_nospec` mask clamping `%rax` to `[0, 1]` before the load.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`): `git log -L 1830,1836:xen/arch/x86/hvm/svm/svm.c` shows only `c416666181` ("x86/svm: Fixes to OS Visible Workaround handling", 2018) and `19dc944809` (struct rename). Line 1834 in newest upstream is still unmasked `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]`. **Not fixed upstream.**
  - `xsa-history.tsv`: no XSA for `osvw.raw` / `svm_msr_read_intercept` Spectre v1.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior advisory, proof, or lane finding mentions `osvw.raw` or missing `array_index_nospec` in `svm_msr_read_intercept`.

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/hvm/svm/svm.c:1874-1879`) has the **exact same code** (`*msr_content = d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH];`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_msr_read_intercept -k 10` and `xenidx.py query --tree r44 "MSR read switch indexing array with msr minus base without array_index_nospec" -k 10`.
  - Checked hits:
    - `xen/arch/x86/hvm/hvm.c:hvm_msr_read_intercept` (`3595,3602,3612`): properly uses `array_index_nospec()`.
    - `xen/arch/x86/msr.c:guest_rdmsr` (`360`): properly uses `array_index_nospec()`.
    - `xen/arch/x86/hvm/vmx/vmx.c:vmx_msr_read_intercept` (`3445-3544`): no `msr - BASE` array indexing.
    - `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_msr_read_intercept` (`2161-2335`): no `msr - BASE` array indexing.
    - `xen/arch/x86/hvm/viridian/synic.c:viridian_synic_rdmsr` (`264`) and `viridian/time.c` (`366,391,471,495`): properly use `array_access_nospec()`.

- **Optional features / parameters:**
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: **on** (`=y`) in Qubes `xen/.config`.
  - CPUID `OSVW` (`d->arch.cpuid->extd.osvw`): **off** by default for HVM/PVH guests (not in default or max HVM featureset in `xen/include/public/arch-x86/cpufeatureset.h:166`). Guest **cannot** change it. Note that speculative execution reaches the branch guard at `svm.c:1829` even when `extd.osvw == 0`, though the always-taken branch impedes straightforward training.

- **Ratings:**
  - `defect: medium` — Clear missing `array_index_nospec()` / `array_access_nospec()` hardening on a guest-controlled 32-bit MSR array index, verified in compiled assembly, inconsistent with Xen's own MSR handlers under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.
  - `trigger under Qubes defaults: low` — Any AMD HVM/PVH guest reaches the `cmp $0x1,%eax` / `mov 0x3d8(%r8,%rax,8),%rax` site via `RDMSR`, but `d->arch.cpuid->extd.osvw` is always `0` under Qubes defaults (requiring misprediction of two consecutive branches, the second of which is never architecturally not-taken) and there is no immediate second dependent load gadget in `svm_msr_read_intercept()`.
