# Findings -- X44-0337

Chunk `X44-0337` (`xen/arch/x86/mpparse.c:1-1110`, `xen/arch/x86/numa.c:1-128`; 35 functions in `r44`) produced **2 leads**:
- `X44-0337-01`: security lead (guest-reachable pre-XSM un-rate-limited `KERN_ERR` console flood in `mp_find_ioapic()`)
- `X44-0337-02`: `code-note` (dom0-only missing `nr_irqs_gsi`/`nr_irqs` bounds check before `irq_to_desc(gsi)` in `mp_register_gsi()`)

## LEAD X44-0337-01 | xen/arch/x86/mpparse.c:862 | Un-rate-limited printk(KERN_ERR) in mp_find_ioapic() reachable pre-XSM from any guest via XEN_DOMCTL_gsi_permission

### Path
1. Any unprivileged domain (PVH qube, HVM qube, PV64 stub domain, or driver domain) invokes `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:278`, enabled for `pv32`, `pv64`, `hvm32`, and `hvm64`) with `interface_version = XEN_DOMCTL_INTERFACE_VERSION`, `cmd = XEN_DOMCTL_gsi_permission`, `domain = 0` (dom0 always exists, or its own domid), `flags = 0`, and a caller-chosen `uint32_t gsi`.
2. `do_domctl()` (`xen/common/domctl.c:315-543`) copies `struct xen_domctl` from guest memory (`:322`), validates `interface_version` (`:325`), resolves `d = rcu_lock_domain_by_id(op->domain)` (`:370`), and dispatches `XEN_DOMCTL_gsi_permission` straight to `arch_do_domctl()` (`:538-542`) before `xsm_domctl(XSM_PRIV, d, op)` (`:550`).
3. `arch_do_domctl()` (`xen/arch/x86/domctl.c:291-311`) rejects unknown `flags` bits (`:299`) and calls `irq = gsi_2_irq(gsi)` (`:302`) **before** `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`:309`).
4. `gsi_2_irq(gsi)` (`xen/arch/x86/io_apic.c:997-1014`) checks `if ( gsi > highest_gsi() ) return -ERANGE;` (`:1002`), then calls `ioapic = mp_find_ioapic(gsi);` (`:1005`).
5. `mp_find_ioapic(gsi)` (`xen/arch/x86/mpparse.c:851-865`) scans `mp_ioapic_routing[0..nr_ioapics-1]`. If `gsi <= highest_gsi()` does not fall inside any IO-APIC's `[gsi_base, gsi_end]` range, line `862` logs an un-rate-limited `KERN_ERR` message and returns `-1`.

### Defect
Quoted code (`xen/arch/x86/mpparse.c:851-865`):
```c
int mp_find_ioapic(unsigned int gsi)
{
	unsigned int		i;

	/* Find the IOAPIC that manages this GSI. */
	for (i = 0; i < nr_ioapics; i++) {
		if ((gsi >= mp_ioapic_routing[i].gsi_base)
			&& (gsi <= mp_ioapic_routing[i].gsi_end))
			return i;
	}

	printk(KERN_ERR "ERROR: Unable to locate IOAPIC for GSI %u\n", gsi);

	return -1;
}
```
`KERN_ERR` expands to `XENLOG_ERR` (`"<0>"`, `xen/include/xen/config.h:55,71`), not `XENLOG_G_ERR` (`"<G><0>"`). In release builds (`NDEBUG`, which Qubes ships with `# CONFIG_DEBUG is not set`), `xenlog_lower_thresh` defaults to `XENLOG_LOWER_THRESHOLD = 3` (`xen/drivers/char/console.c:153,170`). In `printk_prefix_check()` (`xen/drivers/char/console.c:907-909`), `loglvl (0) < lower_thresh (3)` evaluates true unconditionally and skips `printk_ratelimit()`.

Because `arch_do_domctl()` invokes `gsi_2_irq(gsi)` before `xsm_irq_permission(XSM_PRIV, ...)`, an unprivileged guest passing any `gsi <= highest_gsi()` that lies in an IO-APIC GSI hole (or `gsi = 0` when `nr_ioapics == 0`, since `0 > 0` is false) triggers line `862` on every hypercall. Repeated calls flood the Xen hypervisor console ring (discarding host diagnostic logs) and saturate serial or VGA consoles, degrading host responsiveness. (In addition, the pre-XSM call in `arch/x86/domctl.c:302` leaks `highest_gsi()`, IO-APIC GSI holes, and IRQ-0 mappings through the distinct `-ERANGE` / `-EINVAL` / `-EACCES` / `-EPERM` return codes.)

