# X44-0129 Findings (`xen/arch/x86/x86_64/mm.c`)

## LEAD X44-0129-01 | xen/arch/x86/x86_64/mm.c:949 | subarch_memory_op XENMEM_machphys_mfn_list lacks privilege and HVM/PVH checks

- **Call path:**
  1. Unprivileged 64-bit HVM/PVH qube (`VMCALL`/`VMMCALL`) or PV64 stubdom (`SYSCALL`) invokes `__HYPERVISOR_memory_op` with `cmd = XENMEM_machphys_mfn_list` (`5`) and `arg` pointing to `struct xen_machphys_mfn_list`.
  2. HVM/PVH: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-33`) filters only `XENMEM_machphys_mapping` (`-ENOSYS`) and calls `do_memory_op(cmd, arg)` (`xen/common/memory.c:1550`). PV64 stubdom enters `do_memory_op()` directly.
  3. `do_memory_op()` (`xen/common/memory.c:2029-2031`) -> `arch_memory_op()` (`xen/arch/x86/mm.c:4976-4977`) -> `subarch_memory_op()` (`xen/arch/x86/x86_64/mm.c:937-987`).

- **Untrusted input and defect:**
  The guest controls `cmd` and `struct xen_machphys_mfn_list` (`max_extents`, `extent_start`). `case XENMEM_machphys_mfn_list:` performs no XSM check, no `is_control_domain()` / `is_hardware_domain()` check, and no `!paging_mode_translate()` / `is_pv_domain()` check:
  ```c
  /* xen/arch/x86/x86_64/mm.c:949-987 */
  case XENMEM_machphys_mfn_list:
      if ( copy_from_guest(&xmml, arg, 1) )
          return -EFAULT;
      ...
      for ( i = 0, v = RDWR_MPT_VIRT_START, last_mfn = 0;
            (i != xmml.max_extents) &&
            (v < (unsigned long)(machine_to_phys_mapping + max_page));
            i++, v += 1UL << L2_PAGETABLE_SHIFT )
      {
          l3e = l3e_from_l4e(idle_pg_table[l4_table_offset(v)],
                             l3_table_offset(v));
          ...
          if ( copy_to_guest_offset(xmml.extent_start, i, &mfn, 1) )
              return -EFAULT;
          last_mfn = mfn;
      }
      xmml.nr_extents = i;
      if ( __copy_to_guest(arg, &xmml, 1) )
          return -EFAULT;
      break;
  ```
  - `shown`: Any unprivileged 64-bit HVM/PVH qube or PV64 stubdom receives the host physical MFNs backing Xen's 2 MiB / 1 GiB M2P superpages (`l2e_get_pfn` / `l3e_get_pfn`) plus `nr_extents` (`ceil(max_page * 8 / 2 MiB)`) and the M2P hole pattern (holes repeat `last_mfn`). By contrast, `hvm_memory_op` blocks `XENMEM_machphys_mapping`, `arch_memory_op` restricts `max_page` in `XENMEM_machphys_mapping` to `is_hardware_domain` (`xen/arch/x86/mm.c:4912`), and `subarch_init_memory` restricts mapping M2P pages to privileged guests (`mm.c:897`).
  - `inferred`: Exposes host physical M2P allocation addresses, 1 GiB vs 2 MiB mapping granularity, and RAM topology to translated HVM/PVH guests and unprivileged stubdoms that cannot map those pages and only dom0 toolstack (`tools/libs/ctrl/xc_private.c:431`) uses. No memory corruption, host crash, or cross-domain memory access occurs.
  - `shown` (secondary): The loop lacks `hypercall_preempt_check()`, though iteration count is bounded by `ceil(max_page * 8 / 2 MiB)` (e.g., 16-128 iterations on typical 16-128 GiB Qubes hosts).

- **Preconditions under Qubes defaults:**
  - Any stock 64-bit PVH AppVM, HVM qube, driver domain, or PV64 stubdom (kernel privilege in guest).
  - `# CONFIG_XSM is not set` (and no XSM hook exists even with XSM enabled). 32-bit compat guests are blocked by `!opt_pv32` in `compat_arch_memory_op` (`compat/mm.c:122`).
  - Could not establish: Whether upstream Xen considers exposing host M2P MFNs to unprivileged HVM/PVH or PV64 guests a security defect versus legacy ABI oversight.

