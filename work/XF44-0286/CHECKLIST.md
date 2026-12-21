# Bug-Class Checklist — X44-0286 (`xen/arch/x86/platform_hypercall.c:1-954`, tree `r44`)

Scope note verification: `scope.tsv` says "`do_platform_op()` and `compat_platform_op()` (built from the same source by `x86_64/platform_hypercall.c`) copy `struct xen_platform_op` from any caller and check its `interface_version` before `xsm_platform_op(XSM_PRIV)` refuses all but dom0; the code after that check is dom0 only". Confirmed against the r44 source and `xen/.config` (`CONFIG_XSM` is not set, `CONFIG_PV=y`, `CONFIG_PV32` is not set, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`):
- `__HYPERVISOR_platform_op` (hypercall 7, `xen/include/hypercall-defs.c:239`) is callable by PV64 (`do_platform_op`), HVM64 (`do_platform_op`), and HVM32 (`compat_platform_op` built by `#include "../platform_hypercall.c"` in `xen/arch/x86/x86_64/platform_hypercall.c:51`).
- In `do_platform_op()` / `compat_platform_op()`, lines 248-256 execute before any privilege gate:
  1. `copy_from_guest(op, u_xenpf_op, 1)` (line 248) copies fixed-size `struct xen_platform_op` / `struct compat_platform_op` (136 bytes; union size checked by `BUILD_BUG_ON` at `xen/arch/x86/setup.c:1872,1884`).
  2. `if ( op->interface_version != XENPF_INTERFACE_VERSION ) return -EACCES;` (lines 251-252).
  3. `ret = xsm_platform_op(XSM_PRIV, op->cmd); if ( ret ) return ret;` (lines 254-256).
- With `CONFIG_XSM` off, `xsm_platform_op` expands inline via `xen/include/xsm/xsm.h:751` -> `xen/include/xsm/dummy.h:606-610` -> `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`) -> `is_control_domain(current->domain)` (`xen/include/xen/sched.h:1164-1170`), which checks `evaluate_nospec(d->is_privileged)`. Only dom0 (`xen/arch/x86/setup.c:1077`) and `DOMID_IDLE` (until cleared by `xsm_set_system_active`) have `CDF_privileged`. No HVM/PVH qube, PV64 stub domain, or PCI driver domain passes line 254.
- Every other function in this file (`cpu_frequency_change_helper`, `msr_read_allowed`, `msr_write_allowed`, `check_resource_access`, `resource_access`) and all code from line 258 to line 944 are reachable only after line 256 (dom0 only).

## Per-Bug-Class Audit

