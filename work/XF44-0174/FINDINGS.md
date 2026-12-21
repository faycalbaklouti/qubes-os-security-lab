# Findings — X44-0174 (`xen/include/xsm/xsm.h:1-775`)

No leads.

## Why the bug-class pass found nothing

Under Qubes OS defaults (`r44/xen/.config`), `# CONFIG_XSM is not set` and `CONFIG_HAS_DEVICE_TREE_DISCOVERY` is unset on x86. As a result:

- **89 of the 92 functions** (`xsm_set_system_active` through `xsm_argo_send` at lines 198-698, plus `flask_init` at lines 728-732 and `silo_init` at lines 743-746) sit inside `#ifdef CONFIG_XSM` (line 192) and are completely excluded from compilation. Each wrapper in lines 198-698 is a single-statement `alternative_call()` / `alternative_vcall()` forwarding helper into `struct xsm_ops`, and all 87 fields in `struct xsm_ops` (lines 53-190) match their wrappers and `<xsm/dummy.h>` 1-to-1 with no missing hooks, no arithmetic or memory accesses, and balanced `#ifdef` guards.
- **2 of the 92 functions** (`xsm_dt_init` at lines 762-765 and `has_xsm_magic` at lines 767-770) sit inside `#ifdef CONFIG_HAS_DEVICE_TREE_DISCOVERY` (line 761) and are not compiled on x86.
- **1 of the 92 functions** (`xsm_multiboot_init` at lines 755-758, under `#else /* CONFIG_XSM */` and `#ifdef CONFIG_MULTIBOOT`) is the sole compiled function in `xen/include/xsm/xsm.h` (`built=yes`, DWARF in `xen/arch/x86/setup.c`). Its entire body is `return 0;`, and its only caller is `__start_xen()` (`xen/arch/x86/setup.c:1966`) during early host boot before any domain exists.
- The active XSM policy checks under Qubes defaults come from `xen/include/xsm/dummy.h` (included at `xsm.h:751`, reviewed separately in chunk `X44-0173`). Auditing all x86/common callers of the 87 `xsm_*` hooks and all three historical XSAs touching `xsm.h` (`XSA-295`, `XSA-492`, `XSA-499`) found all fixes complete in `r44` and no guest-, stubdom-, or driver-domain-triggerable defect in `xsm.h`.

## `scope.tsv` reachability note and class check

`scope.tsv` classifies `xen/include/xsm/xsm.h` as `class = G` with note:
> `XSM hooks; with XSM off the dummy policy in dummy.h decides which domain may make each call`

Checked against `r44`:
- The note is accurate that with XSM off, `<xsm/dummy.h>` (included at `xsm.h:751`) supplies the active hooks.
- The `G` class is overly broad for `xen/include/xsm/xsm.h` itself: 91 of its 92 functions are not compiled in the Qubes build (`# CONFIG_XSM is not set` excludes 89; `CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset on x86 excludes 2), and the only compiled function (`xsm_multiboot_init`, lines 755-758) is called solely from early host boot (`xen/arch/x86/setup.c:1966`, `__start_xen`) and unconditionally returns `0`. No HVM/PVH qube, stub domain, or driver domain reaches any compiled code in `xen/include/xsm/xsm.h`; its compiled footprint is `BOOT` only (while the guest-reachable dummy policy functions live in `xen/include/xsm/dummy.h`, chunk `X44-0173`).

## Comparison with `r43`

Diffing `trees/r43/xen/include/xsm/xsm.h` against `trees/r44/xen/include/xsm/xsm.h` shows the same `#ifdef CONFIG_XSM` / `#else` structure with only minor delta: `r43` lacks `xsm_get_domain_state` and the `CONFIG_SYSCTL` guard around `xsm_sysctl`, retains the removed `xsm_profile` (`xenoprof`), uses `CONFIG_MEM_ACCESS` instead of `CONFIG_VM_EVENT` and `CONFIG_HAS_DEVICE_TREE` instead of `CONFIG_HAS_DEVICE_TREE_DISCOVERY`, and gives `xsm_multiboot_init` the older `(module_map, mbi, mods)` signature (still returning `0` unconditionally in the `!CONFIG_XSM` branch). No defects appear in `r43`'s copy either.
