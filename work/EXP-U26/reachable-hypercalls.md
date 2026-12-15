# Hypercalls a Qubes device-model stubdomain can make (Xen 4.19.6-7, dummy XSM)

This is lane EXP-U26's first deliverable. It lists every hypercall in the PV64 column of `xen/include/hypercall-defs.c`, says whether the shipped Qubes R4.3 hypervisor builds it, and says what a device-model stubdomain may do with it on itself and on its target under the dummy XSM policy that Qubes uses (`# CONFIG_XSM is not set`).

Source: Xen `RELEASE-4.19.6` (`54ee7c511a`) plus the 80 patches of `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, version 4.19.6-7), applied in spec order with no failures (`logs/02-apply-qubes-queue.log`). Line numbers below are in that tree. Effective build options: `facts/02-build-config.txt`.

## Who the stubdomain is

- It is a PV domain. libxl builds it with `dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV` (`tools/libs/light/libxl_dm.c:2314`, `:2326`). Live on Qubes OS 4.3.2 (aws3 lab1 dom0, `xen-hypervisor-4.19.6-7.fc41`): `sys-usb-dm` (domid 3) has `/libxl/3/type = pv` and `target = 2`, and domain 2 is `sys-usb` with type `hvm` and `device-model-domid = 3` (`facts/01-stubdomain-is-pv.txt`).
- It is always 64-bit: `# CONFIG_PV32 is not set`, so no 32-bit PV guest can exist. None of the `compat_*` PV entry points (`compat_set_trap_table`, `compat_iret`, ...) are in `xen-syms`; the `compat_*` code that is built serves 32-bit HVM callers (`facts/02-build-config.txt`).
- `d->target` of the stubdomain is its HVM guest (set by dom0 with `XEN_DOMCTL_set_target`, `XSM_PRIV`, `common/domctl.c:524`).

## How the dummy policy decides

`xsm_default_action()` (`include/xsm/dummy.h:78-105`):