### a. Sizes, counts and indices from a guest
- **Checked (guest-reachable lines 242-256):** `copy_from_guest(op, u_xenpf_op, 1)` copies a constant count of 1 fixed-size struct (`sizeof(struct xen_platform_op)` or `sizeof(struct compat_platform_op)`). No guest-supplied size, count, or index is used before `xsm_platform_op(XSM_PRIV)` at line 254.
- **Checked (dom0-only lines 258-944 and helpers 66-239):**
  - `XENPF_cpu_online` (line 736) and `XENPF_cpu_offline` (line 758) load `uint32_t op->u.cpu_ol.cpuid` into signed `int cpu`, then check `cpu >= nr_cpu_ids || !cpu_present(cpu)` (lines 738, 766) without checking `cpu < 0`. Passing a `cpuid >= 0x80000000` makes `cpu < 0`, bypassing `cpu >= nr_cpu_ids` (signed comparison) and passing a negative `int` cast to `unsigned int` into `cpumask_test_cpu(cpu, &cpu_present_map)` -> `test_bit` out-of-bounds read (and `ASSERT(cpu < nr_cpu_ids)` in debug builds). Because this sits behind `xsm_platform_op(XSM_PRIV)` (dom0-only under Qubes defaults), it is not attacker-reachable and is noted as a dom0-only defect.
  - `XENPF_change_freq` (line 510) checks `!cpu_online(op->u.change_freq.cpu)` without first checking `op->u.change_freq.cpu >= nr_cpu_ids` (unlike `XENPF_get_cpuinfo:646`, `XENPF_get_cpu_version:679`, `XENPF_get_ucode_revision:716`, `XENPF_resource_op:870`), causing an out-of-bounds bit test in `cpumask_test_cpu` when `cpufreq_controller == FREQCTL_dom0_kernel` and dom0 passes `cpu >= nr_cpu_ids`. Also dom0-only.
  - `XENPF_resource_op` (lines 832-841): `nr_entries` checked against `0` and `RESOURCE_ACCESS_MAX_ENTRIES` (3); `cpu` checked against `nr_cpu_ids` and `cpu_online(cpu)` (line 870).
  - `XENPF_firmware_info` (`XEN_FW_DISK_INFO` lines 394-409, `XEN_FW_DISK_MBR_SIGNATURE` line 433): `index` (`uint32_t`) checked against `boot_edd_info_nr` / `boot_mbr_signature_nr`; `length` (`u16`) clamped to `info->edd_device_params.length`.
  - `XENPF_read_memtype` (line 321): `reg` (`uint32_t`) checked `< num_var_ranges`.
  - `XENPF_del_memtype` (line 305): checks `(int)op->u.del_memtype.reg >= 0` before calling `mtrr_del_page()`.
  - `XENPF_core_parking` (lines 802-803): clamps `idle_nums` via `min_t(uint32_t, ..., num_present_cpus() - 1)` (at least 1 CPU is always present).
  - `XENPF_get_symbol` (lines 905-915): `copylen = min(namelen, op->u.symdata.namelen)`.
- **Leads produced:** none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- **Checked (guest-reachable lines 242-256):** No array indexing occurs before line 254. At line 254, `xsm_platform_op(XSM_PRIV, op->cmd)` calls `is_control_domain(current->domain)` (`xen/include/xen/sched.h:1169`), which wraps `d->is_privileged` in `evaluate_nospec()` (emitting an `lfence` via `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` in `xen/.config:71` before returning `true` or `false`). Thus speculative execution from an untrusted caller cannot bypass the privilege check into the `switch ( op->cmd )` or any array accesses below line 256.
- **Checked (dom0-only lines 258-944):** Array accesses (`boot_edd_info + index` at 397, `boot_mbr_signature + index` at 436, `x86_cpu_to_apicid[xen_cpuid]` at 653, `cpu_data[xen_cpuid]` at 688, `per_cpu(cpu_sig, rev->cpu)` at 720) are all post-`evaluate_nospec(d->is_privileged)` and dom0-only.
- **Leads produced:** none.

### c. Guest memory double fetch / unchecked handles / `copy_*_guest` and `guest_handle_okay`
- **Checked (guest-reachable lines 242-256):** Line 248 performs a single `copy_from_guest(op, u_xenpf_op, 1)` into stack-local `curop`, and all subsequent checks (`op->interface_version`, `op->cmd`) read from the private stack copy `op`. No double fetch occurs.
  - PV64 (`copy_from_guest_pv`, `xen/arch/x86/lib/copy-guest.c:132-140`): checks `access_ok(from, n)` (`__addr_ok(from) || is_compat_arg_xlat_range(from, n)`) and executes `copy_from_guest_ll` with `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`).
  - HVM64 / HVM32 (`copy_from_user_hvm`, `xen/arch/x86/hvm/hvm.c:3482-3494`): under `hvm32`, `current->hcall_compat` is true, and `is_compat_arg_xlat_range(from, len)` checks whether `from` lies within `[COMPAT_ARG_XLAT_VIRT_BASE, COMPAT_ARG_XLAT_VIRT_BASE + 2*PAGE_SIZE)`. Because `COMPAT_ARG_XLAT_VIRT_BASE` is in `PERDOMAIN_ALT_VIRT_START` (`PML4_ADDR(4) = 0x20000000000`), which exceeds 32 bits, a 32-bit HVM caller passing 32-bit `regs->ebx` (zero-extended by `call_handlers_hvm32`) cannot reach `COMPAT_ARG_XLAT_VIRT_BASE`; it always goes to `hvm_copy_from_guest_linear`.
  - Under PV64, `PERDOMAIN_ALT_VIRT_START` (L4 slot 4) is not mirrored into PV64 root page tables (`xen/arch/x86/mm.c:1688`: `if ( !is_pv_64bit_domain(d) )`), and `setup_compat_arg_xlat` is only called for PV32 (`xen/arch/x86/pv/domain.c:281,367`) or HVM (`xen/arch/x86/hvm/hvm.c:1643`). Thus a PV64 guest address in `PERDOMAIN_ALT_VIRT_START` refers only to the guest's own low-half virtual address space (never Xen's per-domain mappings).
