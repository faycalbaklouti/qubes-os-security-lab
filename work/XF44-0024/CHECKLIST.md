# Bug-Class Checklist: X44-0024 (`xen/common/version.c:1-247`, tree `r44`)

## Scope and Reachability Note Verification

`scope.tsv` assigns `xen/common/version.c` to class `G` with the generic G01 reachability note:
> hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers

Verification against `r44` code:
- `xen/common/version.c` is **not** the `do_xen_version()` hypercall handler itself (that lives in `xen/common/kernel.c:566-759`).
- However, 10 of its 17 functions are guest-reachable:
  - `xen_compile_date`, `xen_compile_by`, `xen_compile_domain`, `xen_compiler`, `xen_major_version`, `xen_minor_version`, `xen_extra_version`, `xen_changeset`, `xen_deny` are called by `do_xen_version()` (`xen/common/kernel.c:566-759`, hypercall #17, accessible to HVM, PVH, PV64 stub domains, and compat guests) and/or `cpuid_hypervisor_leaves()` (`xen/arch/x86/cpuid.c:67`).
  - `xen_build_info` is called by `print_xen_info()` (`xen/arch/x86/traps.c:114`), which is reachable on guest fault/crash register dumps via `show_registers()`.
  - None of those 10 functions accept any parameters or read mutable guest-controlled state; they return compile-time constants (`XEN_*` macros, `"<denied>"`, or `static const char build_info[]`).
- The remaining 7 functions are not guest-reachable under Qubes defaults:
  - `xen_compile_time` (`xen/common/version.c:18-21`): only caller is `kexec_crash_save_info()` (`xen/common/kexec.c:351`), which is disabled because `CONFIG_KEXEC` is not set in `xen/.config`.
  - `xen_compile_host` (`xen/common/version.c:33-36`): zero callers in the hypervisor tree.
  - `xen_banner` (`xen/common/version.c:63-66`): called only at boot from `console_init_preirq()` (`xen/drivers/char/console.c:1139`).
  - `print_version` (`xen/common/version.c:100-111`): called only at boot from `console_init_preirq()` (`xen/drivers/char/console.c:1145`) and from debug key `'h'` (`show_handlers()` at `xen/common/keyhandler.c:133`), which is gated by physical serial console or `XEN_SYSCTL_debug_keys` (`xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:45`, dom0 only).
  - `xen_build_id_check` (`xen/common/version.c:117-145`): only compiled caller is boot-only `xen_build_init()` (`xen/common/version.c:185`); the second caller `parse_buildid()` (`xen/common/livepatch.c:466`) is not built (`CONFIG_LIVEPATCH` is not set) and would be dom0-only (`XEN_SYSCTL_livepatch_op`).
  - `xen_build_init` (`xen/common/version.c:169-218`): `__init`, called only once during boot from `console_init_preirq()` (`xen/drivers/char/console.c:1143`).
  - `build_assertions` (`xen/common/version.c:233-237`): `static void __init __maybe_unused` compile-time `BUILD_BUG_ON` container, elided from `xen-syms` (`built=no`).
- Class `G` in `scope.tsv` is technically accurate because guest hypercalls/CPUID traps invoke the accessor getters in this file, though the file contains zero guest-input parsing or hypercall dispatch logic.

---

## Bug-Class Pass

### (a) Sizes, counts and indices from a guest
- Checked: all 17 functions in `xen/common/version.c:1-247`.
- Lines `13-95` and `100-111` take `void` and perform no size, count, or index arithmetic on guest values.
- `xen_build_id_check` (`117-145`) and `xen_build_init` (`169-218`) operate only on Xen's own linker-generated `__note_gnu_build_id_start..__note_gnu_build_id_end` section at boot (`CONFIG_LIVEPATCH` is off).
  - Side note (non-security, unreachable by guests, and already replaced upstream by `is_gnu_build_id()` in commits `b1da8a6bd2` / `5b28c0efc1`): in `xen_build_id_check`, line 132 checks `n->namesz + n->descsz > n_sz - sizeof(*n)` without aligning `n->namesz` with `ELFNOTE_ALIGN()` even though `ELFNOTE_DESC(n)` on line 142 advances by `ELFNOTE_ALIGN(n->namesz)`, and if `n_sz < sizeof(*n)` in a non-debug build (where `ASSERT(n_sz > sizeof(*n))` at line 121 compiles out), `n_sz - sizeof(*n)` underflows unsigned `size_t`. Neither is reachable by any guest (or even dom0 under Qubes defaults where `CONFIG_LIVEPATCH` is disabled), and `xen_build_init()` validates `&n[1] >= __note_gnu_build_id_end` at line 180 before calling `xen_build_id_check()`.
  - In `xen_build_init()` (`183`), `sz = (uintptr_t)__note_gnu_build_id_end - (uintptr_t)n` truncates to `unsigned int`, and line `202-214` checks `sz > sizeof(*dir) + sizeof(struct cv_info_pdb70)` and `dir->size > sizeof(struct cv_info_pdb70)` on Xen's own build-time PE debug directory.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked: all 17 functions in `xen/common/version.c:1-247`.
- The only array indexing in the file is `&n[0]` and `&n[1]` in boot-only `xen_build_init()` (`176, 180`), with constant indices `0` and `1` on linker-defined symbol `__note_gnu_build_id_start`.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / guest copy helpers
- Checked: all 17 functions in `xen/common/version.c:1-247`.
- Zero occurrences of `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or any guest memory dereference in `xen/common/version.c`. All guest copies for `XENVER_*` occur in `xen/common/kernel.c` (outside this chunk).
- Leads produced: none.

### (d) Locking, RCU, races with vCPU/domain teardown, use after free
- Checked: all 17 functions and all global/static data in `xen/common/version.c:1-247`.
- Data declarations:
  - `static const char build_info[]` (`73-90`): read-only compile-time constant.
  - `const void *__ro_after_init xen_build_id` (`97`) and `unsigned int __ro_after_init xen_build_id_len` (`98`): written exclusively during early single-CPU boot inside `xen_build_init()` (`185, 211-212`) via `console_init_preirq()`, before secondary CPUs or domains start, and marked `__ro_after_init`.
- No locks, per-domain/per-vCPU objects, or dynamic allocations exist in this chunk.
- Leads produced: none.

### (e) Reference counts and leaks/underflows on error paths
- Checked: all 17 functions in `xen/common/version.c:1-247`.
- No page, domain, grant, or other reference-counting APIs are called anywhere in the file.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked: `xen_build_id_check()` (`117-145`) and `xen_build_init()` (`169-218`); all other functions have no error paths and mutate no state.
- `xen_build_id_check()` writes `*len` and `*p` only after all checks pass (`139-142`), right before `return 0`.
- `xen_build_init()` leaves `xen_build_id = NULL` and `xen_build_id_len = 0` on error, or sets both together (`185` or `211-212`).
- Leads produced: none.

### (g) Hypercall continuations and preemption
- Checked: all 17 functions in `xen/common/version.c:1-247`.
- No loops, no hypercall continuations, and no guest-controlled iteration exist in this file. The only non-O(1) operation is `strncmp(ELFNOTE_NAME(n), "GNU", n->namesz)` (`136`) inside boot-only `xen_build_id_check()` and `printk()` inside `print_version()` (`102-110`, boot/dom0 only).
- Leads produced: none.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked: all 17 functions in `xen/common/version.c:1-247`.
- `ASSERT(n_sz > sizeof(*n))` (`121`) is in `xen_build_id_check()`: compiled out in release builds (`CONFIG_DEBUG` is not set), but the only compiled caller `xen_build_init()` already guarantees `sz > sizeof(*n)` at line 180 (`if ( &n[1] >= __note_gnu_build_id_end ) return;`), and the function is not guest-reachable.
- `BUILD_BUG_ON(...)` at lines `200`, `235`, `236` are compile-time checks only.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in the file.
- Leads produced: none.

### (i) Uninitialised data copied to a guest (padding, partial structures)
- Checked: all 17 functions in `xen/common/version.c:1-247`, and cross-checked callers in `xen/common/kernel.c:566-759`.
- `xen/common/version.c` copies nothing directly to guests. Every getter returns either a NUL-terminated string literal (`XEN_COMPILE_*`, `XEN_EXTRAVERSION`, `XEN_CHANGESET`, `XEN_BANNER`, `"<denied>"`, `build_info`) or an `unsigned int` (`XEN_VERSION`, `XEN_SUBVERSION`).
- In `xen/common/kernel.c`, `XENVER_extraversion` (`579`), `XENVER_compile_info` (`590`), and `XENVER_changeset` (`657`) `memset` their stack buffers to zero before `safe_strcpy()`; `XENVER_commandline` (`741-743`) copies `strlen(xen_deny()) + 1` (9 bytes) from the `"<denied>"` literal when denied; `xenver_varbuf_op()` copies `strlen(str)` bytes (`544, 559`) or `xen_build_id_len` bytes (`518`, dom0-only via `xsm_xen_version`).
- Leads produced: none.

### (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked: `xen/include/hypercall-defs.c:249`, `xen/common/kernel.c:566-759`, and all callers of `version.c` functions across `xen/arch/x86/pv/`, `xen/arch/x86/hvm/`, and `xen/common/`.
- `hypercall-defs.c:249` routes `xen_version` to `do_xen_version` identically for PV, HVM, PVH, and compat (`do do do do do`). None of the functions in `xen/common/version.c` depend on guest bitness, PV/HVM/PVH mode, or other vCPUs' state.
- Leads produced: none.

### (k) XSM checks for stub domains and driver domains
- Checked: `xen/include/xsm/dummy.h:752-777` (`xsm_xen_version`) and `xen/common/kernel.c:566-759`, `xen/common/sysctl.c:45`, `xen/common/hypfs.c:687`.
- Under Qubes defaults (`CONFIG_XSM` is not set), `xsm_xen_version()` allows any guest (`XSM_HOOK` / unconditional 0) to call `XENVER_version`, `XENVER_extraversion`, `XENVER_extraversion2`, `XENVER_compile_info`, `XENVER_changeset`, `XENVER_changeset2`, which invoke the compile-time getters in `version.c`. `XENVER_build_id` and `XENVER_commandline`/`XENVER_commandline2` hit `default: XSM_PRIV`, returning `-EPERM` (or `"<denied>"` for legacy `XENVER_commandline`) for unprivileged guests, stub domains, and driver domains.
- `hypfs` (`buildinfo_init` leaves) is gated by `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687`.
- `XEN_SYSCTL_debug_keys` (`print_version`) and `XEN_SYSCTL_livepatch_op` (`xen_build_id_check`, not built) are gated by `xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:45`.
- No stub domain (`XSM_DM_PRIV`) or driver domain privilege bypass exists in this chunk.
- Leads produced: none.

### (l) Chunk's own XSA history
- Checked: `/srv/lanes/xenwave/xsa-history.tsv` and `git log` of `xen/common/version.c` in `/srv/qubes-lab/repos/xen`.
- `xsa-history.tsv` lists `-` (no historical XSAs) for `xen/common/version.c`.
- Recent upstream commits (`bfb57fecdc`, `a8dc4ec942`, `f951de9a3b`, `b1da8a6bd2`, `5b28c0efc1`) are cleanups/MISRA assertions and replacing `xen_build_id_check()` with `is_gnu_build_id()`.
- Leads produced: none.
