# XV-001B: similar code and variants for leads of XF44-0001 through XF44-0010

All 14 leads were non-refuted, so I ran `xenidx.py similar` (9 distinct functions covering all 14 leads, including callee `pt_irq_create_bind`) and 28 `xenidx.py query` searches (two per lead) against `r44` (`-k 12`, `XENIDX_THREADS=4`), 37 runs in total, saved verbatim in `xenidx-runs.txt`. I read the top hits of every run and supplemented them with source greps over callers of `page_get_owner_and_reference()`, `unmap_mmio_regions()`, `old_guest_table`, `hypercall_create_continuation()`, and `XENMEM_*`.

Five new locations came out of this pass, listed first, followed by the hits checked and set aside.

## LEAD V-001B-01 | xen/common/domctl.c:492 | do_domctl() pre-XSM checks in XEN_DOMCTL_set_target, XEN_DOMCTL_iomem_permission, XEN_DOMCTL_memory_mapping, and XEN_DOMCTL_get_device_group leak live domids, domain types, and per-domain IOMMU status

VERDICT V-001B-01: confirmed-source

Variant of `X44-0005-05` found via `arch_do_domctl` similar hit `do_domctl` and query `X44-0005-05a` (`do_domctl`, `iommu_do_domctl`).

All four sub-ops are dispatched in `do_domctl()` (`xen/common/domctl.c:377-534`) **before** `xsm_domctl(XSM_PRIV, d, op)` (`550`), and reachable by any unprivileged HVM, PVH, or PV64 guest (`xen/include/hypercall-defs.c:278`):

- `XEN_DOMCTL_set_target` (`xen/common/domctl.c:490-504`): resolves `e = get_domain_by_id(op->u.set_target.target)` and returns `-ESRCH` (non-existent `target`), `-EINVAL` (`d == e`), or `-EOPNOTSUPP` (`!is_hvm_domain(e)`) before calling `xsm_set_target(XSM_PRIV, d, e)` (`503`). Passing any live `op->domain` (e.g. `0`) and sweeping `target` enumerates every live domid and distinguishes PV vs HVM/PVH domains.
- `XEN_DOMCTL_iomem_permission` (`406`) and `XEN_DOMCTL_memory_mapping` (`436-439`): range-wrap / `paddr_bits` checks return `-EINVAL` before `xsm_iomem_permission` (`409`) / `xsm_iomem_mapping` (`441`), bypassing `do_domctl:372`'s `-EPERM` hiding of missing `op->domain`.
- `XEN_DOMCTL_get_device_group` (`common/domctl.c:531` -> `xen/drivers/passthrough/iommu.c:634`): `if ( !(d ? is_iommu_enabled(d) : iommu_enabled) ) return -EOPNOTSUPP;` runs before `xsm_get_device_group(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:1776`). Combined with `set_target` / `iomem_permission`, any unprivileged guest identifies which live qubes have an IOMMU / PCI passthrough enabled (`sys-net`, `sys-usb`).

Why no test is needed: straight-line code in `do_domctl()` and `iommu_do_domctl()` with deterministic return-code separation. Identical in `r43`, `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`. No XSA or tracker entry covers it.

## LEAD V-001B-02 | xen/arch/x86/physdev.c:347 | do_physdev_op() PHYSDEVOP_map_pirq and PHYSDEVOP_unmap_pirq return -ESRCH before XSM checks, leaking live domids to all HVM/PVH and PV64 guests

VERDICT V-001B-02: confirmed-source

Variant of `X44-0005-05` surfaced by query `X44-0005-05b` (`physdev_unmap_pirq`) and `hvm_physdev_op()` review.

`hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:74-76`) forwards `PHYSDEVOP_map_pirq` and `PHYSDEVOP_unmap_pirq` unconditionally for all HVM and PVH guests, and PV64 guests invoke `do_physdev_op()` directly. In `do_physdev_op()` (`xen/arch/x86/physdev.c:347-352,370-375`), both sub-ops call `d = rcu_lock_domain_by_any_id(domid); ret = -ESRCH; if ( !d ) break;` before calling `physdev_map_pirq()` / `physdev_unmap_pirq()`, which enforce `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112`) / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:145`) and return `-EPERM` for any live foreign domain. Thus every unprivileged guest can sweep `domid = 0..32751` and distinguish live domains (`-EPERM`) from non-existent domains (`-ESRCH`).

Why no test is needed: straight-line dispatch with deterministic `-ESRCH` vs `-EPERM` return codes. Identical in `r43` (`physdev.c:337`), `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8` (`physdev.c:351,374`). No XSA or tracker entry covers it.

## LEAD V-001B-03 | xen/common/domctl.c:421 | XEN_DOMCTL_iomem_permission(allow=0) revokes d->iomem_caps without unmapping active p2m_mmio_direct BAR mappings created by XEN_DOMCTL_memory_mapping

VERDICT V-001B-03: needs-lab

Variant of `X44-0005-01` surfaced by query `X44-0005-01a` (`iomem_deny_access`) and `arch_do_domctl` similar hit `do_domctl`.

At `xen/common/domctl.c:421`, `XEN_DOMCTL_iomem_permission(allow=0)` calls `iomem_deny_access(d, mfn, mfn + nr_mfns - 1)` (`xen/include/xen/iocap.h:35-49`), which removes the range from `d->iomem_caps` and never calls `unmap_mmio_regions()`. Across the x86 hypervisor, `unmap_mmio_regions()` is called only from `XEN_DOMCTL_memory_mapping(add=0)` (`xen/common/domctl.c:467`), `vpci/header.c:90` (dom0 vPCI), and `dom0_build.c:71`. On PCI attach (`tools/libs/light/libxl_pci.c:1362`), `libxl` grants `iomem_permission(..., 1)` to both the HVM target and its PV64 stub domain, and QEMU in the stub domain maps the MMIO BAR into the target's host P2M via `XEN_DOMCTL_memory_mapping(add=1)`. On PCI detach (`libxl_pci.c:2107`), `libxl` revokes `iomem_permission(..., 0)` and relies on the stub domain to unmap. If a compromised stub domain omits `XEN_DOMCTL_memory_mapping(add=0)`, the target HVM domain retains live `p2m_mmio_direct` EPT/NPT mappings to the detached PCI device's MMIO BARs even after dom0 revokes `iomem_permission` and reassigns the device to dom0 or another qube.

Identical in `r43`, `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8` (`common/domctl.c:428`). No XSA or tracker entry covers it.

What a lab test should observe: Map a host MMIO page into an HVM domain with `XEN_DOMCTL_memory_mapping(add=1)`, then revoke `XEN_DOMCTL_iomem_permission(allow=0)` without calling `memory_mapping(add=0)`; confirm the HVM guest can still read and write the mapped hardware MMIO register through its existing `p2m_mmio_direct` EPT/NPT entry without faulting.

## LEAD V-001B-04 | xen/common/event_2l.c:37 | evtchn_2l_set_pending() and evtchn_2l_unmask() mutate global dummy_vcpu_info.evtchn_pending_sel across domains for vCPUs >= 32

VERDICT V-001B-04: needs-lab

Variant of `X44-0004-01` surfaced by `vcpu_mark_events_pending` similar hit rank 5 and query `X44-0004-01a` rank 3 (`evtchn_2l_set_pending`).

At `xen/common/event_2l.c:36-37` (`evtchn_2l_set_pending`) and `63-64` (`evtchn_2l_unmask`), Xen executes `guest_test_and_set_bit(d, port / BITS_PER_EVTCHN_WORD(d), &vcpu_info(v, evtchn_pending_sel))` before calling `vcpu_mark_events_pending(v)`. For any vCPU with `vcpu_id >= 32` whose `vcpu_info_area` is not registered, `v->vcpu_info_area.map == &dummy_vcpu_info` (`xen/common/domain.c:321`). Domain A sending a 2-level event to its vCPU `>= 32` permanently sets the bit for `port / 64` in the host-global `dummy_vcpu_info.evtchn_pending_sel`, causing `guest_test_and_set_bit()` to return `1` and suppress `vcpu_mark_events_pending()` for every other domain's unregistered vCPU `>= 32` on ports in that selector word. (Separately, `__update_vcpu_system_time()` at `xen/arch/x86/time.c:1765-1785` also writes to global `dummy_vcpu_info.time` locklessly across domains, though `vcpu_info_populate()` zeroes the page instead of copying `dummy_vcpu_info`.)

Identical in `r43` (`event_2l.c:37,64`), `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`. No XSA or tracker entry covers it.

What a lab test should observe: Same 33-vCPU two-domain setup as `X44-0004-01`; even if `evtchn_upcall_pending` were guarded, Domain A firing a 2-level event on port `p` to vCPU 32 sets bit `p/64` in global `dummy_vcpu_info.evtchn_pending_sel` and prevents `evtchn_2l_set_pending()` from invoking `vcpu_mark_events_pending()` for Domain B's vCPU 32 on ports in the same 64-port block.

## LEAD V-001B-05 | xen/arch/x86/lib/copy-unsafe.c:9 | copy_from_unsafe_ll() compiles the same copy-guest.c:50 .fixup xchg %%eax, %[aux] undeclared %rax clobber

VERDICT V-001B-05: code-note

Variant of `X44-0010-01` found by checking inclusions of `copy-guest.c` (`xen/arch/x86/lib/copy-unsafe.c:9-12`) and `copy-guest.c` similar hit `copy_from_unsafe`.

`copy-unsafe.c` defines `copy_from_guest_ll` as `copy_from_unsafe_ll` and `#include "copy-guest.c"`, compiling the identical `.fixup` `xchg %%eax, %[aux]` constraint bug into `copy-unsafe.o` (`build-r44/xen/arch/x86/lib/copy-unsafe.o` `.fixup` emits `87 c0: xchg %eax,%eax; 31 c0: xor %eax,%eax`). Like `copy_from_guest_ll`, `%rax` is dead immediately after the inline asm (`mov %ecx, %eax; jmp __x86_return_thunk`), and in `r44` `copy_from_unsafe()` is only called with constant `n=1` from `do_invalid_op()` (`traps.c:1353`, using `get_unsafe_size`), so `copy_from_unsafe_ll` is not even linked into `r44` `xen-syms` (`r43` links it via `usercopy.c:145` with the same dead `%rax`). Harmless in the shipped non-LTO build.