- **Checked (dom0-only lines 258-944):** `__copy_field_to_guest(u_xenpf_op, ...)` (lines 295, 327, 424, 442, 460, 462, 472, 484, 497, 560, 665, 700, 729, 815, 916) and `__copy_to_guest(guest_entries, ...)` (lines 862, 882) are used only after an earlier `copy_from_guest` of the exact same handle and range (`u_xenpf_op` at line 248, `guest_entries` at line 850) succeeded, which already validated `access_ok` on PV and uses `copy_to_user_hvm` on HVM. `copy_to_compat`/`copy_from_compat`/`copy_to_guest`/`copy_to_guest_offset`/`copy_field_to_guest` (lines 401, 406, 410, 464, 548, 914, 931) perform checked copies.
- **Leads produced:** none.

### d. Locking, RCU, races with vCPU/domain teardown, use-after-free
- **Checked (guest-reachable lines 242-256):** No lock is acquired before line 254 (`xsm_platform_op`). Untrusted guests never reach `spin_trylock(&xenpf_lock)` at line 263, so they cannot contend on `xenpf_lock` or deadlock dom0.
- **Checked (dom0-only lines 258-944):**
  - `xenpf_lock` acquired at line 263 (with `hypercall_preempt_check()` continuation) and released on all paths via `out:` at line 941. Protects `static char name[KSYM_NAME_LEN + 1]` at line 895.
  - `get_cpu_maps()` / `put_cpu_maps()` balanced in `XENPF_get_cpuinfo` (lines 640, 663), `XENPF_get_cpu_version` (lines 673, 698), and `XENPF_get_ucode_revision` (lines 709, 727).
  - `XENPF_resource_op` checks `cpu_online(cpu)` at line 870 without `get_cpu_maps()`, and `XENPF_change_freq` checks `cpu_online()` at line 510 without `get_cpu_maps()`, though both serialize against `XENPF_cpu_offline` via `xenpf_lock` (and dom0-only).
  - No domain/vCPU pointer lookups or UAF paths exist in this file.
- **Leads produced:** none.

### e. Reference counts and resource leaks on error paths
- **Checked (guest-reachable lines 242-256):** No pages, domains, grants, or heap allocations are acquired before line 254.
- **Checked (dom0-only lines 258-944):**
  - `XENPF_getidletime` (lines 534-558): `xenctl_bitmap_to_cpumask` allocates `cpumap`; on error it jumps to `out:` (unlocked cleanly, nothing allocated); on success `free_cpumask_var(cpumap)` runs unconditionally at line 558.
  - `XENPF_resource_op` (lines 841-890): `ra.entries` allocated with `xmalloc_array` and freed with `xfree` on every exit path (lines 852, 865, 872, 889).
  - `XENPF_add_memtype` (lines 285-300): **dom0-only bug (already fixed upstream in commit `0fb2c55314`)**: when `__copy_field_to_guest` fails at line 295, `ret` is overwritten with `-EFAULT`, and line 298 calls `mtrr_del_page(ret, 0, 0)` instead of `mtrr_del_page(op->u.add_memtype.reg, 0, 0)`. `mtrr_del_page(-EFAULT, 0, 0)` searches for an MTRR matching `(base=0, size=0)` and fails to release the MTRR slot/refcount just added by `mtrr_add_page`. Not guest-reachable (dom0-only under `xsm_platform_op(XSM_PRIV)`).
