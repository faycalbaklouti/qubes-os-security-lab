# Findings for Chunk X44-0007 (`xen/arch/x86/hvm/hypercall.c:1-228`, tree `r44`)

## LEAD X44-0007-01 | xen/arch/x86/hvm/hypercall.c:26 | hvm_memory_op allows unprivileged 64-bit HVM/PVH guests to call XENMEM_machphys_mfn_list and read host M2P MFNs

- **Path from attacker to line:**
  1. Unprivileged 64-bit HVM or PVH guest kernel (CPL 0) executes `VMCALL` / `VMMCALL` with `rax = __HYPERVISOR_memory_op` (12), `rdi = XENMEM_machphys_mfn_list` (5), `rsi = <guest pointer to struct xen_machphys_mfn_list>`.
  2. VM exit handler dispatches to `hvm_hypercall()`: `xen/arch/x86/hvm/vmx/vmx.c:4613` (`vmx_vmexit_handler`) or `xen/arch/x86/hvm/svm/svm.c:2919` (`svm_vmexit_handler`).
  3. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:158-164`) sees `mode == X86_MODE_64BIT` (leaving `curr->hcall_compat == false`) and calls `call_handlers_hvm64(eax, ...)` -> `hvm_memory_op(cmd, arg)` (generated from `xen/include/hypercall-defs.c:244`).
  4. `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:26-33`) filters only `XENMEM_machphys_mapping` and forwards `XENMEM_machphys_mfn_list` to `do_memory_op(cmd, arg)`.
  5. `do_memory_op()` (`xen/common/memory.c:2029-2031`) falls into `default:` -> `arch_memory_op(cmd, arg)` (`xen/arch/x86/mm.c:4976-4977`) -> `subarch_memory_op(cmd, arg)` (`xen/arch/x86/x86_64/mm.c:949-987`).

- **What the attacker controls and what goes wrong:**
  `hvm_memory_op()` uses a single-entry denylist instead of blocking all PV/toolstack-only M2P memory operations:
  ```c
  /* xen/arch/x86/hvm/hypercall.c:22-38 */
  long hvm_memory_op(unsigned long cmd, XEN_GUEST_HANDLE_PARAM(void) arg)
  {
      long rc;

      switch ( cmd & MEMOP_CMD_MASK )
      {
      case XENMEM_machphys_mapping:
          return -ENOSYS;
      }

      if ( !current->hcall_compat )
          rc = do_memory_op(cmd, arg);
      else
          rc = compat_memory_op(cmd, arg);

      return rc;
  }
  ```
  In `subarch_memory_op()` (`xen/arch/x86/x86_64/mm.c:949-987`), `case XENMEM_machphys_mfn_list:` performs no XSM check, no `is_control_domain()` / `is_hardware_domain()` check, and no `is_pv_domain()` check:
  ```c
  /* xen/arch/x86/x86_64/mm.c:949-987 */
      case XENMEM_machphys_mfn_list:
          if ( copy_from_guest(&xmml, arg, 1) )
              return -EFAULT;

          BUILD_BUG_ON(RDWR_MPT_VIRT_START & ((1UL << L3_PAGETABLE_SHIFT) - 1));
          BUILD_BUG_ON(RDWR_MPT_VIRT_END   & ((1UL << L3_PAGETABLE_SHIFT) - 1));
          for ( i = 0, v = RDWR_MPT_VIRT_START, last_mfn = 0;
                (i != xmml.max_extents) &&
                (v < (unsigned long)(machine_to_phys_mapping + max_page));
                i++, v += 1UL << L2_PAGETABLE_SHIFT )
          {
              l3e = l3e_from_l4e(idle_pg_table[l4_table_offset(v)],
                                 l3_table_offset(v));
              if ( !(l3e_get_flags(l3e) & _PAGE_PRESENT) )
                  mfn = last_mfn;
              else if ( !(l3e_get_flags(l3e) & _PAGE_PSE) )
              {
                  l2e = l2e_from_l3e(l3e, l2_table_offset(v));
                  if ( l2e_get_flags(l2e) & _PAGE_PRESENT )
                      mfn = l2e_get_pfn(l2e);
                  else
                      mfn = last_mfn;
              }
              else
              {
                  mfn = l3e_get_pfn(l3e)
                      + (l2_table_offset(v) << PAGETABLE_ORDER);
              }
              ASSERT(mfn);
              if ( copy_to_guest_offset(xmml.extent_start, i, &mfn, 1) )
                  return -EFAULT;
              last_mfn = mfn;
          }

          xmml.nr_extents = i;
          if ( __copy_to_guest(arg, &xmml, 1) )
              return -EFAULT;

          break;
  ```
  Consequences:
  - `shown`: Any unprivileged 64-bit HVM or PVH guest (which uses translated guest-physical addressing and has no M2P table mapped into its address space, and whose `XENMEM_machphys_mapping` call is explicitly blocked by `hvm_memory_op`) can read the host physical machine frame numbers (MFNs) backing Xen's 2 MiB / 1 GiB M2P table superpages (which `subarch_init_memory()` at `xen/arch/x86/x86_64/mm.c:873-899` marks mappable only by privileged domains via `share_xen_page_with_privileged_guests`) along with the count of extents up to `max_page`, disclosing host physical memory layout / Xen boot allocation MFNs to a translated guest.
  - `inferred`: Unlike `XENMEM_machphys_mapping` (blocked in `hvm_memory_op`), `XENMEM_machphys_mfn_list` is only used by dom0 PV toolstack code (`tools/libs/guest/xg_sr_common_x86_pv.c:123` and `tools/libs/guest/xg_offline_page.c:421` via `xc_machphys_mfn_list`). Allowing HVM/PVH guests to query host M2P MFNs leaks host physical address information that translated guests are otherwise prevented from observing (e.g., assisting physical-address-dependent side channels such as Rowhammer/cache-slice targeting or host RAM topology fingerprinting). The guest cannot map those MFNs directly because `share_xen_page_with_privileged_guests` restricts mapping to privileged domains, and `XENMEM_maximum_ram_page` already exposes `max_page`, so impact is limited to host MFN/layout information disclosure rather than memory corruption or arbitrary cross-domain read.
  - `shown` (secondary edge behavior): In `subarch_memory_op()` (`xen/arch/x86/x86_64/mm.c:955-981`), the loop has no `hypercall_preempt_check()`, though the iteration count is bounded by `ceil(max_page * 8 / 2 MiB)` (e.g., 16 iterations on a 64 GiB host, 256 on a 1 TiB host), so on realistic host RAM sizes it is not a DoS.

- **Preconditions under Qubes defaults:**
  - Domain type: Any default 64-bit PVH AppVM (`personal`, `untrusted`, `vault`, `sys-firewall`, `sys-whonix`) or 64-bit HVM qube (`sys-net`, `sys-usb`). No special device, enlightenment, or stubdomain involvement is required. (Note: 32-bit/compat HVM calls hit `compat_arch_memory_op` at `xen/arch/x86/x86_64/compat/mm.c:116-123` and return `-EOPNOTSUPP` because `CONFIG_PV32` is disabled in Qubes `xen/.config`.)
  - Config / XSM: XSM is disabled (`# CONFIG_XSM is not set` in `r44/xen/.config`), and `subarch_memory_op` has no XSM hook even if XSM were enabled.
  - Could not establish from source alone: Whether Xen maintainers intentionally allow unprivileged domains to query `XENMEM_machphys_mfn_list` or regard exposing host M2P MFNs to HVM/PVH guests as a security issue versus an oversight in `hvm_memory_op` / `subarch_memory_op`.

