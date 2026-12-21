# Class Check for Chunk X44-0344

Chunk `X44-0344` (`r44`, 40 functions across `xen/arch/x86/srat.c`, `xen/arch/x86/tboot.c`, and `xen/arch/x86/traps-setup.c`) was classed `BOOT` by setup. Checking every caller across `r44` found **2 functions** reachable by an untrusted PV64 domain (such as a Qubes PV64 stub domain) with attacker-controlled input, moving them to class `G`.

## Functions moved to class G (2)

### 1. `xen/arch/x86/srat.c:pxm_to_node` (lines 40-52) — `BOOT -> G`

- **Reachability path under Qubes OS defaults:**
  1. An unprivileged PV64 domain (in Qubes OS defaults, the PV64 Linux stub domain backing `sys-net`, `sys-usb`, or any HVM qube) invokes `__HYPERVISOR_physdev_op(PHYSDEVOP_pci_device_add, arg)` or `__HYPERVISOR_physdev_op_compat(uop)` with `op.cmd = PHYSDEVOP_pci_device_add`.
  2. `xen/include/hypercall-defs.c:270` (`pv64` -> `do`) dispatches directly to `do_physdev_op()` (`xen/arch/x86/physdev.c:191`) — or via `do_physdev_op_compat()` (`xen/arch/x86/compat.c:18-25`) — bypassing the `is_hardware_domain(currd)` check that only exists on the HVM/PVH path in `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:87-93`).
  3. `do_physdev_op()` has no top-level privilege check; `PHYSDEVOP_pci_device_add` hits `default:` (`xen/arch/x86/physdev.c:654-655`) and calls `pci_physdev_op(cmd, arg)` (`xen/drivers/pci/physdev.c:11`).
  4. In `pci_physdev_op()` `case PHYSDEVOP_pci_device_add:` (`xen/drivers/pci/physdev.c:17-55`), `is_pci_passthrough_enabled()` and `arch_pci_device_physdevop()` both return `true` on x86 (`xen/arch/x86/include/asm/pci.h:55-68`), `copy_from_guest(&add, arg, 1)` reads attacker-controlled `add.flags`, and under `CONFIG_NUMA=y` (enabled in Qubes `xen/.config`) with `add.flags & XEN_PCI_DEV_PXM`, line 46 copies an arbitrary `uint32_t pxm` via `copy_from_guest_offset(&pxm, arg, optarr_off, 1)` and line 49 calls `pxm_to_node(pxm)`.
  5. Only after `pxm_to_node(pxm)` returns does `pci_physdev_op()` call `pci_add_device()` (`xen/drivers/passthrough/pci.c:665`), which enforces `xsm_resource_plug_pci(XSM_PRIV, ...)` at line 683 and returns `-EPERM`.

### 2. `xen/arch/x86/srat.c:node_found` (lines 34-38) — `BOOT -> G`

- **Reachability path under Qubes OS defaults:**
  - Directly called (inlined) by `pxm_to_node()` at `xen/arch/x86/srat.c:44` (with `idx = pxm, pxm = pxm`) and `xen/arch/x86/srat.c:48` (with `idx = 0..MAX_NUMNODES-1, pxm = pxm`) on the exact PV64 `PHYSDEVOP_pci_device_add` pre-XSM path above.

## Bug-class checklist (items a-l) for G-class functions (`pxm_to_node`, `node_found`)