- **Leads produced:** none.

### f. Error paths leaving state half-updated
- **Checked (guest-reachable lines 242-256):** No state is modified before line 254.
- **Checked (dom0-only lines 258-944):**
  - `XENPF_add_memtype` rollback bug at line 298 (`mtrr_del_page(ret, 0, 0)` passes `-EFAULT` instead of `op->u.add_memtype.reg`, leaving the MTRR allocated/refcounted on copy-out fault) — dom0-only, fixed upstream in `0fb2c55314`.
  - `XENPF_get_ucode_revision` (lines 716-730): when `(rev->cpu >= nr_cpu_ids) || !cpu_online(rev->cpu)`, sets `ret = -ENOENT`, still calls `__copy_field_to_guest(u_xenpf_op, op, u.ucode_revision)` at line 729 copying back unchanged caller input (harmless; only overwrites `ret` with `-EFAULT` if copy fails).
  - `XENPF_get_symbol` (lines 902-918): if `xensyms_read` fails (`ret != 0`, e.g. `-ERANGE`), `strlen(name)` runs at line 905 on the `static char name[KSYM_NAME_LEN + 1]` buffer (zero-initialized or containing the previous NUL-terminated symbol name), and copy-out at lines 914 and 916 is skipped because of `if ( !ret && ... )`; no guest exposure.
- **Leads produced:** none.

### g. Hypercall continuations and preemption
- **Checked (guest-reachable lines 242-256):** No continuation or loop is reachable before line 254.
- **Checked (dom0-only lines 258-944):**
  - `xenpf_lock` spin loop (lines 263-266): checks `hypercall_preempt_check()` and creates continuation `__HYPERVISOR_platform_op` with `"h", u_xenpf_op` (no guest-controlled progress counter).
  - `continue_hypercall_on_cpu` calls at lines 512 (`XENPF_change_freq`), 751 (`XENPF_cpu_online`), 778 (`XENPF_cpu_offline`), 805 (`XENPF_core_parking`): all pass scalar values cast to `void *` and run under dom0 privilege only.
  - Note in `XENPF_change_freq` (line 514): `(void *)op->u.change_freq.freq` casts a `uint64_t` directly to `void *`, safe on x86_64 (64-bit pointers) and never touches guest pointers.
  - `XENPF_getidletime` loop (line 538) iterates over at most `NR_CPUS` (256 in Qubes `xen/.config`).
  - `XENPF_resource_op` loop (lines 136, 184) iterates over at most `RESOURCE_ACCESS_MAX_ENTRIES` (3).
- **Leads produced:** none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- **Checked (guest-reachable lines 242-256):** None in lines 242-256.
- **Checked (dom0-only lines 66-239, 258-944):**
  - `BUG()` at `resource_access()` line 227: only reachable if `entry->u.cmd` is neither `XEN_RESOURCE_OP_MSR_READ` nor `XEN_RESOURCE_OP_MSR_WRITE`, which `check_resource_access()` (lines 147-166) already rejects before `ra.nr_done` is set, and `ra.entries` is a private kernel allocation (`xmalloc_array` at line 841) not shared with the guest.
  - `ASSERT`s at lines 579, 622 (`xen_processor_pmbits` mutual exclusion between PX and CPPC) and line 655 (`g_info->apic_id != BAD_APICID`), plus `ASSERT(cpu < nr_cpu_ids)` inside `cpumask_check()` reachable from dom0 via negative `cpuid` in `XENPF_cpu_online`/`XENPF_cpu_offline` or large `cpu` in `XENPF_change_freq`: all are behind `xsm_platform_op(XSM_PRIV)` (dom0-only) and compiled out in release builds.
  - `BUILD_BUG_ON` at line 922: compile-time check only.
- **Leads produced:** none.