---

## Hits checked and set aside

- **X44-0002-01 (`arch_domain_soft_reset` lock order / skipped unmap)**:
  - `domain_soft_reset()` (`xen/common/domain.c:1798-1803`) calls `unmap_guest_area()` for `vcpu_info_area` and `runstate_guest_area` unconditionally and without holding `p2m_lock`.
  - `map_guest_area()` (`xen/common/domain.c:1875-1921`) calls `check_get_page_from_gfn()` (which acquires and releases `p2m_lock` before returning) strictly **before** `domain_lock(d)` (`1907`), so it never nests the two locks.
  - `pv/shim.c:394-396` (`pv_shim` soft reset, not built in Qubes) unmaps all three guest areas without holding `p2m_lock`.
  - `unmap_guest_page()` in `event_fifo.c` and `hvm_unmap_guest_frame()` / `viridian_unmap_guest_page()` do not take `domain_lock` under `p2m_lock`.
- **X44-0002-02 (`page_get_owner_and_reference` unchecked)**:
  - Grepped every caller of `page_get_owner_and_reference()` across all of `xen/` (18 call sites): every other x86 and common caller (`mm/p2m.c:366`, `mm.c:873,2565,4396`, `hvm/emulate.c:193`, `asm/p2m.h:1072`, `pv/ro-page-fault.c:398`, `grant_table.c:1149,2870,3622`, `page_alloc.c:1770`) checks the returned `owner` before calling `put_page()` or proceeding. `arch_domain_soft_reset()` was the sole unchecked caller.
- **X44-0003-01 and X44-0003-02 (`old_guest_table` reuse / `guest_table` leak)**:
  - `new_guest_cr3()` (`xen/arch/x86/mm.c:3334`) calls `put_old_guest_table(curr)` unconditionally before inspecting `curr->arch.guest_table`, never reuses `old_guest_table`, and only assigns `curr->arch.guest_table` after `get_page_and_type_from_mfn()` succeeds (`3349-3368`).
  - `do_mmuext_op()` (`xen/arch/x86/mm.c:3580-3750`) calls `put_old_guest_table(curr)` at loop entry (`3462`), checks `page != curr->arch.old_guest_table` only to avoid double-`put_page` on failed validation (not to install as active CR3), and records `old_guest_table_partial = (rc == -ERESTART)` accurately (`3668,3744`).
  - `vcpu_destroy_pagetables()` (`mm.c:3221-3280`) calls `put_old_guest_table(v)` first and sets `old_guest_table_partial = (rc == -ERESTART)`.
  - `arch_set_info_hvm_guest()` (`xen/arch/x86/hvm/domain.c:288-304`) takes a `guest_table` page reference only under `paging_mode_shadow(d)` (`CONFIG_SHADOW_PAGING` is off) and returns immediately with no subsequent fallible step after line 303.
