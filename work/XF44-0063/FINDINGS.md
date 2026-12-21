# Audit Findings — Chunk X44-0063 (`xen/arch/x86/hvm/vmx/vvmx.c:1493-2828`)

## Note on Qubes OS Defaults and Reachability (`scope.tsv` check)

`scope.tsv` lists `xen/arch/x86/hvm/vmx/vvmx.c` as class `G` with note: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default."*

Verification against `r44` confirms:
- Three functions in this chunk are reached by every HVM/PVH qube on Intel VMX hosts under Qubes defaults, and all three fail closed immediately when nested virtualization is disabled:
  - `nvmx_switch_guest` (`vvmx.c:1494`, called on every VMX vmentry from `xen/arch/x86/hvm/vmx/entry.S:86`): `nv_guestmode`, `nv_vmentry_pending`, `nv_vmexit_pending` are all 0.
  - `nvmx_handle_vmx_insn` (`vvmx.c:2066`, called from `vmx_vmexit_handler` at `vmx.c:4670`): rejects immediately with `#UD` at `vvmx.c:2072` (`!nestedhvm_enabled(curr->domain)`).
  - `nvmx_msr_read_intercept` (`vvmx.c:2161`, called from `vmx_msr_read_intercept` at `vmx.c:3498`): rejects immediately with `#GP` at `vvmx.c:2169` (`!nestedhvm_enabled(d) || !d->arch.cpuid->basic.vmx`).
- Every other runtime function in this chunk requires `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled(d)` in `xen/arch/x86/include/asm/hvm/nestedhvm.h:26-29`), which is **disabled by default** in Qubes OS:
  - `qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `<feature name='vmx' policy='disable'/>` and `<feature name='svm' policy='disable'/>`.
  - `tools/libs/light/libxl_create.c:468` defaults `b_info->nested_hvm` to `false`.
  - `xen/arch/x86/hvm/hvm.c:4166` and `4442` deprecate `HVM_PARAM_NESTEDHVM` and return `-EINVAL`; `XEN_DOMCTL_CDF_nested_virt` can only be set by dom0 at domain creation (`xen/common/domain.c:809`, `xen/arch/x86/domain.c:597`). A guest cannot enable it.
- `start_nested_vmx` (`vvmx.c:2813`) is `__init` (boot-only via `nestedhvm_setup` at `nestedhvm.c:159`).

Consequently, all 13 leads below require an Intel VMX host with **optional `nested_virt` explicitly enabled by dom0** (`trigger under Qubes defaults: low`). Several of them (`X44-0063-01`, `X44-0063-02`, `X44-0063-03`, `X44-0063-05`) are severe Xen hypervisor defects (host memory corruption/UAF via hardware shadow VMCS, Xen stack information leak, host NULL-pointer dereference, and unbounded Xen heap exhaustion) whenever nested virtualization is enabled.

---

## LEAD X44-0063-01 | xen/arch/x86/hvm/vmx/vvmx.c:1588 | VMXOFF and failed VMPTRLD purge shadow VMCS without disabling VMCS shadowing or VMCLEARing the unpinned physical page

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled on a CPU supporting VMCS shadowing) executes `VMPTRLD` -> `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2110`) -> `nvmx_handle_vmptrld` (`vvmx.c:1760`) -> `nvmx_set_vmcs_pointer` (`vvmx.c:1828`, `1166-1179`), which enables `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` and writes the host physical address of the guest page into hardware `VMCS_LINK_POINTER`.
  2. Guest then executes either:
     - `VMXOFF` -> `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2098`) -> `nvmx_handle_vmxoff` (`vvmx.c:1588`) -> `nvmx_purge_vvmcs` (`vvmx.c:836-852`); or
     - `VMPTRLD` with a different GPA that fails mapping/writability/revision check -> `nvmx_handle_vmptrld` (`vvmx.c:1784-1785`) -> `nvmx_purge_vvmcs` (`vvmx.c:836-852`), returning early at `vvmx.c:1806` or `vvmx.c:1822-1823`.
     - (Related teardown path outside chunk: `nvmx_domain_relinquish_resources` at `vvmx.c:199` also calls `nvmx_purge_vvmcs(v)` directly without clearing the shadow VMCS pointer or `__vmpclear(vmcs_shadow_maddr)`.)
- **Attacker control and what goes wrong:**
  The L1 guest controls the sequence of `VMPTRLD`, hardware-shadowed `VMREAD`/`VMWRITE`, `VMXOFF` or failing `VMPTRLD`, and memory release (`XENMEM_decrease_reservation` on the former vVMCS GFN).
  Unlike `nvmx_handle_vmclear` (`vvmx.c:1889-1893`), which calls `nvmx_clear_vmcs_pointer(v, nvcpu->nv_vvmcx)` before `nvmx_purge_vvmcs(v)`, neither `nvmx_handle_vmxoff` nor `nvmx_handle_vmptrld` clears VMCS shadowing before purging:
  ```c
  /* vvmx.c:1583-1593 */
  static int nvmx_handle_vmxoff(struct cpu_user_regs *regs)
  {
      struct vcpu *v=current;
      struct nestedvmx *nvmx = &vcpu_2_nvmx(v);

      nvmx_purge_vvmcs(v);
      nvmx->vmxon_region_pa = INVALID_PADDR;

      vmsucceed(regs);
      return X86EMUL_OKAY;
  }
  ```
  ```c
  /* vvmx.c:1784-1828 */
      if ( nvcpu->nv_vvmcxaddr != gpa )
          nvmx_purge_vvmcs(v);

      if ( !vvmcx_valid(v) )
      {
          bool writable;
          void *vvmcx = hvm_map_guest_frame_rw(paddr_to_pfn(gpa), 1, &writable);
          ...
                  if ( ((vvmcs->revision_id ^ vmx_caps.basic_msr) &
                        VMX_BASIC_REVISION_MASK) || ... )
                  {
                      hvm_unmap_guest_frame(vvmcx, 1);
                      vmfail(regs, VMX_INSN_VMPTRLD_INCORRECT_VMCS_ID);

                      return X86EMUL_OKAY;
                  }
          ...
          if ( !vvmcx )
          {
              vmfail(regs, VMX_INSN_VMPTRLD_INVALID_PHYADDR);
              goto out;
          }
      }
  ```
  `nvmx_purge_vvmcs` (`vvmx.c:836-852`) only `__vmpclear`s `nv_n2vmcx_pa` (not `vmcs_shadow_maddr`), drops the page reference via `hvm_unmap_guest_frame(nvcpu->nv_vvmcx, 1)` (`put_page` at `hvm.c:2794`), and zeroes `v->arch.hvm.vmx.vmcs_shadow_maddr = 0` (`vvmx.c:846`), without calling `nvmx_clear_vmcs_pointer(v, nvcpu->nv_vvmcx)`.
  Consequences:
  - **shown:** `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` remains set in both `v->arch.hvm.vmx.secondary_exec_control` and hardware `SECONDARY_VM_EXEC_CONTROL`, and hardware `VMCS_LINK_POINTER` retains the physical MADDR of the unmapped, unpinned former vVMCS page.
  - **shown:** Because `v->arch.hvm.vmx.vmcs_shadow_maddr` is zeroed at `vvmx.c:846`, subsequent `__vmx_clear_vmcs` (`vmcs.c:634`) and `vmx_vmcs_switch` (`vmcs.c:1017`) skip `__vmpclear(vmcs_shadow_maddr)`, so the hardware shadow VMCS is never `VMCLEAR`ed.
  - **shown:** Because `hvm_unmap_guest_frame` released Xen's page reference (`put_page`), the guest can release the page back to Xen (`XENMEM_decrease_reservation`).
  - **inferred:** (1) The CPU's internal VMCS cache may still hold dirty state for the un-`VMCLEAR`ed shadow VMCS and later write it back to the physical frame after Xen reallocates that frame to Xen or another domain (physical memory corruption / use-after-free). (2) Because hardware executes non-trapped `VMREAD`/`VMWRITE` directly against `VMCS_LINK_POINTER` without VM-exiting while `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` is set, the L1 guest retains direct hardware `VMREAD`/`VMWRITE` access to the stale physical frame address (even after `VMXOFF` or failed `VMPTRLD`) whenever the reallocated frame holds a matching shadow VMCS header.
- **Preconditions under Qubes defaults:** Requires Intel VMX host with `cpu_has_vmx_vmcs_shadowing` (Haswell and newer) and a domain created with `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults. Nothing unestablished in the code path.
- **Decisive observation for a lab test:** In a nested-virt-enabled HVM guest on a VMCS-shadowing-capable CPU, after `VMPTRLD(gpa1)` followed by `VMXOFF` (or `VMPTRLD(invalid_gpa)`): (a) dumping L1's hardware VMCS shows `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` still set and `VMCS_LINK_POINTER` still equal to the host MADDR of `gpa1` while `v->arch.hvm.vmx.vmcs_shadow_maddr == 0`; (b) `VMREAD` executed in L1 does not exit with `#UD` or `VMFailInvalid` (hardware services it directly from the stale `VMCS_LINK_POINTER` page); and (c) the page's refcount drops so `XENMEM_decrease_reservation` frees the MFN while hardware `VMCS_LINK_POINTER` still references it.
- **Duplicate search:**
  - Upstream `git log -L 1583,1593:xen/arch/x86/hvm/vmx/vvmx.c` and `1780,1834` (HEAD `119f9b8f47`): last touched by `307ee30a14` (2018) and `25211747f5` (2025, which fixed NULL deref when `!writable` on initial VMPTRLD but did not fix the missing `nvmx_clear_vmcs_pointer` before `nvmx_purge_vvmcs`). Not fixed upstream.
  - `xsa-history.tsv`: XSA-278 (`35cd5ba36751`) fixed VT-x instructions when `nested_virt` is disabled; commit `75ce36eb72` introduced `nvmx_set/clear_vmcs_pointer` only in `nvmx_handle_vmptrld`/`nvmx_handle_vmclear`, missing `nvmx_purge_vvmcs` / `nvmx_handle_vmxoff` / `nvmx_handle_vmptrld` switch-away.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding or submission for this bug.