### i. Uninitialised data copied to a guest (padding, partial structures)
- **Checked (guest-reachable lines 242-256):** No data is copied to the guest before line 254; untrusted callers receive only `-EFAULT`, `-EACCES`, or `-EPERM` in the return register.
- **Checked (dom0-only lines 258-944):**
  - `curop` is completely initialized by `copy_from_guest(op, u_xenpf_op, 1)` at line 248 (136 bytes from guest memory), so struct padding inside `op->u.*` written back via `__copy_field_to_guest` contains only the caller's own bytes, not Xen stack memory.
  - `XENPF_get_symbol` (line 904): when `xensyms_read` hits `symnum == symbols_num_addrs` (end of table), `xensyms_read` returns `0` and sets `name[0] = '\0'` without assigning `*address` or `*type` (`xen/common/symbols.c:197-203`). In `do_platform_op` (line 898), `unsigned long addr;` is uninitialised on the stack, so line 904 (`op->u.symdata.address = addr;`) copies 8 bytes of uninitialised Xen stack into `op->u.symdata.address`, which line 916 copies to the caller! Because this is behind `xsm_platform_op(XSM_PRIV)` at line 254, only dom0 can trigger it under Qubes defaults (not attacker-reachable; noted as a clear dom0-only bug).
  - `XENPF_resource_op` (`ra.entries`): completely overwritten by `copy_from_guest` at line 850 before any copy-out at lines 862/882.
  - `XENPF_get_dom0_console`: `fill_console_start_info` (`xen/drivers/video/vga.c:201`) `memcpy`s static global `vga_console_info` (BSS zero-initialized).
