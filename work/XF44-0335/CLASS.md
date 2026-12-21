# Class changes for X44-0335

Chunk `X44-0335` (`xen/arch/x86/include/asm/guest/hyperv.h`, `xen/arch/x86/include/asm/guest/hypervisor.h`, `xen/arch/x86/include/asm/guest/xen-hcall.h`) was classed `BOOT` by the setup lane. Checking every compiled caller (`meta/r44/build/dwarf-functions.tsv:3898-3904`, `xenidx.py`, and full tree grep) moves 3 of the 22 functions out of `BOOT`. The other 19 functions stay `BOOT` (4 boot-only stubs in `hypervisor.h` and 15 functions not built under the Qubes `r44` config where `CONFIG_GUEST`, `CONFIG_HYPERV_GUEST`, `CONFIG_XEN_GUEST`, and `CONFIG_PV_SHIM` are not set).

## 1. `xen/arch/x86/include/asm/guest/hyperv.h:hv_scale_tsc` (lines 26-42): `BOOT` -> `G`

- Compiled into `xen/arch/x86/hvm/viridian/time.c` (class `G`, verified in `meta/r44/build/dwarf-functions.tsv:3898`). Its other call site, `read_hyperv_timer()` in `xen/arch/x86/time.c:898`, is inside `#ifdef CONFIG_HYPERV_GUEST` and not compiled in Qubes.
- Reachable by every HVM qube under Qubes OS defaults:
  - `qubes-core-admin/templates/libvirt/xen.xml:79-84` emits `<viridian/>` whenever `vm.virt_mode != 'pv'`.
  - `tools/libs/light/libxl_x86.c:317-326,352-360,471-473` translates `viridian=true` on `LIBXL_DOMAIN_TYPE_HVM` into `HVM_PARAM_VIRIDIAN` including `HVMPV_base_freq | HVMPV_time_ref_count`.
  - Guest path 1 (default Qubes HVM): HVM guest executes `RDMSR HV_X64_MSR_TIME_REF_COUNT` (`0x40000020`) -> `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3539`) -> `guest_rdmsr()` (`xen/arch/x86/msr.c:278`) -> `guest_rdmsr_viridian()` (`xen/arch/x86/hvm/viridian/viridian.c:431`) -> `viridian_time_rdmsr()` (`xen/arch/x86/hvm/viridian/time.c:461`) -> `time_ref_count()` (`:122`) -> `trc_val()` (`:88`) -> `hv_scale_tsc(tsc, scale, offset)`.
  - Guest-controlled input: HVM guest sets arbitrary 64-bit `tsc` via `WRMSR MSR_IA32_TSC` -> `hvm_msr_write_intercept()` (`xen/arch/x86/hvm/hvm.c:3688`) -> `hvm_set_guest_tsc_msr()` (`:421`), read back by `hvm_get_guest_tsc()` in `trc_val()` (`time.c:85`).
  - Additional paths: `WRMSR HV_X64_MSR_STIMER{0..3}_{CONFIG,COUNT}` (`viridian_time_wrmsr` -> `start_stimer` -> `time_ref_count` -> `trc_val`) and `viridian_synic_poll` -> `viridian_time_poll_timers` -> `poll_stimer` -> `time_ref_count` -> `trc_val` when `HVMPV_stimer` is enabled, plus domain freeze/thaw (`xen/arch/x86/domain.c:987,993,999` -> `viridian_time_domain_freeze`/`thaw` -> `time_ref_count_freeze`/`thaw` -> `trc_val`).
- Full bug-class review (items a-l): `clean` (no leads).

## 2. `xen/arch/x86/include/asm/guest/hypervisor.h:hypervisor_flush_tlb` (lines 56-60): `BOOT` -> `G`

- Compiled into `xen/arch/x86/smp.c` (`flush_area_mask()`, line 281; class `G`, verified in `meta/r44/build/dwarf-functions.tsv:3901`).
- Reachable from guest-triggered multi-CPU TLB flushes whenever Xen runs under an outer hypervisor (`cpu_has_hypervisor` true, e.g. nested Qubes); skipped by `cpu_has_hypervisor` on bare-metal Qubes hosts:
  - PV stub domain: `do_mmuext_op` -> `MMUEXT_TLB_FLUSH_MULTI` (`xen/arch/x86/mm.c:3786`, `flush_tlb_mask(mask)`) or `MMUEXT_INVLPG_MULTI` (`xen/arch/x86/mm.c:3788`, `flush_tlb_one_mask(mask, op.arg1.linear_addr)` passing guest-controlled `va` after `__addr_ok` check and guest-derived `mask`) -> `flush_area_mask()` (`xen/arch/x86/smp.c:281`) -> `hypervisor_flush_tlb(mask, va, flags)`.
  - HVM/PVH qube: `guest_flush_tlb_mask()` (`xen/arch/x86/flushtlb.c:332`) -> `flush_mask()` -> `flush_area_mask()` -> `hypervisor_flush_tlb(mask, va, flags)`.
- Under the wave header rule (`README.md`: a header's inline takes the highest class of the compile units using it), this function belongs to `G` rather than `BOOT`.
- Full bug-class review (items a-l): `clean` (compiled as the `#else /* CONFIG_GUEST */` constant stub returning `-EOPNOTSUPP` without inspecting `mask`, `va`, or `flags`).

## 3. `xen/arch/x86/include/asm/guest/xen-hcall.h:xen_hypercall_shutdown` (lines 192-196): `BOOT` -> `D0`

- Compiled into `xen/arch/x86/shutdown.c` (class `D0`, verified in `meta/r44/build/dwarf-functions.tsv:3904`), not boot code:
  - `__machine_halt()` (`xen/arch/x86/shutdown.c:126`), called via `machine_halt()` from `hwdom_shutdown()` (`xen/common/shutdown.c:40`), `reboot_or_halt()` (`:23`), and `panic()` (`xen/drivers/char/console.c:1374`).
  - `machine_restart()` (`xen/arch/x86/shutdown.c:641`), called from `hwdom_shutdown()` (`xen/common/shutdown.c:50,56,61`), `reboot_or_halt()` (`:29`), `reboot_machine()` debug key (`xen/common/keyhandler.c:256`), and `panic()` (`xen/drivers/char/console.c:1376`).
- Both call sites require `reboot_type == BOOT_XEN`, which cannot occur when `CONFIG_XEN_GUEST` is unset (`#define xen_guest 0` in `xen/arch/x86/include/asm/guest/xen.h:34`, checked in `set_reboot_type()` at `shutdown.c:101` and `default_reboot_type()` at `shutdown.c:151`, with no `BOOT_XEN` entries in `reboot_dmi_table`). No guest path reaches `machine_halt()` or `machine_restart()` without first crashing Xen, and in release builds (`NDEBUG`) `ASSERT_UNREACHABLE()` is a no-op returning `0`.
- Verdict: `unreachable` (dom0 only; further dead under `!CONFIG_XEN_GUEST`).