- **Decisive observation for a lab test:**
  - Inside a stock 64-bit PVH or HVM qube on Qubes OS, issuing `HYPERVISOR_memory_op(XENMEM_machphys_mapping, ...)` returns `-ENOSYS` (`-38`), whereas issuing `HYPERVISOR_memory_op(XENMEM_machphys_mfn_list, &xmml)` with `max_extents > 0` and a writable guest buffer returns `0` with `xmml.nr_extents > 0` and populates the guest buffer with non-zero host physical MFNs matching Xen's `RDWR_MPT_VIRT_START` page-table mappings.

- **Duplicate search:**
  - Upstream `git log -L 22,38:xen/arch/x86/hvm/hypercall.c` and `git log -L 949,988:xen/arch/x86/x86_64/mm.c` in `/srv/qubes-lab/repos/xen` (QubesOS/xen `dev-qubes`): not fixed; `hvm_memory_op` still blocks only `XENMEM_machphys_mapping` (last touched by `db04be9e7d`, May 2024, which removed `XENMEM_machine_memory_map`), and `XENMEM_machphys_mfn_list` in `subarch_memory_op` is unchanged since commit `7247652607`.
  - `xsa-history.tsv`: no XSA recorded for `xen/arch/x86/hvm/hypercall.c`, and no XSA entry for `XENMEM_machphys_mfn_list`.
  - Tracker grep (`/srv/qubes-lab/tracker/` and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/`): no hits for `XENMEM_machphys_mfn_list` or `machphys_mfn_list` in any advisory, finding, or queue item. Earlier `ENTRY-XEN-20261217/INVENTORY.md:40` noted `XENMEM_machphys_mapping` was blocked by `hvm_memory_op` without noting `XENMEM_machphys_mfn_list`.

- **Comparison with `r43`:**
  - `r43` has identical code in `xen/arch/x86/hvm/hypercall.c:22-38` (`hvm_memory_op` unchanged between `r43` and `r44`) and identical `XENMEM_machphys_mfn_list` handling in `xen/arch/x86/x86_64/mm.c:945-983`.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hypercall.c:hvm_memory_op -k 15`: checked `compat_arch_memory_op` (`xen/arch/x86/x86_64/compat/mm.c:12-175` — blocks `XENMEM_machphys_mfn_list` and `XENMEM_machphys_compat_mfn_list` via `!opt_pv32`), `arch_memory_op` (`xen/arch/x86/mm.c:4757-4981` — `XENMEM_machphys_mapping` is blocked for HVM by `hvm_memory_op`, `XENMEM_machine_memory_map`/`set_pod_target`/`get_pod_target` check `XSM_PRIV`, `XENMEM_get_mfn_from_pfn` checks `is_hardware_domain`), `subarch_memory_op` (`xen/arch/x86/x86_64/mm.c:937-1042` — `XENMEM_machphys_compat_mfn_list` checks `!opt_pv32`, `XENMEM_get_sharing_*_pages` return `0` with `CONFIG_MEM_SHARING` disabled, `XENMEM_paging_op`/`sharing_op` not built; note PV64 stub domains also reach `XENMEM_machphys_mfn_list` directly via `do_memory_op` without `hvm_memory_op`, though PV domains already have read-only M2P mapped), `do_memory_op` (`xen/common/memory.c:1550-2035` — `XENMEM_reserved_device_memory_map` lacks an XSM check and returns ACPI RMRR/IVMD PFN ranges, already noted in `EXP-U19/covered-clean.md:73`, and `XENMEM_maximum_ram_page` returns `max_page`), `hvm_physdev_op` (`xen/arch/x86/hvm/hypercall.c:67-103` — strict allowlist, clean), `do_hvm_op` (`xen/arch/x86/hvm/hvm.c:5081-5188` — subops checked individually).
  - `xenidx.py query --tree r44 "HVM hypercall wrapper missing denylist check allowing guest to read host machine frame numbers" -k 15`: checked top hits (`hvm_hypercall`, `do_hvm_op`, `hvm_allow_get_param`, `clear_user_hvm`); no additional unblocked MFN-leak hypercall wrapper defects found in this chunk.

- **Optional features / modes / parameters depended on:**
  - None beyond default 64-bit HVM or PVH guest mode (`virt_mode=pvh` or `virt_mode=hvm`, set in `qubes-core-admin/templates/libvirt/xen.xml`, default for all AppVMs and HVM qubes). Guest cannot disable or need to change any host option to reach this path.

- **Ratings:**
  - `defect: low` — `hvm_memory_op` omits `XENMEM_machphys_mfn_list` from its denylist and `subarch_memory_op` omits a privilege/domain-type check, exposing host physical M2P superpage MFNs to translated HVM/PVH guests that have no legitimate use for the M2P MFN list; however, the guest cannot map those MFNs and no memory corruption, cross-domain read/write, or host crash occurs.
  - `trigger under Qubes defaults: high` — reachable directly from CPL 0 in any default 64-bit PVH or HVM qube with a single hypercall and no non-default configuration.
