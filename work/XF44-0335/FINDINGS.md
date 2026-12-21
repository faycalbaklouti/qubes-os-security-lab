No leads

## Why no leads were reported

- **Class check across all 22 functions (358 lines):**
  - 3 functions were moved out of `BOOT` (documented in `CLASS.md`):
    - `xen/arch/x86/include/asm/guest/hyperv.h:hv_scale_tsc` (`BOOT` -> `G`): inlined into `trc_val()` (`xen/arch/x86/hvm/viridian/time.c:88`) and directly reachable by every HVM qube under Qubes defaults (`<viridian/>` in `templates/libvirt/xen.xml:83` enables `HVMPV_base_freq | HVMPV_time_ref_count`).
    - `xen/arch/x86/include/asm/guest/hypervisor.h:hypervisor_flush_tlb` (`BOOT` -> `G`): inlined into `flush_area_mask()` (`xen/arch/x86/smp.c:281`), reachable by guest multi-CPU TLB flushes when `cpu_has_hypervisor` is true (skipped on bare metal).
    - `xen/arch/x86/include/asm/guest/xen-hcall.h:xen_hypercall_shutdown` (lines 192-196, `BOOT` -> `D0`): inlined into `__machine_halt()` and `machine_restart()` (`xen/arch/x86/shutdown.c:126,641`), both dom0/panic paths gated by `reboot_type == BOOT_XEN` (unreachable when `CONFIG_XEN_GUEST` is unset).
  - The remaining 19 functions are either boot-only stubs (`hypervisor_probe`, `hypervisor_setup`, `hypervisor_ap_setup`, `hypervisor_e820_fixup` in `hypervisor.h`, all returning constant `NULL`/`0`/no-op under `!CONFIG_GUEST`) or not compiled in the Qubes `r44` build (15 functions: `hyperv_probe`, `hypervisor_resume`, all 12 `#ifdef CONFIG_XEN_GUEST` wrappers in `xen-hcall.h`, and dead-code-eliminated `xen_hypercall_console_write` stub in `xen-hcall.h:186-190`).
- **Bug-class pass (items a-l in `CHECKLIST.md`) and code-note pass:**
  - `hv_scale_tsc()` performs a single x86-64 `mulq %[scale]` (`+a`, `=d`, `rm`) and returns `result + offset` (unsigned 64-bit modular addition). It cannot trap, has no undefined behavior, accesses no memory, and has valid inline assembly constraints.
  - `hypervisor_flush_tlb()` ignores all arguments and returns constant `-EOPNOTSUPP`.
  - All `ASSERT_UNREACHABLE()` stubs are unreachable under `!CONFIG_GUEST` / `!CONFIG_XEN_GUEST` and compile to no-ops in Qubes release builds (`NDEBUG`).
  - Inspection of the non-built `#ifdef CONFIG_XEN_GUEST` macros and inline wrappers in `xen-hcall.h` found no clear memory-safety bug (`code-note`) and confirmed that the XSA-466/XSA-469 `ALTERNATIVE_2` hypercall fix (`ef30ffe0a0f7`) is complete across `_hypercall64_{1..4}`.
- **Upstream and `r43` comparison:**
  - All three headers in `r44` are byte-identical to newest upstream `xen` (`ssh aws` `/srv/qubes-lab/repos/xen` at `119f9b8f47`).
  - Compared to `r43`, `hypervisor.h` and `xen-hcall.h` are byte-identical, and `hyperv.h` differs only in literal suffix casing on line 14 (`1ull` -> `1ULL` in `HV_HCALL_MFN`, commit `8d061c5b7a`).