- **a. Sizes, counts, indices:** `pxm` is `uint32_t` promoted to `unsigned`. `srat.c:44` checks `pxm < ARRAY_SIZE(pxm2node)` (64, from `CONFIG_NR_NUMA_NODES=64`) before `node_found(pxm, pxm)`, and `srat.c:47` bounds `i < ARRAY_SIZE(pxm2node)`. No architectural OOB, overflow, truncation, or signedness bug.
- **b. Speculative array-index hardening (`array_index_nospec`):** **DEFECT (`LEAD X44-0344-01`).** `srat.c:44` checks `pxm < ARRAY_SIZE(pxm2node)` and immediately indexes `pxm2node[pxm]` via `node_found(pxm, pxm)` without `array_index_nospec(pxm, ARRAY_SIZE(pxm2node))`, despite `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in Qubes `xen/.config` and `pxm` being a 32-bit guest-controlled value from `copy_from_guest_offset()` before `xsm_resource_plug_pci()`.
- **c. Guest memory reads / double fetch:** `pxm_to_node()` and `node_found()` take `pxm` by value; `copy_from_guest_offset()` runs once in `xen/drivers/pci/physdev.c:46` into a stack local.
- **d. Locking / concurrency / teardown races:** `pxm2node[]` is populated at boot and only mutated post-boot by dom0-only `setup_node()` during `XENPF_cpu_hotadd` / `XENPF_mem_hotadd` (no dynamic allocation or free, fixed static array of 64 entries). No UAF or teardown race.
- **e. Reference counts:** None touched.
- **f. Partial error state:** Read-only lookup; modifies no state.
- **g. Hypercall continuations / preemption:** Fixed 64-iteration loop (`MAX_NUMNODES=64`); bounded O(1) work.
- **h. `ASSERT` / `BUG` / `panic` / `domain_crash`:** None present.
- **i. Uninitialized data copied to guest:** Returns `nodeid_t` to `pci_physdev_op()`, which passes it to `pci_add_device()` and fails with `-EPERM`; nothing is copied back to the guest.
- **j. 32-bit compat / PV vs HVM vs PVH:** `CONFIG_PV32` is off in Qubes; HVM/PVH are blocked earlier by `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:87-93`). Only PV64 (stub domains) reaches `do_physdev_op()` -> `pci_physdev_op()` -> `pxm_to_node()`.
- **k. XSM:** The missing pre-lookup XSM check is in caller `xen/drivers/pci/physdev.c:40-53` (outside this chunk), which invokes `pxm_to_node(pxm)` before `pci_add_device()` executes `xsm_resource_plug_pci(XSM_PRIV, ...)`.
- **l. XSA history:** `xsa-history.tsv` records only `XSA-273` (`b03a57c9383b`, L1TF `l1tf_safe_maddr` update in `acpi_numa_memory_affinity_init`) for `xen/arch/x86/srat.c`; `tboot.c` and `traps-setup.c` have no recorded XSAs.

## Remaining 38 functions (non-G; unchanged from non-guest-reachable scope)

None of the remaining 38 functions accept attacker-controlled input under Qubes defaults. For completeness, the following runtime callers exist post-boot on privileged dom0/host-only paths (D0/host-internal, still unreachable by guests):

- `xen/arch/x86/srat.c`: `setup_node` (dom0 `XENPF_cpu_hotadd`/`XENPF_mem_hotadd` gated by `xsm_platform_op(XSM_PRIV)`), `numa_node_to_arch_nid` and `__node_distance` (dom0 `XEN_SYSCTL_numainfo` gated by `xsm_sysctl(XSM_PRIV)`, plus idle-loop `scrub_free_pages()` -> `node_to_scrub()` using only host `cpu_to_node()` and `node_online_map`).
- `xen/arch/x86/tboot.c`: `update_iommu_mac`, `wipe_ctx`, `tboot_gen_domain_integrity`, `tboot_gen_xenheap_integrity`, `tboot_gen_frametable_integrity`, `tboot_shutdown`, `tboot_in_measured_env`, `tboot_s3_resume`, `tboot_s3_error`, `tboot_wake_ap` (dom0 S3/reboot via `XENPF_enter_acpi_sleep` / `machine_restart`, CPU online via `XENPF_cpu_online`, or host panic).
- `xen/arch/x86/traps-setup.c`: `load_system_tables`, `write_stub_trampoline`, `legacy_syscall_init`, `init_fred`, `init_fred_tss`, `percpu_traps_init`, `percpu_early_traps_init` (AP startup, dom0 CPU hotplug/online, and dom0 S3 resume).
- `xen/arch/x86/traps-setup.c:build_assertions`: not built (`built=no`, static `__maybe_unused` with zero callers).