### Preconditions (Qubes OS defaults)
- Affects Qubes OS 4.4 (`r44`, Xen 4.22.0 + qubes-vmm-xen `main`): `CONFIG_XSM` is unset (dummy policy), `CONFIG_PV_SHIM_EXCLUSIVE` is unset (`do_domctl` is enabled for PVH, HVM, and PV64), and `CONFIG_DEBUG` is unset (`NDEBUG`, so `xenlog_lower_thresh = 3`).
- Any unprivileged guest kernel (PVH AppVM, HVM qube, PV64 stub domain, or driver domain) can invoke `__HYPERVISOR_domctl(XEN_DOMCTL_gsi_permission)` without extra privileges.
- Reaching line `862` requires the host hardware to have either (a) a GSI hole below `highest_gsi()` (for example, multi-IOAPIC platforms where IO-APIC 0 ends at GSI 23 and IO-APIC 1 starts at GSI 32, or an IO-APIC with `gsi_base > 0`), or (b) `nr_ioapics == 0`. Single-IOAPIC hosts with contiguous `[0, gsi_end]` match an IO-APIC for every `gsi <= highest_gsi()` and do not execute line `862`.
- Does **not** affect Qubes OS 4.3 (`r43`, Xen 4.19.6): `XEN_DOMCTL_gsi_permission` does not exist in `r43` and `mp_find_ioapic()` is `static` and only reachable from boot/dom0 paths.

### Duplicate search
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` `119f9b8f47`): `xen/arch/x86/mpparse.c:862` and `xen/arch/x86/domctl.c:302` are unchanged; still present. `git log -L` shows commit `d6e9a2aab3` (`x86/irq: allow setting IRQ permissions from GSI instead of pIRQ`) exported `mp_find_ioapic()`, and commit `6b71151cd8` (`domctl: handle XEN_DOMCTL_{irq,gsi}_permission without acquiring domctl lock`, part of XSA-492) moved `XEN_DOMCTL_gsi_permission` ahead of `xsm_domctl()`.
- `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mpparse.c` (introduced in 4.22 by XSA-492 commit `6b71151cd8`).
- Tracker (`/srv/qubes-lab/tracker/`): the pre-XSM call at `xen/arch/x86/domctl.c:302` and this un-rate-limited `printk(KERN_ERR)` at `xen/arch/x86/mpparse.c:862` were previously recorded under `XF44-0005-04` (verified `needs-lab` in `XV-001B`) and `XF44-0018-01` (and cross-referenced by `XF44-0281` and `XF44-0282`). Recorded here for completeness because `xen/arch/x86/mpparse.c:862` is inside chunk `X44-0337`.

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/mpparse.c:mp_find_ioapic -k 10`: checked `gsi_vioapic()` (`xen/arch/x86/hvm/vioapic.c:64-88`, no `printk` on miss), `gsi_2_irq()` (`xen/arch/x86/io_apic.c:997-1014`, no `printk`), `apic_pin_2_gsi_irq()` (`xen/arch/x86/io_apic.c:2182-2193`, no `printk`), `mp_register_gsi()` (`mpparse.c:1038-1108`, dom0-only).
- `xenidx.py query --tree r44 "un-ratelimited KERN_ERR printk reachable from guest hypercall before XSM check" -k 10`: checked `printk_prefix_check()` (`xen/drivers/char/console.c:879-910`), confirming `KERN_ERR` (`XENLOG_ERR`) bypasses `printk_ratelimit()` under `NDEBUG`.

### Ratings and confidence
- `defect: medium` -- un-rate-limited `XENLOG_ERR` console flood from an unprivileged guest (host console/serial DoS and log eviction, no memory corruption or privilege escalation).
- `trigger under Qubes defaults: medium` -- reachable by any unprivileged PVH, HVM, or PV64 guest under Qubes 4.4 (`r44`) defaults, but executing line `862` requires host hardware with an IO-APIC GSI hole below `highest_gsi()` (or `nr_ioapics == 0`); not present in Qubes 4.3 (`r43`).
- Confidence: `high` (entire call chain, XSM bypass, `KERN_ERR` expansion, and `console.c` threshold logic directly verified in `r44` and `dev-qubes`).