- **Other tree (`r43`):** Same code (`vvmx.c:1587-1597` and `1788-1837` in `r43`; note `r43` also predates `25211747f5`, so in `r43` a read-only page in `nvmx_handle_vmptrld` additionally falls through to `nvmx_set_vmcs_pointer(v, NULL)`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmxoff` and `nvmx_handle_vmptrld`, plus `query "unmap guest frame without clearing shadow VMCS link pointer"`: checked `nvmx_purge_vvmcs` (`vvmx.c:836`), `nvmx_domain_relinquish_resources` (`vvmx.c:199`), `nvmx_handle_vmclear` (`vvmx.c:1889`), `nestedhvm_vcpu_reset` (`nestedhvm.c:36`, which calls `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` directly without calling `nvmx_clear_vmcs_pointer` — though currently `nestedhvm_vcpu_reset` is only called on `EFER.SVME` clear on SVM and during `nestedhvm_vcpu_initialise`). Confirmed `nvmx_domain_relinquish_resources` (`vvmx.c:199`) shares the same missing `__vmpclear(vmcs_shadow_maddr)` because it calls `nvmx_purge_vvmcs(v)` directly; placing `nvmx_clear_vmcs_pointer` inside `nvmx_purge_vvmcs` (when `cpu_has_vmx_vmcs_shadowing && vvmcx_valid(v)`) fixes all three sites (`vmxoff`, `vmptrld`, `relinquish_resources`).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `tools/libs/light/libxl_create.c:468`), guest cannot change (`hvm.c:4166` returns `-EINVAL`); host CPU feature `cpu_has_vmx_vmcs_shadowing`, hardware default on Intel Haswell+, guest cannot change.
- **Ratings:**
  - `defect: high` — Leaves an active hardware shadow VMCS linked to an unpinned, guest-freeable physical MFN without `VMCLEAR`, causing physical memory UAF/corruption or cross-domain VMCS access once the page is reallocated.
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, which is off by default in Qubes OS and cannot be enabled by a guest.

---

## LEAD X44-0063-02 | xen/arch/x86/hvm/vmx/vvmx.c:1971 | Uninitialized Xen stack variable `operand` in `nvmx_handle_vmwrite` leaks 4-6 bytes of hypervisor stack to guest

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled, after `VMXON` and `VMPTRLD`) executes `VMWRITE` with a memory source operand using a 16-bit or 32-bit address-size (e.g., in 64-bit mode with a `0x67` address-size override prefix `vmwrite rdx, [eax]`, or in 32-bit protected mode) for a field that traps to Xen (all fields when `!cpu_has_vmx_vmcs_shadowing`, or `IO_BITMAP_A`/`IO_BITMAP_B`/`MSR_BITMAP` when VMCS shadowing is active, since `nvmx_vcpu_initialise` at `vvmx.c:113-118` sets those bits in `vmwrite_bitmap`).
  2. `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2122`) -> `nvmx_handle_vmwrite` (`vvmx.c:1967-2010`) -> `decode_vmx_inst` (`vvmx.c:395-469`) -> `set_vvmcs_safe` (`vvmx.c:1987`).
- **Attacker control and what goes wrong:**
  The guest controls the `VMWRITE` instruction's address-size override prefix (`0x67`), the VMCS field encoding (`reg2`), and the memory source operand.
  In `nvmx_handle_vmwrite`:
  ```c
  /* vvmx.c:1967-1988 */
  static int nvmx_handle_vmwrite(struct cpu_user_regs *regs)
  {
      struct vcpu *v = current;
      struct vmx_inst_decoded decode;
      unsigned long operand;
      u64 vmcs_encoding;
      enum vmx_insn_errno err;
      int rc;

      rc = decode_vmx_inst(regs, &decode, &operand);
      if ( rc != X86EMUL_OKAY )
          return rc;
      ...
      vmcs_encoding = reg_read(regs, decode.reg2);
      err = set_vvmcs_safe(v, vmcs_encoding, operand);
  ```
  And in `decode_vmx_inst` (`vvmx.c:435, 450-451`):
  ```c
      size = 1 << (info.fields.addr_size + 1);
      ...
      int rc = hvm_copy_from_guest_linear(poperandS, base, size, 0, &pfinfo);
  ```
  `operand` is never initialized (`unsigned long operand;`, 8 bytes on x86_64). When the instruction uses a 32-bit address size (`info.fields.addr_size == 1`, e.g., `0x67` prefix in 64-bit mode, or default in 32-bit protected mode), `size` is `4`; with a 16-bit address size in 32-bit/16-bit protected mode (`addr_size == 0`), `size` is `2`. `hvm_copy_from_guest_linear` writes only the low 2 or 4 bytes of `operand`, leaving the upper 4 or 6 bytes holding uninitialized Xen hypervisor stack contents. `set_vvmcs_safe(v, vmcs_encoding, operand)` then writes all 64 bits of `operand` into the virtual/shadow VMCS (for any 64-bit full field such as `IO_BITMAP_A`, `IO_BITMAP_B`, `MSR_BITMAP` — which always trap even with VMCS shadowing enabled — or any natural-width/64-bit field without VMCS shadowing).
  Consequences:
  - **shown:** `nvmx_handle_vmwrite` writes 4 bytes (in 64-bit mode with `0x67` prefix) or 6 bytes (in 32-bit/16-bit protected mode with 16-bit address size) of uninitialized Xen stack memory into a guest-readable 64-bit vVMCS field (`IO_BITMAP_A`, `IO_BITMAP_B`, `MSR_BITMAP`, or any 64-bit/natural-width field).
  - **shown:** A subsequent `VMREAD` of the same field (which even succeeds in hardware when VMCS shadowing is enabled, since `vmread_bitmap` is all-zero) returns those uninitialized Xen stack bytes directly to the guest.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` on an Intel VMX host (works both with and without VMCS shadowing because `IO_BITMAP_A`, `IO_BITMAP_B`, and `MSR_BITMAP` are always intercepted on `VMWRITE` per `vvmx.c:113-118`). Not met under Qubes defaults. Nothing unestablished.
- **Decisive observation for a lab test:** In a 64-bit nested-virt guest, execute `VMWRITE` to `IO_BITMAP_A` (`0x2000`) with a `0x67`-prefixed 32-bit memory operand (`vmwrite rdx, [eax]`) pointing to a zeroed guest qword, then execute `VMREAD` on `IO_BITMAP_A`: the upper 32 bits returned by `VMREAD` contain non-zero Xen hypervisor stack bytes (e.g., a Xen text/stack address half) rather than 0 or the guest memory's upper 32 bits.
- **Duplicate search:**
  - Upstream `git log -L 1967,2010:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): last touched by `68a15d6bd8` (2018). Not fixed upstream. (Note: xen-devel 2026-08 `[PATCH] vvmx: Fix uninitialised writeback to vmcs12` was not merged into HEAD `119f9b8f47` and by title relates to vmcs12 writeback, not `nvmx_handle_vmwrite` stack init, though `decode_vmx_inst` itself is the underlying root cause of using `addr_size` instead of operand size.)
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:1975-2014` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmwrite` and `query "copy fewer bytes from guest linear memory into uninitialized stack variable"`: checked every caller of `decode_vmx_inst` in `vvmx.c`:
    - `nvmx_handle_vmxon` (`1537`), `nvmx_handle_vmptrld` (`1765`), `nvmx_handle_vmptrst` (`1842`), `nvmx_handle_vmclear` (`1867`) all initialize `unsigned long gpa = 0;`.
    - `nvmx_handle_invept` (`2015`: `unsigned long eptp;`) and `nvmx_handle_invvpid` (`2043`: `unsigned long vpid;`) ALSO leave their local variables uninitialized! `vpid` is unused; `eptp` is passed to `np2m_flush_base(current, eptp)` (functional bug rather than direct guest leak; noted in X44-0063-10).
    - `nvmx_handle_vmread` (`1930`) initializes `u64 value = 0;`.
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: high` — Deterministic, direct disclosure of 4-6 bytes of uninitialized Xen hypervisor stack memory per `VMWRITE`/`VMREAD` pair (works even with VMCS shadowing enabled via `IO_BITMAP_A`/`B`/`MSR_BITMAP`).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, which is off by default in Qubes OS and cannot be enabled by a guest.

---

## LEAD X44-0063-03 | xen/arch/x86/hvm/vmx/vvmx.c:2530 | Unchecked NULL pointer dereference of `nvmx->iobitmap[port >> 15]` in `nvmx_n2_vmexit_handler` (host panic/DoS)

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) enters L2 with `CPU_BASED_ACTIVATE_IO_BITMAP == 0` (so `nvmx_vmresume` at `vvmx.c:1660` skips `map_io_bitmap_all(v)` and `nvmx->iobitmap[0]` and `nvmx->iobitmap[1]` remain `NULL`).
  2. Either:
     - **Path A (without VMCS shadowing):** While L2 is running (or between `nvmx_vmresume` and L2 execution), a second L1 vCPU writes directly to the guest-writable `nv_vvmcx` page in RAM to set `CPU_BASED_ACTIVATE_IO_BITMAP` in `CPU_BASED_VM_EXEC_CONTROL`; or
     - **Path B (with or without VMCS shadowing, if L1 can leave one bitmap NULL):** If `map_io_bitmap_all` fails on `IO_BITMAP_B` (`vvmx.c:832-833`), `iobitmap[0]` is mapped and `iobitmap[1]` is `NULL` (though `nvmx_vmresume` fails on that entry). In Path A, BOTH `iobitmap[0]` and `iobitmap[1]` are `NULL`.
  3. L2 executes an I/O port instruction (`IN`/`OUT`) -> `EXIT_REASON_IO_INSTRUCTION` -> `vmx_vmexit_handler` (`vmx.c:4308`) -> `nvmx_n2_vmexit_handler` (`vvmx.c:2519-2538`).
- **Attacker control and what goes wrong:**
  The L1 guest controls both the vVMCS page contents (directly writable in guest RAM when `!cpu_has_vmx_vmcs_shadowing`, since `get_vvmcs_virtual` reads `nv_vvmcx` directly) and L2 code executing I/O instructions.
  Compare the `EXIT_REASON_MSR_READ`/`WRITE` branch immediately above (`vvmx.c:2510-2512`), which explicitly checks `else if ( !nvmx->msrbitmap ) domain_crash(v->domain);`, with `EXIT_REASON_IO_INSTRUCTION` (`vvmx.c:2519-2538`):
  ```c
  /* vvmx.c:2519-2538 */
      case EXIT_REASON_IO_INSTRUCTION:
          ctrl = __n2_exec_control(v);
          if ( ctrl & CPU_BASED_ACTIVATE_IO_BITMAP )
          {
              unsigned long qual;
              u16 port, size;

              __vmread(EXIT_QUALIFICATION, &qual);
              port = qual >> 16;
              size = (qual & 7) + 1;
              do {
                  const u8 *bitmap = nvmx->iobitmap[port >> 15];

                  if ( bitmap[(port & 0x7fff) >> 3] & (1 << (port & 7)) )
                      nvcpu->nv_vmexit_pending = 1;
  ```
  There is **no NULL check** on `bitmap` (`nvmx->iobitmap[port >> 15]`) before dereferencing `bitmap[(port & 0x7fff) >> 3]` at line `2532`!
  Note that `_shadow_io_bitmap(v)` (`vvmx.c:553-554`, called from `nvmx_update_exec_control` at `vvmx.c:629`, outside this chunk's line range) has the exact same missing NULL check on `nvmx->iobitmap[0]` when `CPU_BASED_ACTIVATE_IO_BITMAP` is toggled in guest RAM between `nvmx_vmresume` and `virtual_vmentry`!
  Consequences:
  - **shown:** When `CPU_BASED_ACTIVATE_IO_BITMAP` is set in the guest-writable `nv_vvmcx` page while `nvmx->iobitmap[port >> 15] == NULL`, line `2532` dereferences `NULL + ((port & 0x7fff) >> 3)` (address `0x0..0xfff`) in ring 0 Xen hypervisor context, causing a Xen fatal page fault / host panic (DoS of the entire physical machine).
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` and a host without VMCS shadowing (or concurrent guest write to `nv_vvmcx`, which is only read directly by `get_vvmcs_virtual` when `!cpu_has_vmx_vmcs_shadowing`, unless L1 also uses a VMCS-shadowing-disabled path; with VMCS shadowing active, `get_vvmcs_real` reads the hardware shadow VMCS, which L1 cannot modify while running L2 unless another vCPU shares the same shadow VMCS page and executes `VMWRITE`? Wait: a second vCPU in L1 CAN `VMPTRLD` the same `gpa` and write `CPU_BASED_VM_EXEC_CONTROL` via `VMWRITE` while vCPU 0 is running L2! Because `nvmx_handle_vmptrld` does not prevent two vCPUs from mapping the same `gpa` as their vVMCS, on BOTH shadowed and non-shadowed CPUs a 2-vCPU L1 guest can mutate `CPU_BASED_VM_EXEC_CONTROL` on vCPU 1 while vCPU 0 is between `nvmx_vmresume` and L2 `EXIT_REASON_IO_INSTRUCTION`!). Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a 2-vCPU nested-virt guest, vCPU 0 performs `VMLAUNCH` with `CPU_BASED_ACTIVATE_IO_BITMAP = 0` while L2 runs an `IN`/`OUT` instruction; concurrently vCPU 1 sets `CPU_BASED_ACTIVATE_IO_BITMAP` in the shared vVMCS (via guest RAM write if `!cpu_has_vmx_vmcs_shadowing`, or via `VMPTRLD`+`VMWRITE` on vCPU 1). Xen crashes with a fatal NULL-pointer page fault at `nvmx_n2_vmexit_handler` (`vvmx.c:2532`) or `_shadow_io_bitmap` (`vvmx.c:554`).
- **Duplicate search:**
  - Upstream `git log -L 2519,2545:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): last touched by `4da2fe1923` (2019), `e1978480c7` (2013). Not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:2526-2548` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_n2_vmexit_handler` and `query "dereference IO bitmap or MSR bitmap pointer without null check on VM exit"`:
    - `nvmx_n2_vmexit_handler` (`vvmx.c:2510-2512`): `nvmx->msrbitmap` IS checked for NULL (`domain_crash`), proving Xen acknowledges the pointer can be NULL at exit time.
    - `_shadow_io_bitmap` (`vvmx.c:553-554`, chunk X44-0062): ALSO dereferences `nvmx->iobitmap[0]` without a NULL check.
    - `update_msrbitmap` (`vvmx.c:565-566`, chunk X44-0062): properly checks `!nvmx->msrbitmap`.
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: high` — Unchecked NULL pointer dereference in ring 0 Xen hypervisor causing host crash/panic (DoS) on a nested-virt domain, directly inconsistent with the adjacent `msrbitmap` NULL check 20 lines earlier.
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, which is off by default in Qubes OS and cannot be enabled by a guest.

---

## LEAD X44-0063-04 | xen/arch/x86/hvm/vmx/vvmx.c:1986 | 64-bit `vmcs_encoding` truncated to `u32` in `nvmx_handle_vmwrite` and `nvmx_handle_vmread`, bypassing I/O and MSR bitmap cache invalidation

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) executes `VMWRITE` or `VMREAD` with a 64-bit encoding register (`reg2`) having non-zero upper 32 bits (e.g., `(1ULL << 32) | IO_BITMAP_A`).
  2. `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2118` / `2122`) -> `nvmx_handle_vmread` (`vvmx.c:1943`) / `nvmx_handle_vmwrite` (`vvmx.c:1986-2005`).
- **Attacker control and what goes wrong:**
  The guest controls all 64 bits of the encoding GPR (`reg2`).
  ```c
  /* vvmx.c:1986-2005 */
      vmcs_encoding = reg_read(regs, decode.reg2);
      err = set_vvmcs_safe(v, vmcs_encoding, operand);
      if ( err != VMX_INSN_SUCCEED )
      {
          vmfail(regs, err);
          return X86EMUL_OKAY;
      }

      switch ( vmcs_encoding & ~VMCS_HIGH(0) )
      {
      case IO_BITMAP_A:
          unmap_io_bitmap(v, 0);
          break;
      case IO_BITMAP_B:
          unmap_io_bitmap(v, 1);
          break;
      case MSR_BITMAP:
          unmap_msr_bitmap(v);
          break;
      }
  ```
  And in `nvmx_handle_vmread` (`vvmx.c:1943`):
  ```c
      rc = get_vvmcs_safe(v, reg_read(regs, decode.reg2), &value);
  ```
  Per Intel SDM Vol 3C (`VMWRITE`/`VMREAD`), in 64-bit mode any non-zero bit in `63:32` of the source encoding register is an unsupported VMCS component and MUST fail with `VMFailValid(VMX_INSN_UNSUPPORTED_VMCS_COMPONENT)`.
  Instead, `set_vvmcs_safe` and `get_vvmcs_safe` take a `u32 encoding` parameter (`vvmx.h:151-155`), silently truncating `vmcs_encoding` to its low 32 bits and **succeeding** on both shadowed (`virtual_vmcs_vmwrite_safe` receives `(u32)vmcs_encoding`) and non-shadowed paths. Then `nvmx_handle_vmwrite` evaluates `switch ( vmcs_encoding & ~VMCS_HIGH(0) )` on the **untruncated 64-bit `u64 vmcs_encoding`**! Because bits `63:32` are non-zero, none of `case IO_BITMAP_A`, `case IO_BITMAP_B`, or `case MSR_BITMAP` match.
  Consequences:
  - **shown:** Updating `IO_BITMAP_A`, `IO_BITMAP_B`, or `MSR_BITMAP` via `VMWRITE` with non-zero upper 32 bits in `reg2` updates the vVMCS field while bypassing `unmap_io_bitmap`/`unmap_msr_bitmap`, so `nvmx_vmresume` continues using the stale mapped guest bitmap page instead of the newly configured GPA.
  - **shown:** Both `VMREAD` and `VMWRITE` accept invalid 64-bit encodings with non-zero upper 32 bits instead of failing with `VMX_INSN_UNSUPPORTED_VMCS_COMPONENT`.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults. Note that on a CPU with VMCS shadowing, hardware does NOT trap `VMWRITE` for `(1ULL<<32)|IO_BITMAP_A` (wait: Intel hardware checks `VMWRITE` bitmap using bits 14:0 ONLY if bits 63:15 are 0? No: per Intel SDM Vol 3C 30.3 `VMWRITE`, hardware checks if encoding >= 0x8000 -> VM exit; so `(1ULL<<32)|IO_BITMAP_A` ALWAYS causes a VM exit into `nvmx_handle_vmwrite` even with VMCS shadowing enabled!).
- **Decisive observation for a lab test:** In a 64-bit nested-virt guest, `VMLAUNCH` once with `IO_BITMAP_A = gpa1`, then `VMWRITE` encoding `(1ULL << 32) | 0x2000` with `gpa2`: `VMWRITE` reports `VMsucceed`, `VMREAD(0x2000)` returns `gpa2`, yet on subsequent `VMRESUME` L2 I/O exits still consult the bitmap at `gpa1` (and `gpa1` remains mapped/pinned in `nvmx->iobitmap[0]`).
- **Duplicate search:**
  - Upstream `git log -L 1967,2010:xen/arch/x86/hvm/vmx/vvmx.c` and `1925,1965` (HEAD `119f9b8f47`): not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:1929-2014` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmwrite`: checked `nvmx_handle_vmread` (same truncation at `1943`), `set_vvmcs_virtual`/`get_vvmcs_virtual` (parameter is `uint32_t`).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: medium` — Clean, directly demonstrable 64-bit-to-32-bit truncation mismatch causing cache invalidation bypass and wrong VMX semantics.
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-05 | xen/arch/x86/hvm/vmx/vvmx.c:1623 | Unbounded uncharged Xen heap allocation and O(N) list walk in `set_vvmcs_launched` / `vvmcs_launched`

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) loops over distinct guest RAM pages: `VMPTRLD(gpa_i)` -> `VMLAUNCH` (with a valid minimal vVMCS or even one that exits immediately) without calling `VMCLEAR`.
  2. `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2126`) -> `nvmx_handle_vmlaunch` (`vvmx.c:1738, 1751`) -> `vvmcs_launched` (`vvmx.c:1595-1613`) and `set_vvmcs_launched` (`vvmx.c:1615-1631`).