| Action | Allowed for the stubdomain when |
|---|---|
| `XSM_HOOK` | always (the caller's own checks decide) |
| `XSM_TARGET` | the object is the stubdomain itself, or its target |
| `XSM_DM_PRIV` | the object is its target |
| `XSM_XS_PRIV` | never (it is not the xenstore domain) |
| `XSM_PRIV` | never (it is not the control domain) |

The 89 call sites with their default actions are in `logs/04-xsm-callsites.txt`.

## The table

"Self" means the stubdomain acting on itself. "Target" means acting on its HVM guest. "Reviewed by" names who owns the code review: this lane (U26), the running lanes EXP-U19 (memory, event channels, HVMOP, dm_op) and EXP-U24 (XSA completeness), or earlier records (TCB = tracker `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`; adv 37 = advisory 37; s1b = ledger `s1b-xen-deep-subsystems-coverage.md`).

| # | Hypercall | Built | PV64 handler | Gate for a PV domU (dummy XSM + handler checks) | Self | Target | Reviewed by |
|---|---|---|---|---|---|---|---|
| 0 | `set_trap_table` | yes | `do_set_trap_table` `pv/callback.c:340` | none: edits `current`'s own `trap_ctxt` | yes | no | U26 |
| 1 | `mmu_update` | yes | `do_mmu_update` `mm.c:3989` | `xsm_mmu_update(XSM_TARGET)` on the page-table owner and the page owner (`mm.c:4103`); `xsm_priv_mapping(XSM_TARGET)` when a PTE maps another domain's frame (`mm.c:982`); a HAP (HVM/PVH) page-table owner is refused with `-EOPNOTSUPP` (`mm.c:4090-4092`); `MMU_MACHPHYS_UPDATE` refuses a translated owner (`mm.c:4227-4231`) | yes | maps the target's frames into its own page tables (`foreigndom` = target); target as page-table owner `-EOPNOTSUPP`, live; M2P update for target `-EINVAL`, live | U26 |
| 2 | `set_gdt` | yes | `do_set_gdt` `pv/descriptor-tables.c:116` | none (own vCPU) | yes | no | U26 |
| 3 | `stack_switch` | yes | `do_stack_switch` `pv/misc-hypercalls.c:158` | none (own vCPU) | yes | no | U26 |
| 4 | `set_callbacks` | yes | `do_set_callbacks` `pv/callback.c:170` | none (own vCPU) | yes | no | U26 |
| 5 | `fpu_taskswitch` | yes | `do_fpu_taskswitch` `pv/misc-hypercalls.c:31` | none (own vCPU) | yes | no | U26 |
| 6 | `sched_op_compat` | yes | `do_sched_op_compat` `compat.c:31` | own domain only | yes | no | U26 |
| 7 | `platform_op` | yes | `do_platform_op` `platform_hypercall.c:217` | `xsm_platform_op(XSM_PRIV)` (`:229`) | no | no | not reachable |
| 8, 9 | `set_debugreg`, `get_debugreg` | yes | `pv/misc-hypercalls.c:14`, `:19` | none (own vCPU) | yes | no | U26 |
| 10 | `update_descriptor` | yes | `do_update_descriptor` `pv/descriptor-tables.c:291` | none (own frames) | yes | no | U26 |
| 12 | `memory_op` | yes | `do_memory_op` `common/memory.c:1401`; `arch_memory_op` `mm.c:4760`; `subarch_memory_op` `x86_64/mm.c:933` | per sub-op: `XSM_TARGET` (exchange, add_to_physmap, reservations, `XENMEM_set_memory_map` `mm.c:4782`), `XSM_DM_PRIV` (`acquire_resource` `memory.c:1288`), `XSM_PRIV` (claim, machine memory map, PoD target); Qubes `XENMEM_get_mfn_from_pfn` is hardware-domain only (`mm.c:4715`) | yes | yes (`XSM_TARGET`/`XSM_DM_PRIV` sub-ops) | EXP-U19 (`memory.c`); U26 for `arch_memory_op`/`subarch_memory_op` |
| 13 | `multicall` | yes | `do_multicall` `common/multicall.c:36` | wrapper; each entry is checked as its own hypercall | yes | as the wrapped call | U26 |
| 14 | `update_va_mapping` | yes | `do_update_va_mapping` `mm.c:4574` | own page tables; `xsm_update_va_mapping(XSM_TARGET)` (`mm.c:4488`) | yes | no | U26 |
| 15 | `set_timer_op` | yes | `do_set_timer_op` `common/sched/core.c:2011` | none (own vCPU) | yes | no | U26 (trivial) |
| 16 | `event_channel_op_compat` | yes | `compat.c:53` | wrapper of `event_channel_op` | yes | as #32 | EXP-U19 |
| 17 | `xen_version` | yes | `do_xen_version` `common/kernel.c:505` | `xsm_xen_version(XSM_OTHER)`: version, platform parameters, features, extraversion, compile info, capabilities, changeset, page size, guest handle for all; others `XSM_PRIV` | yes | no | not in scope (read-only data) |
| 18 | `console_io` | yes | `do_console_io` `drivers/char/console.c:706` | `xsm_console_io(XSM_OTHER)`: only `d->is_console` or control domain (`CONFIG_VERBOSE_DEBUG` is off) | no | no | not reachable |
| 19 | `physdev_op_compat` | yes | `compat.c:18` | wrapper of `physdev_op` | yes | as #33 | U26 |
| 20 | `grant_table_op` | yes | `do_grant_table_op` `common/grant_table.c:3698` | grant-based (`XSM_HOOK` map/copy, `XSM_TARGET` setup/query) | yes | `XSM_TARGET` setup/query on target | TCB (`grant_table.c`); U26 for `pv/grant_table.c` |
| 21 | `vm_assist` | yes | `do_vm_assist` `common/domain.c:2075` | own domain | yes | no | U26 (small) |
| 22 | `update_va_mapping_otherdomain` | yes | `do_update_va_mapping_otherdomain` `mm.c:4586` | `xsm_update_va_mapping(XSM_TARGET)` on the page owner; writes the caller's own page tables | yes | maps a target frame into its own page tables | U26 |
| 23 | `iret` | yes | `do_iret` `pv/iret.c:52` | none (own vCPU) | yes | no | U26 |
| 24 | `vcpu_op` | yes | `do_vcpu_op` `x86/domain.c:1576` (+ `common/domain.c`) | own vCPUs | yes | no | s1 (`VCPUOP_*`); U26 for the PV parts |
| 25 | `set_segment_base` | yes | `do_set_segment_base` `pv/misc-hypercalls.c:167` | none (own vCPU) | yes | no | U26 |
| 26 | `mmuext_op` | yes | `do_mmuext_op` `mm.c:3453` | page owner must be PV (`mm.c:3501-3505`), then `xsm_mmuext_op(XSM_TARGET)` (`mm.c:3507`); all sub-ops except pin/unpin and clear/copy need `currd == pg_owner` | yes | no: an HVM/PVH target is refused with `-EINVAL`, live | U26 |
| 27 | `xsm_op` | yes | dummy `xsm_do_xsm_op` | returns `-ENOSYS` (`include/xsm/dummy.h:437-440`) | no | no | not reachable |
| 28 | `nmi_op` | yes | `do_nmi_op` `pv/callback.c:429` | none: sets own NMI trap entry (`pv/callback.c:17-41`) | yes | no | U26 |
| 29 | `sched_op` | yes | `do_sched_op` `common/sched/core.c:1874` | own domain; `SCHEDOP_remote_shutdown` is `XSM_DM_PRIV` (`:1955`); `SCHEDOP_pin_override` hardware domain only (`:1983`) | yes | can shut down its target | not in scope (shutdown of own target is by design) |
| 30 | `callback_op` | yes | `do_callback_op` `pv/callback.c:132` | none (own vCPU) | yes | no | U26 |
| 31 | `xenoprof_op` | yes (`CONFIG_XENOPROF=y`) | `do_xenoprof_op` `common/xenoprof.c:724` | `xsm_profile(XSM_HOOK)` (`:740`), so the handler's own checks decide (non-privileged op list, profiler roles set by dom0) | see review | no | U26 |
| 32 | `event_channel_op` | yes | `do_event_channel_op` `common/event_channel.c:1278` | per sub-op (`XSM_TARGET` alloc_unbound/status/reset, `XSM_HOOK` bind/send) | yes | `XSM_TARGET` sub-ops | EXP-U19 (`event_channel.c`, `event_fifo.c`); U26 for `event_2l.c` |
| 33 | `physdev_op` | yes | `do_physdev_op` `physdev.c:165` | own-IRQ sub-ops for any domain; `map_pirq`/`unmap_pirq` `XSM_DM_PRIV` on the target (`physdev.c:108`, `:141`); APIC, PCI and GSI setup `XSM_PRIV` | yes | map/unmap pirqs of its target | U26 |
| 34 | `hvm_op` | yes | `do_hvm_op` `hvm/hvm.c:5088` | `XSM_TARGET` param get/set and mem-type ops on the target; altp2m `XSM_PRIV`/`XSM_OTHER` | no (PV self is not HVM) | yes | EXP-U19 |
| 35 | `sysctl` | yes | `do_sysctl` `common/sysctl.c:32` | `xsm_sysctl(XSM_PRIV)` (`:45`) | no | no | not reachable |
| 36 | `domctl` | yes | `do_domctl` `common/domctl.c:323` | `XSM_PRIV`, except `XSM_DM_PRIV` on the target for `bind_pt_irq`, `unbind_pt_irq`, `ioport_mapping`, `memory_mapping` (`x86/domctl.c:542`, `:580`, `:630`, `common/domctl.c:433`) and `XSM_XS_PRIV` `getdomaininfo` | no | the four DM sub-ops | adv 37, s1b |
| 37 | `kexec_op` | no (`# CONFIG_KEXEC`) | - | - | - | - | not built |
| 38 | `tmem_op` | no | `-` in every column | - | - | - | not built |
| 39 | `argo_op` | no (`# CONFIG_ARGO`) | - | - | - | - | not built |
| 40 | `xenpmu_op` | yes | `do_xenpmu_op` `cpu/vpmu.c:638` | `-EOPNOTSUPP` unless booted with `vpmu=` (`opt_vpmu_enabled`, `:647`); Qubes doesn't set it | no (default) | no | not reachable by default |
| 41 | `dm_op` | yes (`CONFIG_IOREQ_SERVER`) | `do_dm_op` `common/dm.c:22` | `xsm_dm_op(XSM_DM_PRIV)` (`hvm/dm.c:362`) | no | yes | EXP-U19 |
| 42 | `hypfs_op` | yes (`CONFIG_HYPFS`) | `do_hypfs_op` `common/hypfs.c:678` | `xsm_hypfs_op(XSM_PRIV)` (`:686`) | no | no | not reachable |
| 48 | `mca` | yes | `do_mca` `cpu/mcheck/mce.c:1341` | `xsm_do_mca(XSM_PRIV)` (`:1366`) | no | no | not reachable (U26 checks the gate) |
| 49 | `paging_domctl_cont` | yes | `do_paging_domctl_cont` `mm/paging.c:748` | `xsm_domctl(XSM_OTHER)` → `XSM_PRIV` (`:766`) | no | no | not reachable |

Hypercall numbers without an entry in the table (11, 43-47, 50-63) go to the dispatcher's default `-ENOSYS` path (checked in `pv/hypercall.c`, see `covered-clean.md`).

## Live check of the gates (shipped binary)

An unprivileged PV64 XTF domain (`xtf/expu26-pvprobe`) called each gate on the shipped `xen-hypervisor-4.19.6-7.fc41` in a private nested Qubes OS 4.3.2 lab on aws3 (KSM on at L0), once without a target, once naming a paused PVH domain it was not the device model of (`mode=nodm`), and once after dom0 made it that domain's device model with `XEN_DOMCTL_set_target` (`mode=dm`, `bin/expu26-settarget`). All three runs ended `Test result: SUCCESS` (every return code matched the column above): `lab/13-pvprobe-final/run.log`. The no-target run also passed on bare-metal perf3bm (real Xen 4.19.6-7, KSM off): `lab/15-perf3bm-baremetal.log`.

| Call | no target | not my target | my target (`set_target`) |
|---|---|---|---|
| `update_va_mapping_otherdomain` (map a target frame) | - | `-EPERM` | `0` |
| same, naming dom0 | - | `-EPERM` | `-EPERM` |
| `mmuext_op` `PIN_L1_TABLE`, foreign = target / dom0 | - | `-EINVAL` / `-EPERM` | `-EINVAL` / `-EPERM` |
| `mmu_update` `MMU_MACHPHYS_UPDATE`, owner = target | - | `-EINVAL` | `-EINVAL` |
| `mmu_update`, page-table owner = target | - | `-EOPNOTSUPP` | `-EOPNOTSUPP` |
| `physdev_op` `map_pirq` on target (GSI 9) | - | `-EPERM` | `-EINVAL` (XSM passes; it holds no such pirq) |
| `memory_op` `XENMEM_set_memory_map`, target / dom0 | - | `-EPERM` / `-EPERM` | `0` / `-EPERM` |
| `physdev_op` `map_pirq`, `DOMID_SELF`; `apic_read` | `-EPERM`; `-EPERM` | same | same |
| `mca`, `platform_op`, `sysctl`, `hypfs_op`, `console_io` | `-EPERM` each | same | same |
| `xenpmu_op` init; `xsm_op` | `-EOPNOTSUPP`; `-ENOSYS` | same | same |
| `xenoprof_op` init / reserve / get_buffer / enable / disable | `-ENODEV` nested (`0`, `num_events=8` on perf3bm) / `-EPERM` / `0` / `-EPERM` / `-EPERM` | same | same |
| non-canonical `set_trap_table`, `set_segment_base`, `callback_op`; `SET_LDT` 8193; misaligned `update_descriptor` | `-EINVAL` each | same | same |

## What this means for the review

- PV-only code the stubdomain reaches on itself: trap, callback, NMI and `iret` handling; GDT/LDT and descriptor updates; debug registers; segment bases and stack switch; FPU task switch; the PV MMU (`mmu_update`, `mmuext_op`, `update_va_mapping*`, page-type validation); PV grant mappings; PV page-fault, invalid-opcode and privileged-instruction emulation (`emul-priv-op.c` is in the TCB audit); `xenoprof_op` non-privileged sub-ops.
- PV code the stubdomain reaches on its target: foreign frames in `mmu_update`/`update_va_mapping_otherdomain`/`mmuext_op` (`XSM_TARGET`), `physdev_op` `map_pirq`/`unmap_pirq` (`XSM_DM_PRIV`), plus the non-PV-specific `dm_op`, `hvm_op`, `memory_op`, the four DM domctls and `SCHEDOP_remote_shutdown`.
- Not reachable from a stubdomain under the dummy policy: `platform_op`, `console_io`, `sysctl`, most of `domctl`, `hypfs_op`, `mca`, `paging_domctl_cont`, `xsm_op`, and `xenpmu_op` (vPMU off by default). vMCE MSR emulation is reached through guest RDMSR/WRMSR, not a hypercall (PV via `emul-priv-op.c`, HVM/PVH via the VMX/SVM MSR intercepts).