---

## LEAD X44-0337-02 | xen/arch/x86/mpparse.c:1080 | [code-note] mp_register_gsi() dereferences irq_desc[gsi] without checking gsi < nr_irqs_gsi or nr_irqs (PVH dom0 OOB when nr_irqs capped)

Classification: `code-note` (not a security issue under the Qubes threat model; dom0/hardware-domain only and requires non-default boot options).

### Path
1. Xen boots with `dom0=pvh` and a Xen command-line cap `nr_irqs=<N>` where `16 <= N <= highest_gsi()` (for example `nr_irqs=16` on a standard 24-pin IO-APIC host where `highest_gsi() == 23`; `integer_param("nr_irqs", nr_irqs)` at `xen/arch/x86/irq.c:41`).
2. During boot, `mp_register_ioapic()` (`xen/arch/x86/mpparse.c:900-902`) sets `mp_ioapic_routing[0].gsi_base = 0` and `gsi_end = 23`. `ioapic_init_mappings()` (`xen/arch/x86/io_apic.c:2467`) sets `nr_ioapic_entries[0] = 24`.
3. `ioapic_init()` (`xen/arch/x86/io_apic.c:2482-2514`) sets `max_gsi_irqs = max(nr_irqs / 8, NR_ISA_IRQS) = 16`, clamps `nr_irqs_gsi` down from `24` to `16` (`:2505`), and keeps `nr_irqs = 16`.
4. `init_irq_data()` (`xen/arch/x86/irq.c:429`) allocates `irq_desc = xzalloc_array(struct irq_desc, nr_irqs)` with only `16` elements (`0..15`).
5. `vioapic_init(dom0)` (`xen/arch/x86/hvm/vioapic.c:703-731`) creates PVH dom0's vIOAPIC with `nr_pins = nr_ioapic_entries[0] = 24` and `base_gsi = 0`. Line `731` checks `ASSERT(hvm_domain_irq(d)->nr_gsis >= nr_gsis)`, which is compiled out in release builds (`NDEBUG`, `# CONFIG_DEBUG is not set`).
6. When PVH dom0 unmasks any vIOAPIC pin `16..23`, `vioapic_write_redirent()` (`xen/arch/x86/hvm/vioapic.c:289-298`, guarded by `is_hardware_domain(d)`) calls `vioapic_hwdom_map_gsi(gsi, ...)` (`vioapic.c:181`), which calls `mp_register_gsi(gsi, trig, pol)` without checking `gsi < nr_irqs_gsi` or `gsi < nr_irqs`.
7. `mp_register_gsi()` (`xen/arch/x86/mpparse.c:1072-1086`) finds `ioapic = 0` via `mp_find_ioapic(gsi)` (since `gsi <= 23 == gsi_end`) and immediately dereferences `irq_to_desc(gsi)` (`&irq_desc[gsi]`, `xen/include/xen/irq.h:110`) at line `1081`.

### Defect
Quoted code (`xen/arch/x86/mpparse.c:1072-1086`):
```c
	ioapic = mp_find_ioapic(gsi);
	if (ioapic < 0) {
		printk(KERN_WARNING "No IOAPIC for GSI %u\n", gsi);
		return -EINVAL;
	}

	ioapic_pin = gsi - mp_ioapic_routing[ioapic].gsi_base;

	desc = irq_to_desc(gsi);
	spin_lock_irqsave(&desc->lock, flags);
	if (!(desc->status & IRQ_DISABLED) && desc->handler != &no_irq_type) {
		spin_unlock_irqrestore(&desc->lock, flags);
		return -EEXIST;
	}
	spin_unlock_irqrestore(&desc->lock, flags);
```
`mp_register_gsi()` relies on `mp_find_ioapic(gsi)` alone, which validates against firmware `mp_ioapic_routing[i].gsi_end`, not against the allocated `irq_desc` size (`nr_irqs`) or `nr_irqs_gsi`. When `nr_irqs` is capped below `highest_gsi() + 1`, `desc = irq_to_desc(gsi)` points past the end of the `irq_desc` heap array, and `spin_lock_irqsave(&desc->lock, flags)` / `spin_unlock_irqrestore(&desc->lock, flags)` performs an out-of-bounds read/write on adjacent Xen heap memory. (When only `max_gsi_irqs` caps `nr_irqs_gsi` below `highest_gsi() + 1` with larger `nr_irqs`, `desc` points into an `irq_desc` entry that `init_irq_data()` never initialized via `init_one_irq_desc()`.) By contrast, `PHYSDEVOP_setup_gsi` checks `setup_gsi.gsi >= nr_irqs_gsi` (`physdev.c:600`), `allocate_and_map_gsi_pirq()` checks `index >= nr_irqs_gsi` (`irq.c:2981`), and `io_apic_set_pci_routing()` checks `!IO_APIC_IRQ(irq)` (`io_apic.c:2105`) -- all after `mp_register_gsi()` has already touched `irq_to_desc(gsi)`.