- **Attacker control and what goes wrong:**
  The guest controls how many distinct guest MFNs it passes to `VMPTRLD` + `VMLAUNCH` (up to all pages of its own RAM, and even more if it balloons pages out via `XENMEM_decrease_reservation` and repopulates new MFNs via `XENMEM_populate_physmap` — because `launched_list` entries are NEVER removed on page free or `VMXOFF`!).
  ```c
  /* vvmx.c:1615-1631 */
  static int set_vvmcs_launched(struct list_head *launched_list,
                                unsigned long vvmcs_mfn)
  {
      struct vvmcs_list *vvmcs;

      if ( vvmcs_launched(launched_list, vvmcs_mfn) )
          return 0;

      vvmcs = xzalloc(struct vvmcs_list);
      if ( !vvmcs )
          return -ENOMEM;

      vvmcs->vvmcs_mfn = vvmcs_mfn;
      list_add(&vvmcs->node, launched_list);

      return 0;
  }
  ```
  Consequences:
  - **shown:** Every unique MFN passed to `VMLAUNCH` without `VMCLEAR` allocates an uncharged `struct vvmcs_list` from the global Xen heap (`xzalloc`), with no upper bound on list length.
  - **shown:** `nvmx_handle_vmxoff` (`vvmx.c:1583-1593`) does not free `nvmx->launched_list`, and removing/repopulating guest pages does not prune stale MFNs from `launched_list`; nodes persist until `nvmx_vcpu_destroy` (`vvmx.c:167-172`).
  - **shown:** Every `VMLAUNCH`, `VMRESUME`, and `VMCLEAR` walks the entire `launched_list` linearly (`vvmcs_launched` at `1602`, `clear_vvmcs_launched` at `1639`) with no preemption.
  - **inferred:** A nested-virt guest with multiple vCPUs (or ballooning new MFNs) can exhaust Xen heap memory (affecting the host and other domains) and stall pCPUs in long unpreempted O(N) traversals. (In addition, if a previously launched MFN is freed and reallocated to the same guest, `vvmcs_launched` spuriously treats the new page as already launched.)
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a nested-virt guest, perform `VMPTRLD` + `VMLAUNCH` across `K` distinct guest pages without `VMCLEAR` (and optionally `VMXOFF` + `VMXON`): Xen's heap usage grows monotonically by `K` `vvmcs_list` allocations per vCPU (observable via `xl debug-keys h` / Xen heap stats), `VMXOFF` does not reclaim them, and `VMLAUNCH`/`VMRESUME` latency grows linearly with `K`.
- **Duplicate search:**
  - Upstream `git log -L 1595,1649:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): unchanged in logic since `806c9ba583` (2011). Not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:1599-1653` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:set_vvmcs_launched` and `query "unbounded linked list allocation per guest frame without upper bound"`: `vvmcs_launched` (`1595`) and `clear_vvmcs_launched` (`1633`) operate on the same unbounded list; no other similar unbounded per-MFN `xzalloc` list found in `vvmx.c` or `nestedsvm.c`.
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: high` — Unbounded, uncharged Xen heap allocation + unpreempted O(N) list scan controlled by a nested-virt guest (host DoS / Xen heap exhaustion).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-06 | xen/arch/x86/hvm/vmx/vvmx.c:1573 | `nvmx_handle_vmxon` calls `__vmpclear` and `__vmptrld` on current VMCS with interrupts enabled and without `vmcs_lock`

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) executes `VMXON` -> `vmx_vmexit_handler` (`vmx.c:4248` enables interrupts; `vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2102`) -> `nvmx_handle_vmxon` (`vvmx.c:1572-1577`).
- **Attacker control and what goes wrong:**
  The L1 guest triggers `nvmx_handle_vmxon` at arbitrary times (and repeatedly via `VMXON`/`VMXOFF` loops).
  ```c
  /* vvmx.c:1568-1578 */
      /*
       * `fork' the host vmcs to shadow_vmcs
       * vmcs_lock is not needed since we are on current
       */
      nvcpu->nv_n1vmcx_pa = v->arch.hvm.vmx.vmcs_pa;
      __vmpclear(v->arch.hvm.vmx.vmcs_pa);
      copy_domain_page(_mfn(PFN_DOWN(nvcpu->nv_n2vmcx_pa)),
                       _mfn(PFN_DOWN(v->arch.hvm.vmx.vmcs_pa)));
      __vmptrld(v->arch.hvm.vmx.vmcs_pa);
      v->arch.hvm.vmx.launched = 0;
      vmsucceed(regs);
  ```
  `vmx_vmexit_handler` enabled local interrupts at `vmx.c:4248`. Between `__vmpclear(vmcs_pa)` (`1573`) and `__vmptrld(vmcs_pa)` (`1576`):
  - Local IRQs are enabled, `this_cpu(current_vmcs)` STILL equals `v->arch.hvm.vmx.vmcs_pa` (not cleared to 0), and `vmx->vmcs_lock` is not held.
  - Compare with `vmx_load_vmcs` (`vmcs.c:659-672`, uses `local_irq_save`) and `vmx_vmcs_switch` (`vmcs.c:1014-1031`, holds `vmcs_lock`).
  - Furthermore, if a remote CPU invokes `vmx_vmcs_try_enter(v)` -> `vcpu_pause(v)` (waiting for `v` to deschedule, so not concurrent with running `v`) vs. an IPI `__vmx_clear_vmcs` (e.g., CPU down or remote `vmx_clear_vmcs`) or an interrupt handler inspecting VMCS state while `current_vmcs != 0`, the hardware current-VMCS pointer is actually `INVALID` (`~0ULL`) during lines `1573-1576` while software believes `this_cpu(current_vmcs) == vmcs_pa`. If an interrupt runs a path assuming `vmcs_pa` is loaded (or a debug/perf/NMI/IPI handler touches VMCS or `vmx_vmcs_reload` skips reload because `current_vmcs == vmcs_pa`), any `__vmread`/`__vmwrite` executes `BUG()` (`vmx.h:340, 355`).
  - Also, `v->arch.hvm.vmx.launched = 0` is written *after* `__vmptrld`, whereas `__vmpclear` cleared the hardware launch state at line `1573`.
  Consequences:
  - **shown:** Hardware has no current VMCS loaded during `copy_domain_page` (`vvmx.c:1573-1576`) while interrupts are enabled and `this_cpu(current_vmcs)` still claims `vmcs_pa` is loaded.
  - **inferred:** Race with an interrupt/IPI arriving in that window can cause `VMREAD`/`VMWRITE` VMfailInvalid (`BUG()`) or inconsistent `active_cpu`/`launched` state.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` and a concurrent interrupt/IPI during the short `copy_domain_page` window. Not met under Qubes defaults.
