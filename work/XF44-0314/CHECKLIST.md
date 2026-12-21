# Bug-Class Checklist — X44-0314 (r44)

Scope covered:
- `xen/include/xen/bsearch.h:1-50` (`bsearch`)
- `xen/include/xen/coverage.h:1-19` (`sysctl_cov_op`)
- `xen/include/xen/hypfs.h:1-209` (`hypfs_string_set_reference`, struct/macro definitions)
- `xen/include/xen/smp.h:1-79` (`on_each_cpu`, macros `cpu_is_offline`, `smp_send_event_check_cpu`)
- `xen/include/xen/vm_event.h:1-125` (`vm_event_check_ring`, `vm_event_claim_slot`, `vm_event_claim_slot_nosleep`, `vm_event_cleanup`, `vm_event_domctl`, `struct vm_event_domain`)
- `xen/include/xen/vpci.h:1-257` (`vmsix_entry_nr`, `vpci_reinit_ext_capabilities`, `vpci_assign_device`, `vpci_deassign_device`, `vpci_dump_msi`, `vpci_read`, `vpci_write`, `vpci_process_pending`, `vpci_reset_device`, `struct vpci`, `struct vpci_vcpu`, macros `VPCI_ECAM_BDF`, `VPCI_MAX_VIRT_DEV`)

## a. Sizes, counts and indices from a guest
- Checked `xen/include/xen/bsearch.h:28-48`: `start + (end - start) / 2` avoids `size_t` midpoint addition overflow; loop maintains `start <= mid < end <= num`; `num == 0` exits immediately and returns `NULL`; sole x86 caller (`xen/arch/x86/cpu/microcode/amd.c:135`) passes constant `ARRAY_SIZE(patch_digests)` and `sizeof(struct patch_digest)`.
- Checked `xen/include/xen/hypfs.h:125-130`: `leaf->e.size = strlen(str) + 1;` narrows `size_t` to `unsigned int`, but all callers (`xen/common/kernel.c:454,458-461,470`, `xen/common/sched/cpupool.c:1280`) run only during `__init` boot on short internal Xen strings.
- Checked `xen/include/xen/vpci.h:12,20,98,120,143-144,187-191`: `VPCI_ECAM_BDF(addr)` masks bits `[27:12]` and shifts right 12; `VPCI_MAX_VIRT_DEV` is `32`; bitfield widths (`vectors:6` >= 32, `max_entries:12` >= 2048, `offset:12` >= 4095, `nbars:3` >= 6) cover PCI/PCIe maxima; `vmsix_entry_nr` returns `entry - msix->entries` where callers (`xen/drivers/vpci/msix.c:570`, `xen/arch/x86/hvm/vmsi.c:1008`) pass an element inside `msix->entries[0..max_entries-1]`.
- Checked `xen/include/xen/vm_event.h:34-35`: `foreign_producers` and `target_producers` are `unsigned char` for a 64-entry ring; no arithmetic on guest counts exists in `vm_event.h` itself.
- Leads: none.

## b. Guest-controlled array indices without nospec helpers
- Checked every array indexing and pointer-offset expression across all six headers (`bsearch.h:38,44`, `vpci.h:69,118,130,138,190`, `hypfs.h:85`, `smp.h:74`).
- No function or macro in this chunk indexes an array using a guest-supplied value: `bsearch` operates on `patch_digests` from AMD microcode validation (dom0/boot only), and `vmsix_entry_nr` computes a pointer difference for PVH dom0 vPCI MSI-X entries.
- Leads: none.

