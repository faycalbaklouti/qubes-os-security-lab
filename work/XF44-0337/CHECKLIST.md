# Bug-Class Checklist -- X44-0337

Scope: `xen/arch/x86/mpparse.c:1-1110` (29 functions) and `xen/arch/x86/numa.c:1-128` (6 functions) in `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue).

Three functions in `mpparse.c` (`mp_find_ioapic`, `highest_gsi`, `io_apic_gsi_base`) are reachable pre-XSM from any unprivileged PVH, HVM, or PV64 guest via `__HYPERVISOR_domctl(XEN_DOMCTL_gsi_permission)` (`xen/common/domctl.c:538-542` -> `xen/arch/x86/domctl.c:302` -> `gsi_2_irq()` at `xen/arch/x86/io_apic.c:997-1014`, before `xsm_irq_permission(XSM_PRIV)` at `arch/x86/domctl.c:309`). Five further functions (`MP_processor_info_x`, `mp_register_lapic`, `mp_unregister_lapic`, `mp_register_gsi`, `arch_numa_disabled`) have runtime dom0-only paths (`D0`). The remaining 27 functions run only at boot (`__init` or static helpers of `__init` functions).

## Bug-class pass (items a to l)

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds):**
  - G-class `mp_find_ioapic(unsigned int gsi)` (`mpparse.c:851-865`): scans `0 <= i < nr_ioapics` (`nr_ioapics <= MAX_IO_APICS = 128`, enforced by `MP_ioapic_info:247` and `mp_register_ioapic:875`). `gsi` is compared against firmware-populated `mp_ioapic_routing[i].gsi_base` and `.gsi_end` (`int`, non-negative under trusted firmware) and is never used as an array index.
  - G-class `highest_gsi()` (`mpparse.c:913-920`): takes no arguments; loops `0 <= x < nr_ioapics <= MAX_IO_APICS` reading `mp_ioapic_routing[x].gsi_end`.
  - G-class `io_apic_gsi_base(unsigned int apic)` (`mpparse.c:922-925`): on the G-class path (`io_apic.c:1009` and `:1011 -> apic_pin_2_gsi_irq:2192`), `gsi_2_irq()` checks `ioapic = mp_find_ioapic(gsi) < 0` before calling it, bounding `0 <= apic < nr_ioapics <= MAX_IO_APICS`.
  - D0-class `mp_register_gsi(u32 gsi, ...)` (`mpparse.c:1038-1108`): **LEAD X44-0337-02 (`code-note`)**. `mp_register_gsi()` passes `gsi` to `irq_to_desc(gsi)` (`&irq_desc[gsi]`) and acquires `desc->lock` at lines `1080-1081` without checking `gsi < nr_irqs_gsi` or `gsi < nr_irqs`. `PHYSDEVOP_setup_gsi` checks `setup_gsi.gsi < nr_irqs_gsi` (`physdev.c:600`), but PVH hardware-domain `vioapic_hwdom_map_gsi()` (`vioapic.c:181`) does not; if `nr_irqs` is capped below `highest_gsi() + 1` on the Xen command line, unmasking a vIOAPIC pin `>= nr_irqs` accesses `irq_desc` out of bounds.
  - D0-class `MP_processor_info_x`, `mp_register_lapic`, `mp_unregister_lapic`: `apicid < MAX_APICS` checked in `mp_register_lapic:817` and `cpu_add()` (`smpboot.c:1343`); `alloc_cpu_id()` returns `< nr_cpu_ids <= NR_CPUS` or `-ENODEV` (`smpboot.c:556`), checked at `mpparse.c:184`.
  - Boot-only `smp_read_mpc()` (`mpparse.c:299-417`): loop checks `count < mpc->mpc_length` without checking `count + sizeof(*m) <= mpc->mpc_length` before dereferencing a trailing entry (trusted firmware MP table only). `MP_bus_info()` indexes `mp_bus_id_to_type[m->mpc_busid]` (`u8` `0..255 < MAX_MP_BUSSES = 260`). `MP_intsrc_info()`, `mp_override_legacy_irq()`, and `mp_config_acpi_legacy_irqs()` all panic on `++mp_irq_entries == MAX_IRQ_SOURCES` (256), keeping every write in-bounds. `init_cpu_to_node()` checks `i < nr_cpu_ids <= NR_CPUS` and `apicid < MAX_LOCAL_APIC`; `arch_get_ram_range()` checks `idx >= e820.nr_map`.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - `mp_find_ioapic()` (`851-865`) and `highest_gsi()` (`913-920`) index `mp_ioapic_routing[]` only with a bounded loop counter `0..nr_ioapics-1`, never with `gsi`.
  - `io_apic_gsi_base(unsigned int apic)` (`922-925`) receives `ioapic` from `mp_find_ioapic(gsi)` after `if ( ioapic < 0 ) return -EINVAL;` (`io_apic.c:1006`). Under mis-speculation past that branch, `apic` is the fixed constant `(unsigned int)-1` (`0xffffffffU`), not a guest-controlled offset, so it does not form a steerable Spectre v1 read gadget.

- **c. Guest memory double-fetch and unchecked guest handles:**
  - Neither `xen/arch/x86/mpparse.c` nor `xen/arch/x86/numa.c` accesses guest memory or guest handles. `do_domctl()` copies `struct xen_domctl` once into stack storage at `xen/common/domctl.c:322` before passing `domctl->u.gsi_permission.gsi` by value.

- **d. Locking, RCU, races, and use-after-free:**
  - `mp_find_ioapic()`, `highest_gsi()`, and `io_apic_gsi_base()` only read `nr_ioapics` and `mp_ioapic_routing[i].{gsi_base, gsi_end}`, which are populated exclusively by `__init` `mp_register_ioapic()` / `MP_ioapic_info()` during boot and never modified or freed afterward.
  - D0-class `mp_register_lapic()` / `mp_unregister_lapic()` / `MP_processor_info_x()` run under `cpu_hotplug_begin()` / `cpu_hotplug_done()` (`smpboot.c:1347,1400`).
  - D0-class `mp_register_gsi()` uses `spin_lock_irqsave(&desc->lock, flags)` and atomic `test_and_set_bit(ioapic_pin, mp_ioapic_routing[ioapic].pin_programmed)`.

- **e. Reference counts:**
  - No domain, page, or grant reference counts are acquired or released in `mpparse.c` or `numa.c`.

- **f. Error paths leaving state half-updated:**
  - G-class `mp_find_ioapic()`, `highest_gsi()`, and `io_apic_gsi_base()` are read-only and mutate no state.
  - D0-class notes (dom0 only, not memory safety): `mp_unregister_lapic()` (`mpparse.c:827-839`) does not decrement `num_processors` when rolling back a failed `cpu_add()` (`smpboot.c:1377`); `MP_processor_info_x()` (`158-160`) sets `apic_version[apicid]` and `phys_cpu_present_map` before returning `-ENOSPC` or `-ENODEV`; `mp_register_gsi()` (`1099-1107`) leaves `pin_programmed` set if `io_apic_set_pci_routing()` returns an error.

- **g. Hypercall continuations, preemption, and unbounded work:**
  - `mp_find_ioapic()` and `highest_gsi()` loop at most `nr_ioapics <= MAX_IO_APICS` (128) iterations; `io_apic_gsi_base()` is O(1). No continuation or unbounded loop on guest-reachable paths.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `panic()`, and un-rate-limited logging:**
  - **LEAD X44-0337-01 (`mpparse.c:862`):** `mp_find_ioapic()` executes `printk(KERN_ERR "ERROR: Unable to locate IOAPIC for GSI %u\n", gsi);` whenever no IO-APIC covers `gsi`. Because `KERN_ERR` is `XENLOG_ERR` (`"<0>"`, not `XENLOG_G_ERR`), under Qubes's release build (`NDEBUG`) `xenlog_lower_thresh` is `3 > 0`, so `printk_prefix_check()` (`xen/drivers/char/console.c:908`) bypasses `printk_ratelimit()`. Any unprivileged guest reaching `mp_find_ioapic()` via `XEN_DOMCTL_gsi_permission` with a GSI in an IO-APIC hole (or `gsi = 0` when `nr_ioapics == 0`) floods the Xen console ring and serial/VGA output without rate limiting.
  - **LEAD X44-0337-02 (`code-note`, `mpparse.c:1080`):** `vioapic_init()` relies on `ASSERT(hvm_domain_irq(d)->nr_gsis >= nr_gsis)` (`vioapic.c:731`, compiled out in release builds) to assume every vIOAPIC pin maps to a GSI `< nr_irqs_gsi`; `mp_register_gsi()` lacks its own `gsi < nr_irqs_gsi` check before `irq_to_desc(gsi)`.
  - All `BUG()` (`mpparse.c:289,292,654`) and `panic()` (`mpparse.c:250,270,878,968,1034`; `numa.c:91`) sites in this chunk are in `__init` boot-only functions.

- **i. Uninitialized data copied to a guest:**
  - Neither file copies structures to guest memory.

- **j. 32-bit compat translation and PV/HVM/PVH differences:**
  - `XEN_DOMCTL_gsi_permission` uses the fixed-width `struct xen_domctl` across PV64, HVM64, and HVM32 (`CONFIG_PV32` is disabled in Qubes `r44/xen/.config`). All unprivileged guest types (PVH, HVM, PV64 stubdom) reach `highest_gsi()`, `mp_find_ioapic()`, and `io_apic_gsi_base()` identically.
  - `mp_register_gsi()` has a PVH-hardware-domain-only caller (`vioapic_hwdom_map_gsi`) in addition to `PHYSDEVOP_setup_gsi` (`hvm_physdev_op()` also gates `PHYSDEVOP_setup_gsi` with `is_hardware_domain()`).

- **k. XSM privilege boundaries:**
  - `XEN_DOMCTL_gsi_permission` is dispatched directly to `arch_do_domctl()` at `xen/common/domctl.c:538-542`, bypassing `xsm_domctl(XSM_PRIV, d, op)` (`:550`), and `arch_do_domctl()` invokes `gsi_2_irq(gsi)` (`xen/arch/x86/domctl.c:302`) before `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`:309`). That missing pre-XSM check (introduced in `r44` by commit `6b71151cd8` / XSA-492) exposes `highest_gsi()`, `mp_find_ioapic()`, and `io_apic_gsi_base()` to every unprivileged domain.
  - All five `D0` functions are properly gated by `XSM_PRIV` (`xsm_platform_op` at `platform_hypercall.c:254`, `xsm_resource_setup_gsi` at `physdev.c:603`) or `is_hardware_domain(d)` (`vioapic.c:289`, `hvm/hypercall.c:91`).

- **l. XSA history of the chunk:**
  - `xsa-history.tsv` lists no prior XSAs touching `xen/arch/x86/mpparse.c` or `xen/arch/x86/numa.c`. However, commit `6b71151cd8` (part of XSA-492) introduced the pre-XSM dispatch of `XEN_DOMCTL_gsi_permission` in `xen/common/domctl.c` and `xen/arch/x86/domctl.c`, directly exposing `mp_find_ioapic()`, `highest_gsi()`, and `io_apic_gsi_base()` to unprivileged guests in `r44`.