- **Decisive observation for a lab test:** Inspect interrupt state (`local_irq_is_enabled()`) and `this_cpu(current_vmcs)` across `vvmx.c:1573-1576`; confirm that `__vmpclear` leaves hardware current-VMCS invalid while IRQs remain enabled and `current_vmcs` is non-zero.
- **Duplicate search:**
  - Upstream `git log -L 1565,1581:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): unchanged since 2011. Not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:1572-1581` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmxon` and `query "vmpclear and vmptrld on current vcpu VMCS without vmcs_lock"`: checked `vmx_vmcs_switch` (`vmcs.c:1011`, takes `vmcs_lock`), `vmx_load_vmcs` (`vmcs.c:655`, uses `local_irq_save`), and `virtual_vmcs_enter`/`exit` (`vmcs.c:1034-1046`, also lacks `local_irq_save` around swapping current VMCS to shadow VMCS while interrupts are enabled — outside this chunk).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: medium` — Missing interrupt-disable around clearing/reloading the active hardware VMCS while `this_cpu(current_vmcs)` remains set (narrow race window).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-07 | xen/arch/x86/hvm/vmx/vvmx.c:1751 | `nvmx_handle_vmlaunch` leaves `nv_vmentry_pending = 1` when `set_vvmcs_launched` fails with `-ENOMEM`

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) executes `VMLAUNCH` -> `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2126`) -> `nvmx_handle_vmlaunch` (`vvmx.c:1746-1755`).
- **Attacker control and what goes wrong:**
  `nvmx_handle_vmlaunch` calls `nvmx_vmresume(v)` first (which sets `nvcpu->nv_vmentry_pending = 1` at `vvmx.c:1673`), and only afterwards calls `set_vvmcs_launched`:
  ```c
  /* vvmx.c:1745-1756 */
      else {
          rc = nvmx_vmresume(v);
          if ( rc )
              vmfail_valid(regs, rc);
          else
          {
              if ( set_vvmcs_launched(&nvmx->launched_list,
                                      PFN_DOWN(v->arch.hvm.vmx.vmcs_shadow_maddr)) < 0 )
                  return X86EMUL_UNHANDLEABLE;
          }
          rc = X86EMUL_OKAY;
      }
  ```
  If `set_vvmcs_launched` fails with `-ENOMEM` (for example under Xen heap pressure, which the same guest can provoke via X44-0063-05):
  - `nvmx_handle_vmlaunch` returns `X86EMUL_UNHANDLEABLE` without clearing `nvcpu->nv_vmentry_pending`.
  - In `vmx_vmexit_handler` (`vmx.c:4670`), `nvmx_handle_vmx_insn(...) == X86EMUL_OKAY` is false, so `update_guest_eip()` is skipped and `vmx_vmexit_handler` returns normally to `.Lvmx_do_vmentry` (`entry.S:86`), which immediately calls `nvmx_switch_guest()`.
  - `nvmx_switch_guest()` (`vvmx.c:1523-1524`) sees `!nestedhvm_vcpu_in_guestmode(v) && nvcpu->nv_vmentry_pending` and executes `virtual_vmentry(regs)` anyway!
  Consequences:
  - **shown:** On `-ENOMEM`, Xen enters L2 anyway without recording the vVMCS in `launched_list` and without advancing L1's RIP past `VMLAUNCH`, corrupting nested launch-state tracking (`VMLAUNCH` will appear non-launched again after VM exit, and `VMRESUME` will fail with `VMRESUME_NONLAUNCHED_VMCS`).
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` and `xzalloc(struct vvmcs_list)` failure (`-ENOMEM`). Not met under Qubes defaults.
- **Decisive observation for a lab test:** Inject an allocation failure in `set_vvmcs_launched`: observe `nvmx_switch_guest` still calling `virtual_vmentry(regs)` despite `nvmx_handle_vmlaunch` returning `X86EMUL_UNHANDLEABLE`, leaving the vVMCS absent from `launched_list`.
- **Duplicate search:**
  - Upstream `git log -L 1740,1758:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): last touched by `5dbbaa0fe1` (2018). Not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:1744-1762` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmlaunch`: checked `nvmx_handle_vmresume` (`1681-1715`, does not allocate) and `nsvm_vcpu_vmrun` (`nestedsvm.c:659`, no equivalent allocation after setting pending flag).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: low` — Broken error path under `-ENOMEM` causing inconsistent L1/L2 guest state (no host corruption or crash).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt` and Xen heap exhaustion.