- **X44-0003-03 (`do_vcpu_op` remote time area / XSA-552)**:
  - `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:96`), `common_vcpu_op()` (`xen/common/domain.c:2365`), and `map_guest_area()` (`xen/common/domain.c:1944`) are all part of the same XSA-552 patch set (`0f55dac2b9` + `63ff34b475`, already applied in `r43` and `stable-4.22`).
- **X44-0005-02 (`is_dying` missing in `pt_irq_create_bind` / XSA-509)**:
  - `XEN_DOMCTL_ioport_mapping(add=1)` appends to `d->arch.hvm.g2m_ioport_list`, which is freed in `hvm_domain_destroy()` (`xen/arch/x86/hvm/hvm.c:792-797`) from `complete_domain_destroy()` after RCU grace period when domain refcount is 0, so no concurrent `rcu_lock_domain_by_id()` caller can add an entry after it is freed.
- **X44-0005-03 (`pt_pirq_softirq_active` spin loop)**:
  - Grepped all `pt_pirq_softirq_active` and `cpu_relax()` sites in `xen/drivers/passthrough/`: `arch_pci_clean_pirqs()` -> `pci_clean_dpci_irq()` (`passthrough/x86/hvm.c:1035`) properly returns `-ERESTART` (creating a hypercall continuation so softirqs run!) instead of spinning. `pt_irq_create_bind()` (`hvm.c:273-278`) is the only same-pCPU busy-wait loop.
- **X44-0005-04 (`gsi_2_irq` / `mp_find_ioapic` pre-XSM `KERN_ERR`)**:
  - Other callers of `mp_find_ioapic()` (`mpparse.c:940,988,1072`) are boot-time / dom0 `PHYSDEVOP_setup_gsi` paths; `vioapic_hwdom_map_gsi()` is hardware-domain only (`is_hardware_domain`).
- **X44-0007-01 (`hvm_memory_op` exposing PV sub-ops)**:
  - Checked every `XENMEM_*` case in `do_memory_op()`, `arch_memory_op()`, and `subarch_memory_op()`: `XENMEM_machphys_compat_mfn_list` returns `-EOPNOTSUPP` (`!opt_pv32`), `XENMEM_machine_memory_map` checks `xsm_machine_memory_map(XSM_PRIV)` (`mm.c:4846`), `XENMEM_get_mfn_from_pfn` (Qubes patch 1200) checks `is_hardware_domain(current->domain)` (`mm.c:4712`), `XENMEM_paging_op`/`sharing_op` are disabled (`CONFIG_MEM_PAGING`/`CONFIG_MEM_SHARING` off), and `XENMEM_reserved_device_memory_map` checks `iommu_get_reserved_device_memory` (for `XENMEM_RDM_ALL` or `d`'s own devices — wait: `get_reserved_device_memory` in `memory.c` is intended for guest E820/RDM discovery).
- **X44-0008-01 (`hypercall_create_continuation` multicall `op`)**:
  - Checked all 40 `hypercall_create_continuation()` call sites across `xen/`: only `XEN_DOMCTL_shadow_op` (`xen/arch/x86/domctl.c:229`) passes an `op` (`__HYPERVISOR_paging_domctl_cont`) different from its invoking hypercall.
- **X44-0010-01 (`copy_from_guest_ll` `.fixup`)**:
  - `copy_to_guest_ll()` and `clear_guest_pv()` (`copy-guest.c:17-35,97-116`) jump straight to `2b:` on fault with no `.fixup` register clobber (`clear_guest_pv` explicitly takes `"a" (0)`). `get_unsafe_asm()` and `put_unsafe_asm()` (`xen/arch/x86/include/asm/uaccess.h:157-190`) touch only declared outputs `[ret]` and `[val]`.