## c. Guest memory accesses, double fetches, and unchecked handles
- Checked all six headers for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, `guest_handle_*`, and `XEN_GUEST_HANDLE_PARAM`.
- `xen/include/xen/hypfs.h:41-44,175-190,202` only declares callback signatures taking `XEN_GUEST_HANDLE_PARAM(...)`; none of the 18 functions in the chunk dereference or copy from/to guest handles.
- Checked caller entry points (`xen/common/sysctl.c:39`, `xen/common/hypfs.c:687`, `xen/common/domctl.c:322`, `xen/drivers/pci/physdev.c:81`) to confirm no guest handle flows into any inline function of this chunk.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `xen/include/xen/smp.h:57-63`: `on_each_cpu` passes `&cpu_online_map` directly to `on_selected_cpus` (`xen/common/smp.c:47-74`), which takes `call_lock` and asserts IRQs are enabled; all six x86 callers (`amd.c:409`, `mce.c:1457,1566`, `mce_intel.c:610`, `amd_nonfatal.c:120`, `intel-nonfatal.c:64`) run with IRQs enabled in dom0, CPU hotplug, or MCE softirq timer context.
- Checked `xen/include/xen/vm_event.h:32,78-88`: `vm_event_claim_slot` and `vm_event_claim_slot_nosleep` forward to `__vm_event_claim_slot` (`xen/common/vm_event.c:530`), which checks `vm_event_check_ring(ved)` before ring locking; no locking bugs inside `vm_event.h`.
- Checked `xen/include/xen/vpci.h:44,241-245`: `vpci_reset_device` calls `vpci_deassign_device(pdev)` then `vpci_assign_device(pdev)`; its sole caller `xen/drivers/pci/physdev.c:105-120` holds `write_lock(&pdev->domain->pci_lock)` across the call, matching the `ASSERT(rw_is_write_locked(&pdev->domain->pci_lock))` preconditions in `xen/drivers/vpci/vpci.c:94,131`.
- Checked `xen/include/xen/hypfs.h:125-130`: `hypfs_string_set_reference` writes `leaf->u.content` and `leaf->e.size` without a lock, which is safe because all callers are single-threaded boot-time `__init` functions (`xen/common/kernel.c:450`, `xen/common/sched/cpupool.c:1307`).
- Leads: none.

## e. Reference counts and resource leaks on error paths
- Checked all 18 functions across the six headers for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant/event/memory references.
- None of the 18 functions directly acquire or release page, domain, or grant reference counts.
- Checked `xen/include/xen/vpci.h:241-245` (`vpci_reset_device`): calls `vpci_deassign_device` (frees handlers, BAR rangesets, `pdev->vpci`) then `vpci_assign_device` (cleans up via `vpci_deassign_device` on error at `xen/drivers/vpci/vpci.c:165-166`).
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `xen/include/xen/vpci.h:241-245` (`vpci_reset_device`): if `vpci_assign_device(pdev)` fails after `vpci_deassign_device(pdev)`, `vpci_assign_device` calls `vpci_deassign_device(pdev)` at `xen/drivers/vpci/vpci.c:166`, leaving `pdev->vpci == NULL` cleanly (no partial handlers or leaked rangesets) and returning the error to dom0.
- Checked `xen/include/xen/bsearch.h:28-48`, `coverage.h:12-15`, `hypfs.h:125-130`, `smp.h:57-63`, `vm_event.h:57-105`, `vpci.h:187-238`: all other functions are either single-expression wrappers, no-op/constant-return stubs, or pure search logic with no multi-step state mutation.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all 18 functions for loops, hypercall continuations, and preemption checks.
- Only `bsearch` (`xen/include/xen/bsearch.h:34-45`) contains a loop; it runs in `O(log2(num))` iterations and is called on x86 solely on the small static `patch_digests` table in `xen/arch/x86/cpu/microcode/amd.c:135`.
- No other function in the chunk loops or performs unbounded work.
- Leads: none.