---

## LEAD X44-0063-08 | xen/arch/x86/hvm/vmx/vvmx.c:2480 | Unreachable `case VMX_EXIT_REASONS_FAILED_VMENTRY` in `nvmx_n2_vmexit_handler` crashes L1 domain on any failed L2 vmentry

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) enters L2 with an invalid L2 guest state (e.g., invalid segment attributes, invalid CR0/CR4 combination, or invalid guest activity state) -> hardware vmentry fails with `VM_EXIT_REASON = VMX_EXIT_REASONS_FAILED_VMENTRY | EXIT_REASON_INVALID_GUEST_STATE` (`0x80000021`).
  2. `vmx_vmexit_handler` (`vmx.c:4308`) -> `nvmx_n2_vmexit_handler(regs, exit_reason)` (`vvmx.c:2430, 2480, 2760-2764`).
- **Attacker control and what goes wrong:**
  In `nvmx_n2_vmexit_handler`:
  ```c
  /* vvmx.c:2442, 2480-2501, 2760-2765 */
      switch (exit_reason) {
      ...
      case VMX_EXIT_REASONS_FAILED_VMENTRY:
      case EXIT_REASON_TRIPLE_FAULT:
      ...
          /* inject to L1 */
          nvcpu->nv_vmexit_pending = 1;
          break;
      ...
      default:
          gprintk(XENLOG_ERR, "Unhandled nested vmexit: reason %u\n",
                  exit_reason);
          domain_crash(v->domain);
          break;
      }
  ```
  `VMX_EXIT_REASONS_FAILED_VMENTRY` is `(1u << 31)` (`0x80000000`, `vmx.h:140`). Hardware always sets bit 31 **together with** a non-zero basic exit reason in bits `15:0` (`EXIT_REASON_INVALID_GUEST_STATE = 33` -> `0x80000021`, `EXIT_REASON_MSR_LOADING = 34` -> `0x80000022`, `EXIT_REASON_MCE_DURING_VMENTRY = 41` -> `0x80000029`). Thus `exit_reason == VMX_EXIT_REASONS_FAILED_VMENTRY` is **never true** — the `case` at line `2480` is dead code!
  Compare `vmx_vmexit_handler` (`vmx.c:4312`), which correctly tests `if ( unlikely(exit_reason & VMX_EXIT_REASONS_FAILED_VMENTRY) )`.
  Additionally, several other valid L2 exit reasons enabled by L0 (e.g., `EXIT_REASON_PML_FULL`, `EXIT_REASON_VMFUNC`, `EXIT_REASON_XSAVES`, `EXIT_REASON_XRSTORS`, `EXIT_REASON_INVPCID`, `EXIT_REASON_APIC_WRITE`, `EXIT_REASON_EOI_INDUCED`) are absent from `nvmx_n2_vmexit_handler` and fall into `default: domain_crash(v->domain)`.
  Consequences:
  - **shown:** Any failed L2 vmentry (e.g., invalid guest state in vmcs12) misses `case VMX_EXIT_REASONS_FAILED_VMENTRY`, hits `default:` (`vvmx.c:2760-2763`), logs `"Unhandled nested vmexit: reason 2147483681"`, and calls `domain_crash(v->domain)` (destroying L1 instead of injecting the failed vmentry exit to L1). Also, if `EXIT_REASON_PML_FULL` triggers during live migration / log-dirty while L2 is running, L0 crashes the L1 domain.
  - Note: crashes only the guest's own domain (not the host), except that an unprivileged L2 guest inside a nested-virt L1 VM can crash its L1 hypervisor if L1 does not fully sanitize vmcs12 or if L0 enables PML/XSAVES/INVPCID.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a nested-virt guest, `VMLAUNCH` an L2 vVMCS with an invalid `GUEST_CR0` or `GUEST_ACTIVITY_STATE = 1`: Xen prints `Unhandled nested vmexit: reason 2147483681` (`0x80000021`) and destroys the L1 domain instead of delivering VM-entry failure to L1.
