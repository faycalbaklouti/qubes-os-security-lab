# Findings — X44-0286 (`xen/arch/x86/platform_hypercall.c:1-954`, tree `r44`)

No leads.

## Why the Bug-Class Pass Found Nothing

1. **Tight privilege boundary at entry (`do_platform_op` / `compat_platform_op`, lines 242-256):**
   Under Qubes OS defaults (`CONFIG_XSM` is not set in `xen/.config`, `CONFIG_PV=y`, `CONFIG_PV32` is not set, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`), the only code in `xen/arch/x86/platform_hypercall.c` reachable by an untrusted HVM/PVH qube, a PV64 stub domain, or a PCI driver domain (`sys-net`, `sys-usb`) is lines 248-256 of `do_platform_op()` (and its 32-bit HVM compat build `compat_platform_op()` compiled via `xen/arch/x86/x86_64/platform_hypercall.c`):
   - Line 248: `copy_from_guest(op, u_xenpf_op, 1)` copies a single fixed-size `struct xen_platform_op` or `struct compat_platform_op` (136 bytes; verified by `BUILD_BUG_ON` at `xen/arch/x86/setup.c:1872,1884`) into a private stack struct `curop`. On PV64 this goes through `copy_from_guest_pv()` (`access_ok` + `guest_access_mask_ptr` under `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`); on HVM64/HVM32 this goes through `copy_from_user_hvm()` -> `hvm_copy_from_guest_linear()` (under HVM32, the 32-bit zero-extended handle cannot alias `COMPAT_ARG_XLAT_VIRT_BASE` at `PML4_ADDR(4)`).
   - Lines 251-252: `if ( op->interface_version != XENPF_INTERFACE_VERSION ) return -EACCES;` reads from the private stack copy `op` (no double fetch).
   - Lines 254-256: `ret = xsm_platform_op(XSM_PRIV, op->cmd); if ( ret ) return ret;` expands inline to `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:606-610,97-100`) -> `is_control_domain(current->domain)` (`xen/include/xen/sched.h:1164-1170`), which checks `evaluate_nospec(d->is_privileged)` (issuing an `lfence` under `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`). Only dom0 has `CDF_privileged` (`xen/arch/x86/setup.c:1077`), so every domain in the threat model receives `-EPERM` before `xenpf_lock` is touched, before any sub-op is dispatched, and without copying any bytes back to the guest.

2. **All other functions and sub-ops are unreachable by untrusted domains:**
   `cpu_frequency_change_helper`, `msr_read_allowed`, `msr_write_allowed`, `check_resource_access`, and `resource_access` are only invoked from sub-ops inside `do_platform_op()`/`compat_platform_op()` after line 256. No other callers exist in the tree.

3. **XSA-499 completeness verified:**
   The chunk's only recorded XSA (`XSA-499`, commit `4ef45cbe3142`) moved deferred `xsm_resource_{un,}plug_core` checks out of `do_platform_op()` into `flask_platform_op()`. Those removals are present in `r44`, no deferred `xsm_*` checks remain in `platform_hypercall.c`, and under Qubes defaults (`!CONFIG_XSM`) the early `xsm_platform_op(XSM_PRIV)` check already gates every sub-op uniformly.

4. **Dom0-only bugs noted (out of threat model):**
   Three clear dom0-only defects exist behind `xsm_platform_op(XSM_PRIV)` and cannot be triggered by any domain in the Qubes threat model (see `CHECKLIST.md` for details):
   - `XENPF_add_memtype` (line 298): rollback passes `ret` (`-EFAULT`) instead of `op->u.add_memtype.reg` to `mtrr_del_page()` (already fixed upstream in commit `0fb2c55314`).
   - `XENPF_get_symbol` (lines 898, 904, 916): `unsigned long addr` is left uninitialised when `xensyms_read()` reaches `symbols_num_addrs` and copied to dom0 in `op->u.symdata.address`.
   - `XENPF_cpu_online` / `XENPF_cpu_offline` (lines 736-738, 758-766) and `XENPF_change_freq` (line 510): missing `cpu < 0` check on signed `int cpu` (lines 738, 766) and missing `cpu >= nr_cpu_ids` check before `cpu_online()` (line 510).
