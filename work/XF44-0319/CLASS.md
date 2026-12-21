# Class Check — X44-0319

Class changes: **0** (none of the 14 functions moved to `G` or another class; all 14 remain `BOOT`).

## Per-file class verification

### `xen/arch/x86/boot/reloc.c` (8 functions — `BOOT`, unchanged)

- `alloc_mem`, `zero_mem`, `copy_mem`, `copy_string`, `mbi_reloc`, `mbi2_reloc`, `reloc`: called solely from `xen/arch/x86/boot/head.S:517` (`trampoline_setup`) once on the BSP in 32-bit unpaged mode before paging or domain creation. Linked into `.init.text` (`built-in-32.S`) and reclaimed after boot. No guest, stubdom, driver-domain, or post-boot dom0 path can reach them.
- `pvh_info_reloc`: guarded by `if ( IS_ENABLED(CONFIG_PVH_GUEST) )` at `reloc.c:363`. In Qubes `r44/xen/.config`, `CONFIG_XEN_GUEST` is unset, which disables `CONFIG_PVH_GUEST` (`xen/arch/x86/Kconfig:279-282`), so `pvh_info_reloc` is eliminated at compile time (`not-built`). Even when enabled, it runs only at early boot via `head.S:517`.

### `xen/arch/x86/boot/trampoline.S` (6 symbols — `BOOT`, unchanged)

- `trampoline_boot_cpu_entry` (`165-253`): jumped to once on the BSP at early boot via `head.S:701,711`. Low-memory pages past the permanent 4 KB trampoline page are unmapped by `zap_low_mappings()` (`xen/arch/x86/x86_64/mm.c:720-731`) and the `.init.text` copy is freed after boot.
- `trampoline_perm_end` (`158`, assembler range `165-253`): non-callable linker boundary label marking the end of the permanent 4 KB trampoline page, checked only by `xen/arch/x86/xen.lds.S:433`.
- `entry_SIPI16` (`48-58`), `trampoline_start` (`48-58`, alias at `head.S:713`), `trampoline_protmode_entry` (`63-110`), `start64` (`115-116`): executed at boot (BSP via `trampoline_boot_cpu_entry`, APs via `setup.c:2150` -> `cpu_up`) and post-boot only on AP bringup through `do_boot_cpu()` (`xen/arch/x86/smpboot.c:570`). Every post-boot caller is restricted to dom0 via `XSM_PRIV` (`is_control_domain(current->domain)` in `xen/include/xsm/dummy.h:97-99`):
  - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:248`, `xsm_platform_op(XSM_PRIV, op->cmd)`): `XENPF_cpu_online` (`:734` -> `cpu_up_helper`), `XENPF_core_parking` (`:795` -> `core_parking_helper`), `XENPF_enter_acpi_sleep` (`:501` -> `acpi_enter_sleep` -> `enter_state` -> `enable_nonboot_cpus`).
  - `do_sysctl()` (`xen/common/sysctl.c:45`, `xsm_sysctl(XSM_PRIV, op)`): `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:115` -> `cpu_up_helper` / `smt_up_down_helper`).
  - `pv_shim_cpu_up()` (`xen/arch/x86/pv/shim.c:866`) is not compiled under Qubes (`!CONFIG_XEN_GUEST` disables `CONFIG_PV_SHIM`).
  - Low-memory trampoline pages cannot be written by guests, stub domains, or driver domains (`assign_io_page()` for `< 1 MB` in `xen/arch/x86/mm.c:294-295`, `remove_xen_ranges()` in `xen/arch/x86/setup.c:2274-2275`, and RX identity mapping in `idle_pg_table` in `xen/arch/x86/x86_64/mm.c:729-730`).
  - These four symbols remain in `BOOT`, matching `scope.tsv`'s `BOOT` classification of `xen/arch/x86/smpboot.c` and `xen/arch/x86/boot/wakeup.S`.