- **Duplicate search:**
  - Upstream `git log -L 2475,2502:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): still has `case VMX_EXIT_REASONS_FAILED_VMENTRY:`. (Upstream commit `755c9fbbfe` added `SEAMCALL`/`TDCALL` to this list, leaving `VMX_EXIT_REASONS_FAILED_VMENTRY` broken.)
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:2487` in `r43`).
- **Variants (`xenidx.py`):**
  - `query "switch on VMX exit reason comparing against failed vmentry bitmask"`: checked `vmx_vmexit_handler` (`vmx.c:4312`, correctly uses bitwise `&`) and `vmx_failed_vmentry` (`vmx.c:3964`, casts to `uint16_t`). Only `nvmx_n2_vmexit_handler:2480` switches on the bitmask as a case label.
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: medium` — Clear dead-code bug (`case` on bitmask instead of bitwise test) causing L1 domain crash on failed L2 vmentry (self-DoS / L2-to-L1 DoS, no host crash).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-09 | xen/arch/x86/hvm/vmx/vvmx.c:1845 | `nvmx_handle_vmptrst` and `nvmx_handle_vmread` use address-size (`decode.len`) instead of architectural operand size, truncating memory writes (and `VMPTRST` unnecessarily reads destination)

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) executes `VMPTRST` or `VMREAD` with a memory destination operand using a 16-bit or 32-bit address size (e.g., `0x67` address-size override prefix in 64-bit mode, or 32-bit/16-bit protected mode).
  2. `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2114` / `2118`) -> `nvmx_handle_vmptrst` (`vvmx.c:1845-1855`) / `nvmx_handle_vmread` (`vvmx.c:1933, 1952`).
- **Attacker control and what goes wrong:**
  `decode_vmx_inst` (`vvmx.c:435, 459`) computes `decode->len = 1 << (info.fields.addr_size + 1)` (2 for 16-bit address size, 4 for 32-bit, 8 for 64-bit).
  ```c
  /* vvmx.c:1845-1855 */
      rc = decode_vmx_inst(regs, &decode, &gpa);
      if ( rc != X86EMUL_OKAY )
          return rc;

      gpa = nvcpu->nv_vvmcxaddr;

      rc = hvm_copy_to_guest_linear(decode.mem, &gpa, decode.len, 0, &pfinfo);
  ```
  ```c
  /* vvmx.c:1951-1956 */
      case VMX_INST_MEMREG_TYPE_MEMORY:
          rc = hvm_copy_to_guest_linear(decode.mem, &value, decode.len, 0, &pfinfo);
  ```
  Per Intel SDM Vol 3C:
  - `VMPTRST m64` ALWAYS stores a 64-bit (8-byte) VMCS pointer regardless of address-size override or 32-bit vs 64-bit mode, and it is a write-only destination operand (must NOT read the destination memory first). Passing `&gpa` to `decode_vmx_inst` forces a guest read of the destination before writing (triggering read faults or MMIO read side effects on a store-only instruction) and then stores only `decode.len` (2 or 4) bytes instead of 8 bytes!
  - `VMREAD r/m64, r64` (64-bit mode) ALWAYS writes 8 bytes regardless of `0x67` address-size override, and `VMREAD r/m32, r32` (32-bit mode) ALWAYS writes 4 bytes regardless of `0x67` address-size override. Using `decode.len` writes only 4 bytes in 64-bit mode with `0x67` prefix (or 2 bytes in 32-bit mode with `0x67` prefix), silently truncating the stored value.
  - Note: on real Intel hardware, `VMPTRST` rejects ModRM.mod==11 with `#UD` before VM exit, so `decode.type` is always `VMX_INST_MEMREG_TYPE_MEMORY` for `VMPTRST` (preventing uninitialized `decode.mem`/`decode.len` stack read in `nvmx_handle_vmptrst`).
  Consequences:
  - **shown:** `VMPTRST` in 32-bit mode or 64-bit mode with `0x67` prefix writes only 2 or 4 bytes instead of 8 bytes (corrupting the upper bytes of the guest's stored VMCS pointer) and performs an extraneous guest memory read of the destination.
  - **shown:** `VMREAD` to memory with `0x67` prefix writes only 2 or 4 bytes instead of the architectural operand size (4 or 8 bytes).
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a 64-bit nested-virt guest, fill an 8-byte buffer with `0xAAAAAAAAAAAAAAAA` and execute `0x67`-prefixed `VMPTRST [eax]` when `nv_vvmcxaddr == 0x100000000ULL`: only the low 4 bytes are overwritten with `0`, leaving the upper 4 bytes as `0xAAAAAAAA` instead of `1`.
- **Duplicate search:**
  - Upstream `git log -L 1836,1859:xen/arch/x86/hvm/vmx/vvmx.c` and `1925,1965` (HEAD `119f9b8f47`): not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:1840-1863` and `1929-1969` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_vmptrst`: same `decode_vmx_inst` `addr_size`-as-operand-size bug affects `VMXON` (`1541`), `VMPTRLD` (`1768`), `VMCLEAR` (`1871`), `VMWRITE` (`1976`, X44-0063-02), `INVEPT` (`2018`, X44-0063-10), and `INVVPID` (`2046`). In `VMXON`/`VMPTRLD`/`VMCLEAR`, `gpa` is initialized to 0 so `0x67` silently truncates 64-bit physical addresses > 4 GiB to 32 bits!
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: medium` — Clear architectural emulation defect affecting every memory-operand VMX instruction with address-size override or 32-bit mode (guest data corruption; security-critical manifestation in `VMWRITE` is separately tracked as X44-0063-02).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-10 | xen/arch/x86/hvm/vmx/vvmx.c:2030 | `nvmx_handle_invept` issues host-wide `__invept(INVEPT_ALL_CONTEXT, 0)` on guest `INVEPT`, leaves `eptp` uninitialized on short `addr_size`, and skips 128-bit descriptor validation

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled) executes `INVEPT` -> `vmx_vmexit_handler` (`vmx.c:4670`) -> `nvmx_handle_vmx_insn` (`vvmx.c:2134`) -> `nvmx_handle_invept` (`vvmx.c:2012-2038`).
- **Attacker control and what goes wrong:**
  The guest controls `reg2` (INVEPT type) and the memory descriptor operand.
  ```c
  /* vvmx.c:2012-2038 */
  static int nvmx_handle_invept(struct cpu_user_regs *regs)
  {
      struct vmx_inst_decoded decode;
      unsigned long eptp;
      int ret;

      if ( (ret = decode_vmx_inst(regs, &decode, &eptp)) != X86EMUL_OKAY )
          return ret;

      switch ( reg_read(regs, decode.reg2) )
      {
      case INVEPT_SINGLE_CONTEXT:
      {
          np2m_flush_base(current, eptp);
          break;
      }
      case INVEPT_ALL_CONTEXT:
          p2m_flush_nestedp2m(current->domain);
          __invept(INVEPT_ALL_CONTEXT, 0);
          break;
      default:
          vmfail(regs, VMX_INSN_INVEPT_INVVPID_INVALID_OP);
          return X86EMUL_OKAY;
      }
      vmsucceed(regs);
      return X86EMUL_OKAY;
  }
  ```
  Consequences:
  - **shown:** On `INVEPT_ALL_CONTEXT`, line `2030` executes hardware `__invept(INVEPT_ALL_CONTEXT, 0)` directly on the physical CPU, invalidating EPT-derived translations for **all domains** on that pCPU (unnecessary cross-domain TLB thrashing, since `p2m_flush_nestedp2m(current->domain)` already invalidates the calling domain's nested P2Ms; note `__invept` also executes `BUG()` on VMfail at `vmx.h:422`, though `vmcs.c:399` enforces `VMX_EPT_INVEPT_ALL_CONTEXT` whenever EPT is enabled).
  - **shown:** `unsigned long eptp;` is uninitialized (line `2015`); with a `0x67` prefix or 32-bit mode, `decode_vmx_inst` reads only 2 or 4 bytes into `eptp`, passing uninitialized upper 32-48 stack bits to `np2m_flush_base(current, eptp)` (causing `INVEPT_SINGLE_CONTEXT` to silently fail to match `p2m->np2m_base`, leaving stale L2 EPT translations cached!).
  - **shown:** `decode_vmx_inst` reads only `addr_size` (2/4/8) bytes rather than the 16-byte architectural INVEPT descriptor (missing the second qword canonical/page-fault checks and missing reserved-bit validation).
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a 64-bit nested-virt guest, execute `0x67`-prefixed `INVEPT` with `INVEPT_SINGLE_CONTEXT` on a valid EPTP: `np2m_flush_base` receives garbage upper 32 bits and fails to flush the nested P2M; or execute `INVEPT_ALL_CONTEXT` in a loop and observe host-wide EPT TLB invalidation on the pCPU.
- **Duplicate search:**
  - Upstream `git log -L 2012,2038:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): unchanged since 2018 (`2593a14e20`). Not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:2016-2042` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_invept`: checked `nvmx_handle_invvpid` (`2040-2064`), which also leaves `vpid` uninitialized (unused) and reads only `addr_size` bytes instead of a 16-byte descriptor, and in `r44` lacked `INVVPID_SINGLE_CONTEXT_RETAINING_GLOBAL` (already fixed upstream in `b7e310c4d9`).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: low` — Cross-domain EPT TLB thrashing on `INVEPT_ALL_CONTEXT` plus missed nested EPT flush on `0x67`-prefixed `INVEPT_SINGLE_CONTEXT` (no memory corruption or host crash since EPT requires `INVEPT_ALL_CONTEXT`).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-11 | xen/arch/x86/hvm/vmx/vvmx.c:2738 | `nvmx_n2_vmexit_handler` corrupts upper bits `63:4` of `GUEST_CR0` on L2 `LMSW` and unconditionally applies `TSC_OFFSET` on L2 `RDTSC`/`RDTSCP`

- **Entry point and call chain:**
  1. L2 guest (under a nested-virt L1 domain) executes `LMSW` (while L0 traps CR0 and L1 does not intercept the modified bits in `CR0_GUEST_HOST_MASK`) or executes `RDTSC`/`RDTSCP` (while L0 intercepts RDTSC and L1 sets `CPU_BASED_RDTSC_EXITING == 0` and `CPU_BASED_USE_TSC_OFFSETING == 0`).
  2. `vmx_vmexit_handler` (`vmx.c:4308`) -> `nvmx_n2_vmexit_handler` (`vvmx.c:2723-2741` for `LMSW`; `vvmx.c:2578-2596` for `RDTSC`/`RDTSCP`).
- **Attacker control and what goes wrong:**
  1. **LMSW upper-bit wipe (`vvmx.c:2723-2741`):**
  ```c
              case VMX_CR_ACCESS_TYPE_LMSW:
              {
                  u64 cr0_gh_mask = get_vvmcs(v, CR0_GUEST_HOST_MASK);

                  __vmread(CR0_READ_SHADOW, &old_val);
                  old_val &= X86_CR0_PE|X86_CR0_MP|X86_CR0_EM|X86_CR0_TS;
                  val = qual.lmsw_data &
                        (X86_CR0_PE|X86_CR0_MP|X86_CR0_EM|X86_CR0_TS);
                  changed_bits = old_val ^ val;
                  if ( changed_bits & cr0_gh_mask )
                      nvcpu->nv_vmexit_pending = 1;
                  else
                  {
                      u64 guest_cr0 = get_vvmcs(v, GUEST_CR0);

                      set_vvmcs(v, GUEST_CR0, (guest_cr0 & cr0_gh_mask) | (val & ~cr0_gh_mask));
                  }
                  break;
              }
  ```
  `LMSW` architecturally modifies **only** `CR0[3:0]` (`PE`, `MP`, `EM`, `TS`, and cannot clear `PE`). Line `2738` masks `guest_cr0` with `cr0_gh_mask` instead of `(cr0_gh_mask | ~0xfULL)`, zeroing every bit in `GUEST_CR0[63:4]` (such as `CR0.PG`, `CR0.WP`, `CR0.NE`, `CR0.ET`) that L1 did not set in `CR0_GUEST_HOST_MASK`! (In addition, it permits clearing `CR0.PE` via `LMSW`, which x86 forbids.)
  2. **Unconditional `TSC_OFFSET` on `RDTSC`/`RDTSCP` (`vvmx.c:2578-2596`):**
  ```c
      case EXIT_REASON_RDTSC:
      case EXIT_REASON_RDTSCP:
          ctrl = __n2_exec_control(v);
          if ( ctrl & CPU_BASED_RDTSC_EXITING )
              nvcpu->nv_vmexit_pending = 1;
          else
          {
              msr_split(regs, hvm_get_guest_tsc(v) + get_vvmcs(v, TSC_OFFSET));
              if ( exit_reason == EXIT_REASON_RDTSCP )
                  regs->rcx = v->arch.msrs->tsc_aux;
              update_guest_eip();

              return 1;
          }
          break;
  ```
  Line `2589` calls `get_vvmcs(v, TSC_OFFSET)` directly instead of `nvmx_get_tsc_offset(v)` (`vvmx.c:854-863`), which checks `CPU_BASED_USE_TSC_OFFSETING`. When L1 does not set `CPU_BASED_USE_TSC_OFFSETING`, `TSC_OFFSET` is added anyway (producing wrong L2 TSC values). Also, for `EXIT_REASON_EXCEPTION_NMI` (`vvmx.c:2463-2469`), only `X86_ET_HW_EXC` is tested (ignoring `X86_ET_SW_EXC`/`X86_ET_PRIV_SW_EXC` for `#BP`/`#OF` when `EXCEPTION_BITMAP` intercepts them) and `PAGE_FAULT_ERROR_CODE_MASK`/`MATCH` are not checked for `#PF`.
  Consequences:
  - **shown:** An L2 `LMSW` instruction that does not trigger an L1 VM exit zeroes unmasked bits `63:4` (including `WP`/`PG`) in `vVMCS.GUEST_CR0`.
  - **shown:** An L2 `RDTSC`/`RDTSCP` intercepted by L0 adds `vVMCS.TSC_OFFSET` even when `CPU_BASED_USE_TSC_OFFSETING` is 0.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt`. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a nested-virt L2 guest with `CR0.WP=1`, `CR0_GUEST_HOST_MASK` leaving `CR0.WP` unmasked, execute `LMSW` without changing masked bits and read `GUEST_CR0` after VM exit: `CR0.WP` (and other unmasked bits above bit 3) are cleared to 0.
- **Duplicate search:**
  - Upstream `git log -L 2723,2742:xen/arch/x86/hvm/vmx/vvmx.c` and `2578,2596` (HEAD `119f9b8f47`): not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:2730-2748` and `2585-2603` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_n2_vmexit_handler`: checked `MOV_TO_CR` (`2667-2706`, modifies full register so mask is correct) and `CLTS` (`2708-2721`, clears only `X86_CR0_TS`, correct).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: low` — Functional nested-VMX emulation bugs affecting only L1/L2 state (no host impact).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-12 | xen/arch/x86/hvm/vmx/vvmx.c:2214 | `nvmx_msr_read_intercept` leaks unmasked host `MSR_IA32_VMX_BASIC[63:32]` and `MSR_IA32_VMX_MISC` capability bits to L1 guests