## h. ASSERT-only checks and guest-reachable BUG()/BUG_ON()/domain_crash()/panic()
- Checked all six headers for `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, `domain_crash`, and `panic`.
- Found `ASSERT_UNREACHABLE()` only in three inactive `!CONFIG_HAS_VPCI` stubs: `xen/include/xen/vpci.h:224` (`vpci_read`), `231` (`vpci_write`), and `236` (`vpci_process_pending`). None of these three are compiled in the Qubes x86 build (`CONFIG_HAS_VPCI=y`).
- Checked transitive `ASSERT()`s in `on_selected_cpus` (`xen/common/smp.c:53-54`) and `vpci_deassign_device`/`vpci_assign_device` (`xen/drivers/vpci/vpci.c:94,131,137`): none are guest-reachable under Qubes defaults.
- Leads: none.

## i. Uninitialised data copied to a guest
- Checked all six headers for struct initialisers and data returned to guests.
- None of the 18 functions copy structs or buffers to guest memory.
- Checked `xen/common/sysctl.c:412-415` (`XEN_SYSCTL_coverage_op` sets `copyback = 1` around `sysctl_cov_op`): `curop` is fully populated by `copy_from_guest` at line 39 before `xsm_sysctl(XSM_PRIV)` at line 45, and `sysctl_cov_op` does not modify `curop`.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH paths; other vCPUs
- Checked all six headers and their call sites for compat paths (`CONFIG_PV32` is unset in Qubes `r44/xen/.config`) and PV/HVM/PVH differences.
- `xen/include/xen/smp.h:57-63` (`on_each_cpu`): compared PV (`xen/arch/x86/pv/emul-priv-op.c:400,493`, gated by `ioports_access_permitted` for `acpi_smi_cmd` and `amd_acpi_c1e_quirk`) vs HVM (`xen/arch/x86/hvm/svm/svm.c:1072,1090`, gated by `is_hardware_domain(d)` and `amd_acpi_c1e_quirk`). Neither path allows an untrusted PV stub domain, PVH qube, or HVM qube/driver domain to reach `on_each_cpu`.
- `xen/include/xen/vpci.h:187-191,241-245`: compared PV, PVH, and HVM paths in `emulation_flags_ok` (`xen/arch/x86/domain.c:766-795`) and `hvm_physdev_op` (`xen/arch/x86/hvm/hypercall.c:89-92`) vs PV `do_physdev_op` -> `pci_physdev_op` (`xen/drivers/pci/physdev.c:92`). Only PVH dom0 can have `has_vpci(d)`, and `PHYSDEVOP_pci_device_reset` is blocked for non-hardware HVM/PVH domains and non-dom0 PV domains.
- `xen/include/xen/hypfs.h`: `xen/include/hypercall-defs.c:292` routes all modes to `do_hypfs_op`, which enforces `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687`.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Verified dummy XSM policy (`CONFIG_XSM` unset; `xen/include/xsm/dummy.h`) for every caller path reaching functions in this chunk:
  - `bsearch` via `do_platform_op`: `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`) -> dom0 only.
  - `sysctl_cov_op` via `do_sysctl`: `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`) -> dom0 only.
  - `hypfs` via `do_hypfs_op`: `xsm_hypfs_op(XSM_PRIV)` (`xen/common/hypfs.c:687`) -> dom0 only (`hypfs_string_set_reference` itself is `__init` only).
  - `on_each_cpu` via `do_mca`: `xsm_do_mca(XSM_PRIV)` (`xen/arch/x86/cpu/mcheck/mce.c:1362`) -> dom0 only; via `amd_check_disable_c1e`: requires `is_hardware_domain(d)` (SVM) or `acpi_smi_cmd` ioport capability (PV).
  - `vm_event_claim_slot` via `monitor_traps`: enabling `vm_event` rings (`XEN_DOMCTL_vm_event_op` other than `GET_VERSION`) and monitor events (`XEN_DOMCTL_monitor_op`) requires `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`) -> dom0 only. Checked `mem_access_memop` (`xen/common/mem_access.c:50-56`): even though it uses `XSM_DM_PRIV` (reachable by a stub domain targeting its HVM guest), line 55 immediately returns `-ENODEV` unless `vm_event_check_ring(d->vm_event_monitor)` is true, which only dom0 can establish. Also noted `XEN_VM_EVENT_GET_VERSION` at `xen/common/domctl.c:515-522` has no XSM check, but only calls out-of-line `xen/common/vm_event.c:595` to return the constant `VM_EVENT_INTERFACE_VERSION`.
  - `vpci_reset_device` via `PHYSDEVOP_pci_device_reset`: `is_hardware_domain(currd)` (`xen/arch/x86/hvm/hypercall.c:91`) for HVM/PVH and `xsm_resource_setup_pci(XSM_PRIV, sbdf.sbdf)` (`xen/drivers/pci/physdev.c:92`, `xen/include/xsm/dummy.h:407-412`) for PV -> dom0 only, not reachable by stub domains or driver domains.
- Leads: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv` for all six files (`bsearch.h`, `coverage.h`, `hypfs.h`, `smp.h`, `vm_event.h`, `vpci.h`): none have historical XSAs (`-` for all six).
- Checked `/srv/lanes/xenwave/chunks/X44-0314.tsv`: no Qubes-specific patches touch any of the 18 functions (`-` for all 18).
- Leads: none.