### Preconditions (Qubes OS defaults)
- Not reachable by any untrusted domain: `mp_register_gsi()` is only called from `PHYSDEVOP_setup_gsi` (`xsm_resource_setup_gsi(XSM_PRIV)` at `physdev.c:603`, which already checks `gsi < nr_irqs_gsi` at `:600`) and from PVH hardware-domain `vioapic_hwdom_map_gsi()` (`is_hardware_domain(d)` at `vioapic.c:289`).
- Under Qubes OS defaults, dom0 is PV (not `dom0=pvh`), `nr_irqs` is not capped on the command line (defaults to `max(num_present_cpus() * NR_DYNAMIC_VECTORS, 8 * nr_irqs_gsi)`), and `max_gsi_irqs` defaults to `PAGE_SIZE` (4096), so this cannot trigger under default Qubes settings.
- Same code exists in both `r44` and `r43`.

### Duplicate search
- Newest upstream tree (`dev-qubes` `119f9b8f47`): `xen/arch/x86/mpparse.c:1080` is identical; still present.
- `xsa-history.tsv`: no XSAs for `xen/arch/x86/mpparse.c`.
- Tracker (`/srv/qubes-lab/tracker/`): no prior finding for `mp_register_gsi()` missing `gsi < nr_irqs_gsi` before `irq_to_desc(gsi)` (`XF44-0050` noted only that `vioapic_hwdom_map_gsi` does not revert `mp_register_gsi` on error).

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/mpparse.c:mp_register_gsi -k 10` and `xenidx.py query --tree r44 "irq_to_desc called with gsi without checking nr_irqs_gsi or nr_irqs bounds" -k 10`:
  - `allocate_and_map_gsi_pirq()` (`xen/arch/x86/irq.c:2981`): checks `index < 0 || index >= nr_irqs_gsi` before use.
  - `io_apic_set_pci_routing()` (`xen/arch/x86/io_apic.c:2105`): checks `!IO_APIC_IRQ(irq)` before dereferencing `desc`.
  - `assert_gsi()` (`xen/arch/x86/hvm/irq.c:26-37`): callers (`hvm_ioapic_assert` `:44`, `hvm_gsi_assert` `:164`) check `gsi >= hvm_irq->nr_gsis`.
  - Note: in `vioapic_write_redirent()` (`xen/arch/x86/hvm/vioapic.c:264`), `hvm_irq->gsi_assert_count[gsi]` also relies on `ASSERT(hvm_domain_irq(d)->nr_gsis >= nr_gsis)` (`vioapic.c:731`) under the same `dom0=pvh` + capped `nr_irqs`/`max_gsi_irqs` condition (outside chunk `X44-0337`).

### Ratings and confidence
- `defect: low` -- genuine out-of-bounds heap spinlock access on `irq_desc[gsi]` (`code-note`), but dom0-only and requires a misconfigured/capped `nr_irqs` Xen boot parameter with `dom0=pvh`.
- `trigger under Qubes defaults: low` -- unreachable under Qubes OS defaults (dom0 is PV, `nr_irqs` is not capped below `highest_gsi() + 1`, and no unprivileged guest can call `mp_register_gsi()`).
- Confidence: `high` (allocation in `init_irq_data()`, capping in `ioapic_init()`, `ASSERT`-only check in `vioapic_init()`, and unchecked `irq_to_desc(gsi)` in `mp_register_gsi()` all directly verified in source).