- **Entry point and call chain:**
  1. L1 HVM/PVH guest (with `nested_virt` enabled and `d->arch.cpuid->basic.vmx` set) executes `RDMSR` for `MSR_IA32_VMX_BASIC` (`0x480`), `MSR_IA32_VMX_MISC` (`0x485`), or `MSR_IA32_VMX_VMFUNC` (`0x491`).
  2. `vmx_vmexit_handler` (`vmx.c:4628`) -> `hvm_msr_read_intercept` -> `vmx_msr_read_intercept` (`vmx.c:3498`) -> `nvmx_msr_read_intercept` (`vvmx.c:2161-2335`).
- **Attacker control and what goes wrong:**
  ```c
  /* vvmx.c:2203-2226 */
      rdmsrl(msr, host_data);

      switch (msr) {
      case MSR_IA32_VMX_BASIC:
      {
          const struct vmcs_struct *vmcs =
              map_domain_page(_mfn(PFN_DOWN(v->arch.hvm.vmx.vmcs_pa)));

          data = (host_data & (~0ul << 32)) |
                 (vmcs->revision_id & 0x7fffffff);
          unmap_domain_page(vmcs);

          if ( !cpu_has_vmx_vmcs_shadowing )
          {
              /* Report vmcs_region_size as 4096 */
              data &= ~VMX_BASIC_VMCS_SIZE_MASK;
              data |= 1ULL << 44;
          }

          break;
      }
      ...
      /* vvmx.c:2321-2324 */
      case MSR_IA32_VMX_MISC:
          /* Do not support CR3-targets or activity states. */
          data = host_data & ~(VMX_MISC_CR3_TARGET | VMX_MISC_ACTIVITY_MASK);
          break;
  ```
  Consequences:
  - **shown:** `MSR_IA32_VMX_BASIC` exposes raw host bits `63:32` directly (including dual-monitor SMM bit 49, INS/OUTS reporting bit 54, VM-entry exception-without-error-code bit 56, and raw host VMCS size/memory type) rather than an allowlist of virtualized capabilities.
  - **shown:** `MSR_IA32_VMX_MISC` exposes raw host bits except CR3-target count and activity states (leaking host Intel PT-in-VMX bit 14, SMM/SMBASE bit 15, preemption timer rate, MSR-store count, and processor-specific reserved bits).
  - **shown:** `MSR_IA32_VMX_VMFUNC` (`0x491`) passes the first switch (`2197-2200`) and executes a host `rdmsrl(0x491, host_data)` (`2203`) before falling into `default: r = 0` (`2328-2330`), performing an unnecessary host MSR read (minor).
  - Note: Under Qubes defaults (`!nestedhvm_enabled(d)`), line `2169` returns `0` (`#GP`) before any `rdmsrl`, so default qubes cannot trigger this.
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` and `d->arch.cpuid->basic.vmx == 1`. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a nested-virt guest, `RDMSR 0x480` and `RDMSR 0x485` return host-raw capability bits (e.g., dual-monitor SMM, Intel PT-in-VMX) that Xen's nested VMX does not emulate.
- **Duplicate search:**
  - Upstream `git log -L 2208,2335:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): `3643bb53a0` masked `VMX_MISC_ACTIVITY_MASK`, remaining raw host bits still exposed.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:2205-2337` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_msr_read_intercept`: checked `vmx_msr_read_intercept` (`vmx.c:3497-3500`, properly forwards to `nvmx_msr_read_intercept` and injects `#GP` on 0 return).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: low` — Minor host-hardware capability fingerprinting and unemulated feature advertisement to nested-virt L1 guests.
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.

---

## LEAD X44-0063-13 | xen/arch/x86/hvm/vmx/vvmx.c:2355 | `nvmx_hap_walk_L1_p2m` reads active VMCS `EXIT_QUALIFICATION` and mutates `nvmx->ept` unconditionally when called from `paging_gva_to_gfn`

- **Entry point and call chain:**
  1. Any path calling `paging_gva_to_gfn(v, va, pfec)` (`xen/arch/x86/mm/p2m.c:1632-1663`) while target vCPU `v` is in L2 with nested EPT (`nestedhvm_is_n2(v)`): e.g., HVM instruction emulation / guest linear copy on `v == current` during a non-EPT VM exit, or a toolstack/dm_op/foreign-vCPU GVA lookup on `v != current`.
  2. `paging_gva_to_gfn` (`p2m.c:1662`) -> `nhvm_hap_walk_L1_p2m` -> `nvmx_hap_walk_L1_p2m` (`vvmx.c:2341-2382`).
- **Attacker control and what goes wrong:**
  ```c
  /* vvmx.c:2353-2379 */
      vmx_vmcs_enter(v);

      __vmread(EXIT_QUALIFICATION, &exit_qual);
      rc = nept_translate_l2ga(v, L2_gpa, page_order, rwx_rights, &gfn, p2m_acc,
                               &exit_qual, &exit_reason);
      switch ( rc )
      {
      case EPT_TRANSLATE_SUCCEED:
          *L1_gpa = (gfn << PAGE_SHIFT) + (L2_gpa & ~PAGE_MASK);
          rc = NESTEDHVM_PAGEFAULT_DONE;
          break;
      case EPT_TRANSLATE_VIOLATION:
      case EPT_TRANSLATE_MISCONFIG:
          rc = NESTEDHVM_PAGEFAULT_INJECT;
          nvmx->ept.exit_reason = exit_reason;
          nvmx->ept.exit_qual = exit_qual;
          break;
  ```
  `nvmx_hap_walk_L1_p2m` assumes it is always executing in the middle of an EPT violation exit (`nestedhvm_hap_nested_page_fault`):
  - When called from `paging_gva_to_gfn` during a non-EPT VM exit (e.g., emulated MMIO/PIO/instruction fetch in L2), `EXIT_QUALIFICATION` in the VMCS is the qualification of that *other* exit (e.g., I/O or CR access qualification), not an EPT violation qualification; `nept_translate_l2ga` mixes those stale bits (`*exit_qual & 0xffffffc0`) into `nvmx->ept.exit_qual` and overwrites `nvmx->ept.exit_reason` and `nvmx->ept.exit_qual` on `v` even though `paging_gva_to_gfn` does NOT inject a nested EPT exit (it only returns `INVALID_GFN` at `p2m.c:1666`).
  - When called on a foreign vCPU (`v != current`), `vmx_vmcs_enter(v)` calls `vcpu_pause(v)` (`vmcs.c:866`), which can sleep/spin waiting for `v` to deschedule and overwrites `v`'s `nvmx->ept` fields.
  Consequences:
  - **shown:** `paging_gva_to_gfn` failure on an L2 GVA silently clobbers `nvmx->ept.exit_reason` and `nvmx->ept.exit_qual` with mixed non-EPT `EXIT_QUALIFICATION` bits.
  - **inferred:** Could corrupt nested EPT exit reporting if an L2 exit later reads `nvmx->ept` (or stall/deadlock if `paging_gva_to_gfn` is ever invoked on a foreign nested-virt vCPU while holding a spinlock, though callers normally pass `current` or paused vCPUs).
- **Preconditions under Qubes defaults:** Requires `XEN_DOMCTL_CDF_nested_virt` and L2 running with nested EPT. Not met under Qubes defaults.
- **Decisive observation for a lab test:** In a nested-virt L2 guest with EPT enabled, trigger an instruction emulation GVA lookup (`paging_gva_to_gfn`) targeting an unmapped L2 GPA: observe `nvmx->ept.exit_reason`/`exit_qual` being overwritten with `EXIT_REASON_EPT_VIOLATION` and non-EPT `EXIT_QUALIFICATION` upper bits without any nested EPT exit being injected.
- **Duplicate search:**
  - Upstream `git log -L 2341,2382:xen/arch/x86/hvm/vmx/vvmx.c` (HEAD `119f9b8f47`): unchanged in logic since `bab2bd8e22` (2012). Not fixed upstream.
  - `xsa-history.tsv` and tracker grep: no existing XSA or tracker entry.
- **Other tree (`r43`):** Same code (`vvmx.c:2343-2384` in `r43`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/hvm/vmx/vvmx.c:nvmx_hap_walk_L1_p2m`: checked `nsvm_hap_walk_L1_p2m` (`nestedsvm.c:1119-1142`), which is pure (does not touch VMCB `exitinfo` or mutate nested SVM state on `paging_gva_to_gfn`).
- **Optional features/modes:** `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled`), Qubes default: `false` (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change (`hvm.c:4166`).
- **Ratings:**
  - `defect: low` — State clobbering of `nvmx->ept` during `paging_gva_to_gfn` lookups in nested EPT mode (no direct host corruption).
  - `trigger under Qubes defaults: low` — Requires `XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS.