- **Leads produced:** none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- **Checked (guest-reachable lines 242-256):**
  - `xen/arch/x86/x86_64/platform_hypercall.c` defines `COMPAT`, remaps `xen_platform_op` -> `compat_platform_op`, `do_platform_op(x)` -> `compat_platform_op(_##x)`, `typedef int ret_t`, and includes `../platform_hypercall.c`.
  - Under Qubes defaults (`CONFIG_PV=y`, `CONFIG_PV32` off, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`):
    - PV64 stub domains call `do_platform_op` via `call_handlers_pv64`.
    - HVM/PVH 64-bit guests call `do_platform_op` via `call_handlers_hvm64` (CPL 0 or real mode only; CPL > 0 rejected with `-EPERM` in `hvm_hypercall()` at `xen/arch/x86/hvm/hypercall.c:125-130`).
    - HVM 32-bit / 16-bit / real-mode guests (e.g. a malicious HVM kernel switching to 32-bit compat mode or early boot) call `compat_platform_op` via `call_handlers_hvm32` (with `curr->hcall_compat = true`, passing 32-bit `regs->ebx` zero-extended to `u_xenpf_op`). Both direct hypercall and `hvm_do_multicall_call` pass 32-bit handles.
  - In `compat_platform_op`, `copy_from_guest(op, u_xenpf_op, 1)` copies `sizeof(struct compat_platform_op)` (136 bytes; verified by `BUILD_BUG_ON` at `xen/arch/x86/setup.c:1884`) via `copy_from_user_hvm` -> `hvm_copy_from_guest_linear`, then checks `op->interface_version != XENPF_INTERFACE_VERSION`, then calls `xsm_platform_op(XSM_PRIV, op->cmd)` and returns `-EPERM`. Return value fits in `ret_t` (`int`) without truncation issues.
  - No other vCPU state is touched before line 254.
- **Leads produced:** none.

### k. XSM checks (stub domain / driver domain reachability)
- **Checked:**
  - `xsm_platform_op(XSM_PRIV, op->cmd)` at line 254 is the single privilege gate for every sub-op of `do_platform_op` / `compat_platform_op`.
  - Under Qubes defaults (`CONFIG_XSM` is not set), `xsm_platform_op` compiles to `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:606-610`), which returns `0` iff `is_control_domain(current->domain)` (`d->is_privileged`), else `-EPERM`.
  - Stub domains (`target != NULL`, `XSM_DM_PRIV`) and PCI driver domains (`sys-net`, `sys-usb`) do **not** have `CDF_privileged` (`d->is_privileged == false`). Only dom0 (`xen/arch/x86/setup.c:1077`) receives `CDF_privileged`.
  - Checked `flask_platform_op` (`xen/xsm/flask/hooks.c:1554-1628`) for completeness even though FLASK is not built in Qubes: all sub-ops return a permission check or `avc_unknown_permission()` (which denies unknown ops; note `XENPF_get_ucode_revision` and `XENPF_microcode_update2` fall into `default:` in FLASK, which denies rather than allows).
- **Leads produced:** none.

### l. Chunk's own XSA history (`XSA-499`)
- **Checked:** `xsa-history.tsv` lists `XSA-499` (`4ef45cbe3142`, CVE-2026-62427, "platform-op/XSM: move resource-{,un}plug-core checks").
  - The XSA-499 bug was that under XSM-FLASK, `flask_platform_op()` returned `0` early for `XENPF_cpu_online`, `XENPF_cpu_offline`, `XENPF_cpu_hotadd`, and `XENPF_mem_hotadd` and deferred their XSM checks (`xsm_resource_plug_core` / `xsm_resource_unplug_core`) until inside the `switch` after acquiring `xenpf_lock`, allowing unprivileged callers under FLASK to reach `xenpf_lock` contention (or bypass unified early checking).
  - Checked in r44 (`xen/arch/x86/platform_hypercall.c` and `xen/xsm/flask/hooks.c:1554-1628`): commit `4ef45cbe3142` is present in r44; all deferred `xsm_resource_*` calls were removed from `platform_hypercall.c` and integrated directly into `flask_platform_op()`. No other `xsm_*` calls remain deferred inside `do_platform_op()` (grep confirms line 254 is the only `xsm_*` call in the entire file), and under Qubes defaults (`!CONFIG_XSM`), `xsm_platform_op(XSM_PRIV, op->cmd)` unconditionally denies non-dom0 callers before `xenpf_lock`.
- **Leads produced:** none.

## Verification of `scope.tsv` Reachability Note
`scope.tsv`'s reachability note for `xen/arch/x86/platform_hypercall.c` (class `G`) is accurate: `do_platform_op()` and `compat_platform_op()` copy `struct xen_platform_op` / `struct compat_platform_op` from any caller and check `interface_version` before `xsm_platform_op(XSM_PRIV)` refuses all non-dom0 callers, and all code after line 256 (plus the five helper functions) is dom0-only under Qubes defaults.

## Non-Security / Dom0-Only Notes (Out of Threat Model)
Per the prompt ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"), three clear dom0-only bugs exist behind `xsm_platform_op(XSM_PRIV)` in r44 `xen/arch/x86/platform_hypercall.c`:
1. **`XENPF_add_memtype` rollback bug (line 298):** passes `ret` (which is `-EFAULT`) instead of `op->u.add_memtype.reg` to `mtrr_del_page()`, leaking the MTRR slot/usage count on copy-out fault. Already fixed upstream in commit `0fb2c55314` ("x86/platform: fix the MTRR rollback in XENPF_add_memtype").
2. **`XENPF_get_symbol` uninitialised stack leak on end-of-table (lines 898, 902-917):** `unsigned long addr;` is uninitialised; when `xensyms_read()` returns `0` at `*symnum == symbols_num_addrs` (or skips an END symbol to reach `symbols_num_addrs`), it sets `name[0] = '\0'` without writing `*address` (`xen/common/symbols.c:197-203,221-224`), so line 904 assigns uninitialised stack bytes into `op->u.symdata.address` and line 916 copies them to dom0.
3. **Signedness / missing `nr_cpu_ids` bounds checks on dom0 CPU index (lines 510, 736-738, 758-766):** `XENPF_cpu_online` and `XENPF_cpu_offline` store `uint32_t cpuid` in `int cpu` without checking `cpu < 0` before `cpu >= nr_cpu_ids || !cpu_present(cpu)`, and `XENPF_change_freq` calls `cpu_online(op->u.change_freq.cpu)` without checking `< nr_cpu_ids`. All sit behind `xsm_platform_op(XSM_PRIV)` (dom0-only).