- **Decisive lab observation:**
  From an unprivileged 64-bit PVH or HVM qube on Qubes OS, `HYPERVISOR_memory_op(XENMEM_machphys_mapping, ...)` returns `-ENOSYS`, while `HYPERVISOR_memory_op(XENMEM_machphys_mfn_list, &xmml)` returns `0` with `xmml.nr_extents > 0` and writes non-zero host M2P MFNs into `extent_start[]`.

- **Duplicate search:**
  - Upstream `dev-qubes` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): unchanged since commit `7247652607`; `hvm_memory_op` still blocks only `XENMEM_machphys_mapping`.
  - `xsa-history.tsv`: no XSA for `xen/arch/x86/x86_64/mm.c` or `XENMEM_machphys_mfn_list`.
  - Tracker (`/srv/qubes-lab/tracker/`): **duplicate of internal wave lead `XF44-0007` (`LEAD X44-0007-01 | xen/arch/x86/hvm/hypercall.c:26`, verified `confirmed-source` in `XV-001B`)**, which flagged the same defect from the `hvm_memory_op` side; earlier `EXP-U26/covered-clean.md:66` treated `XENMEM_machphys_mfn_list` as PV ABI. No entry in `docs/submissions.md` or `JUDGE-QUEUE`.

- **r43 comparison:**
  Identical code in `r43` (`xen/arch/x86/x86_64/mm.c` `subarch_memory_op` and `xen/arch/x86/hvm/hypercall.c:22-38`).

- **Variants checked (`xenidx.py similar` and `query`):**
  - `xen/arch/x86/x86_64/compat/mm.c:compat_arch_memory_op` (`116-151`): same missing privilege/HVM check on `XENMEM_machphys_mfn_list` and `XENMEM_machphys_compat_mfn_list`, blocked under Qubes defaults only because `!opt_pv32`.
  - `xen/arch/x86/mm.c:get_mfn_from_pfn` (`4702-4755`, Qubes patch 1200): checks `is_hardware_domain(current->domain)` at line 4712.
  - `xen/arch/x86/mm.c:arch_memory_op` (`4757-4981`): `XENMEM_machine_memory_map` checks `xsm_machine_memory_map(XSM_PRIV)` (`4846`), `XENMEM_set/get_pod_target` check `XSM_PRIV` (`4938, 4947`), `XENMEM_machphys_mapping` is blocked in `hvm_memory_op` and hides `max_page` from non-hwdom (`4912`).
  - `xen/common/memory.c:get_reserved_device_memory` (`1227-1254`): guest-facing RDM/E820 discovery (`XENMEM_reserved_device_memory_map`).
  - `xen/arch/x86/hvm/hvm.c:hvmop_get_mem_type` (`5026-5079`): checks `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (`5041`).

- **Optional features / Qubes defaults:**
  None required; active by default for all 64-bit PVH, HVM, and PV64 domains in Qubes OS (`CONFIG_HVM=y`, `CONFIG_PV=y`, `# CONFIG_XSM is not set` in `r44/xen/.config`).

- **Ratings:**
  - `defect: low` — missing privilege/domain-type check leaks host physical M2P MFNs and `max_page`/hole topology to translated HVM/PVH and unprivileged PV64 domains, with no memory corruption, privilege escalation, or cross-domain memory access.
  - `trigger under Qubes defaults: high` — directly reachable via a single `HYPERVISOR_memory_op` hypercall from any default 64-bit PVH AppVM, HVM qube, driver domain, or PV64 stubdom.
