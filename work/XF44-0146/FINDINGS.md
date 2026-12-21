# Findings — Chunk X44-0146 (`xen/arch/x86/irq.c:2976-3083`)

## LEAD X44-0146-01 | xen/arch/x86/irq.c:3003 | allocate_and_map_gsi_pirq() and allocate_and_map_msi_pirq() accept *pirq_p == 0, colliding with the 0/-pirq unmapped sentinel and causing a NULL slot dereference on unmap

- **Path from attacker to line:**
  1. PV64 stub domain (`current->domain->target == d`) issues PV hypercall `do_physdev_op(PHYSDEVOP_map_pirq, arg)` (`xen/arch/x86/physdev.c:191,317-352`) with `map.domid = d->domain_id` and `map.pirq = 0` (`compat_physdev_op` shares the same path via `xen/arch/x86/x86_64/physdev.c:41,84`).
  2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:95,112-128`) passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`xen/include/xsm/dummy.h:93-95,449-454`) and calls either `allocate_and_map_gsi_pirq(d, *index, pirq_p)` (`physdev.c:120`) or `allocate_and_map_msi_pirq(d, *index, pirq_p, type, msi)` (`physdev.c:126`).
  3. `allocate_and_map_gsi_pirq()` (`xen/arch/x86/irq.c:3003,3010`) and `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3057,3064`) pass `*pirq_p` (`0`) to `allocate_pirq()` (`xen/arch/x86/irq.c:2924-2975`) and `map_domain_pirq()` (`xen/arch/x86/irq.c:2183-2399`), storing `radix_tree_int_to_ptr(0)` in `d->arch.irq_pirq` via `set_domain_irq_pirq()` (`xen/arch/x86/irq.c:1335-1341`).
  4. Subsequent `PHYSDEVOP_unmap_pirq` (`xen/arch/x86/physdev.c:363-379` -> `physdev_unmap_pirq()` at `physdev.c:140-166` -> `unmap_domain_pirq()` at `xen/arch/x86/irq.c:2402-2514`) or domain teardown (`free_domain_pirqs()` at `xen/arch/x86/irq.c:2516-2529`) invokes `clear_domain_irq_pirq()` (`xen/arch/x86/irq.c:1343-1349`) -> `radix_tree_replace_slot()` (`xen/include/xen/radix-tree.h:158-162`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `map.pirq` (`*pirq_p`) and `map.index` (`index`) in `struct physdev_map_pirq`.
  ```c
  /* xen/arch/x86/include/asm/irq.h:210-214 */
  #define domain_pirq_to_irq(d, pirq) pirq_field(d, pirq, arch.irq, 0)
  #define domain_irq_to_pirq(d, irq) ({                           \
      void *__ret = radix_tree_lookup(&(d)->arch.irq_pirq, irq);  \
      __ret ? radix_tree_ptr_to_int(__ret) : 0;                   \
  })
  ```
  ```c
  /* xen/arch/x86/irq.c:3002-3012 (and :3056-3066 for MSI) */
      write_lock(&d->event_lock);
      pirq = allocate_pirq(d, index, *pirq_p, irq, MAP_PIRQ_TYPE_GSI, NULL);
      if ( pirq < 0 )
      ...
      ret = map_domain_pirq(d, pirq, irq, MAP_PIRQ_TYPE_GSI, NULL);
  ```
  ```c
  /* xen/arch/x86/irq.c:2930-2972 */
      current_pirq = domain_irq_to_pirq(d, irq);
      if ( pirq < 0 )
          ...
      else if ( current_pirq && pirq != current_pirq )
          return -EEXIST;
      return pirq;
  ```
  ```c
  /* xen/arch/x86/irq.c:2199-2216 */
      if ( pirq < 0 || pirq >= d->nr_pirqs || irq <= 0 || irq >= nr_irqs )
          return -EINVAL;
      old_irq = domain_pirq_to_irq(d, pirq);
      old_pirq = domain_irq_to_pirq(d, irq);
      if ( (old_irq > 0 && (old_irq != irq) ) ||
           (old_pirq && (old_pirq != pirq)) )
          return 0;
  ```
  ```c
  /* xen/arch/x86/irq.c:1343-1357 */
  static void clear_domain_irq_pirq(struct domain *d, int irq, struct pirq *pirq)
  {
      pirq->arch.irq = 0;
      radix_tree_replace_slot(
          radix_tree_lookup_slot(&d->arch.irq_pirq, irq),
          radix_tree_int_to_ptr(0));
  }
  static void cleanup_domain_irq_pirq(struct domain *d, int irq,
                                      struct pirq *pirq)
  {
      if ( !pirq->evtchn )
          pirq_cleanup_check(pirq, d);
      radix_tree_delete(&d->arch.irq_pirq, irq);
  }
  ```
  - `shown`: `domain_irq_to_pirq(d, irq)` uses `0` as the sentinel meaning "not mapped", while `map_domain_pirq()` rejects `irq <= 0` (`:2199`) and auto-allocation (`get_free_pirq()` at `irq.c:2145,2152`) never returns `0` (`NR_ISA_IRQS` is 16). However, `allocate_and_map_gsi_pirq()` (`:3003`), `allocate_and_map_msi_pirq()` (`:3057`), `allocate_pirq()` (`:2931`), and `map_domain_pirq()` (`:2199`) check only `pirq < 0` and accept `*pirq_p == 0`.
  - `shown` (GSI dual-mapping and NULL slot dereference): When `allocate_and_map_gsi_pirq()` maps a permitted GSI `irq` to `*pirq_p = 0`, `set_domain_irq_pirq()` sets `info0->arch.irq = irq` and stores `radix_tree_int_to_ptr(0)` at `d->arch.irq_pirq[irq]`. Because `domain_irq_to_pirq(d, irq)` still returns `0`, a second `allocate_and_map_gsi_pirq()` call for the same GSI with `*pirq_p = P > 0` sees `current_pirq == 0` in `allocate_pirq()` and `old_pirq == 0` in `map_domain_pirq()`, tolerates `-EEXIST` in `prepare_domain_irq_pirq()` (`irq.c:1317-1322`), and sets `infoP->arch.irq = irq`. Two `struct pirq` nodes (`0` and `P`) now both hold `arch.irq == irq` against a single `d->arch.irq_pirq[irq]` radix-tree entry. When the first of the two `pirq`s is unmapped (via `PHYSDEVOP_unmap_pirq` or `free_domain_pirqs()` iterating `i = 0 .. d->nr_pirqs - 1` at `irq.c:2523-2525`), `cleanup_domain_irq_pirq()` deletes `irq` from `d->arch.irq_pirq` (`irq.c:1356`). When the second `pirq` is unmapped, `unmap_domain_pirq()` sees `info->arch.irq == irq > 0` (`:2418`), passes `BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))` (`:2475`, which reads `info->arch.irq`), and calls `clear_domain_irq_pirq()`, where `radix_tree_lookup_slot(&d->arch.irq_pirq, irq)` returns `NULL` and `radix_tree_replace_slot()` writes `*pslot = item` (`xen/include/xen/radix-tree.h:161`), causing a hypervisor NULL-pointer dereference and host crash.
  - `shown` (MSI forced-unbind `-0` collision and NULL slot dereference): In `allocate_and_map_msi_pirq()`, if an MSI `irq` is mapped to `*pirq_p = 0`, bound on `d` (e.g. via `XEN_DOMCTL_bind_pt_irq` at `xen/arch/x86/domctl.c:639`), and unmapped via `PHYSDEVOP_unmap_pirq` while still bound, `unmap_domain_pirq()` (`irq.c:2480-2486`) sets `info0->arch.irq = -irq`, writes `radix_tree_int_to_ptr(-pirq)` (`-0 == 0`) into `d->arch.irq_pirq[irq]`, and calls `msi_free_irq()` -> `destroy_irq(irq)` (`:2510`), returning `irq` to `IRQ_UNUSED`. Because `-0` is `0` rather than `< 0`, `allocate_pirq()` (`:2937`) cannot detect the pending forced unbind when a subsequent `create_irq()` re-allocates the same `irq` number for a new `pirq P > 0`. When `pirq 0` is later unbound (`pirq_guest_unbind()` at `irq.c:1856-1879`), it deletes `d->arch.irq_pirq[irq]` while `pirq P` still has `infoP->arch.irq == irq`, causing the same NULL-pointer dereference in `clear_domain_irq_pirq()` when `pirq P` is unmapped or `d` is destroyed.

- **Preconditions under Qubes defaults:**
  - Attacker runs in a PV64 Linux stub domain (`current->domain->target == d`) for an HVM qube with a passed-through PCI device (`sys-net`, `sys-usb`).
  - For the GSI path, the PCI device has a legacy interrupt line (`0 < irq < PCI_IRQ_LINE_LIMIT` in sysfs) mapped and permitted to the stub domain by `pci_add_dm_done()` (`tools/libs/light/libxl_pci.c:1394-1413`), and any existing mapping of that GSI on `d` is either not yet created or first unmapped by the stub domain via `PHYSDEVOP_unmap_pirq`. For the MSI path, `d` owns an MSI/MSI-X capable PCI device (`pci_get_pdev(d, msi->sbdf)` non-NULL), and `XEN_DOMCTL_bind_pt_irq` (`XSM_DM_PRIV` at `xen/arch/x86/domctl.c:608`) is also permitted to the stub domain (`irq_access_permitted(currd, irq)` holds while `creator_domid == currd->domain_id`).
  - XSM is disabled (`# CONFIG_XSM is not set` in `xen/.config`), so `xsm_map_domain_pirq(XSM_DM_PRIV, d)` and `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` allow `current->domain->target == d`.
  - Unestablished: none in source; whether a given hardware host's passed-through NIC/USB controller reports a non-zero sysfs `irq` line affects only the GSI variant (the MSI variant uses `create_irq()` on any MSI/MSI-X device assigned to `d`).

- **Decisive lab observation:**
  On a test Qubes host or nested Xen VM with a PCI device assigned to an HVM domain `d` with a PV64 stub domain, check the hypervisor return value when the stub domain calls `PHYSDEVOP_map_pirq` with `map.pirq = 0`: an unfixed hypervisor returns `0` (`map.pirq == 0`) instead of `-EINVAL`, and unmapping dual-mapped GSI pirqs (`0` and `P > 0`) or destroying `d` produces a Xen page fault in `clear_domain_irq_pirq` (`radix_tree_replace_slot` with `pslot == NULL`) on the serial console.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, `/srv/qubes-lab/repos/xen/xen/arch/x86/irq.c:2978-3084`): `allocate_pirq()`, `allocate_and_map_gsi_pirq()`, `allocate_and_map_msi_pirq()`, and `map_domain_pirq()` still check `pirq < 0` and accept `pirq == 0` (last commits on `2977-3083` are `24f204748e`, `4f78438b45`, `9875c69c4b`).
  - `xsa-history.tsv`: `XSA-46` (`545607eb3cfe`) disallowed IRQ 0 (`irq <= 0`), not `pirq == 0`; none of the 9 `irq.c` XSAs fixed `pirq == 0`.
  - Tracker grep (`/srv/qubes-lab/tracker`): calibration scoring note `work/XFC-SCORE-20261220/DETAILS.md:15` mentions an unverified calibration lead `C-0001-03 (map_domain_pirq:2199, pirq == 0 accepted)` on `calib/1/`; no advisory or upstream report exists in `advisories/` or `docs/submissions.md`.

- **Comparison with r43:**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:2902-3061` (`allocate_pirq` at `:2909`, `allocate_and_map_gsi_pirq` at `:2981`, `allocate_and_map_msi_pirq` at `:3035`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:allocate_and_map_gsi_pirq` and `xenidx.py query --tree r44 "validate pirq number non-negative or positive before mapping irq to pirq radix tree"`.
  - Checked top hits:
    - `allocate_pirq` (`xen/arch/x86/irq.c:2924-2975`, chunk `X44-0145`) and `map_domain_pirq` (`irq.c:2183-2399`): shared root checks (`pirq < 0` instead of `pirq <= 0`).
    - `physdev_hvm_map_pirq` (`xen/arch/x86/physdev.c:78-80`) and `map_domain_emuirq_pirq` (`irq.c:2808-2867`): `emuirq_pirq` uses `IRQ_UNBOUND` (`-1`), not `0`, as its unmapped sentinel (`asm/irq.h:218-222`), so `pirq == 0` does not collide with the `emuirq_pirq` sentinel there.
    - `evtchn_bind_pirq` (`xen/common/event_channel.c:634-637`): accepts `unsigned int pirq == 0`, which is only reachable once `pirq 0` has been mapped (or on HVM `has_pirq` domains).

- **Optional features and Qubes defaults:**
  - PV64 Linux stub domain (`linux-stubdom`): enabled by default (`True`) for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - PCI passthrough to HVM driver domains (`sys-net`, `sys-usb`): enabled by default for network/USB qubes (`qubes-core-admin/templates/libvirt/xen.xml:180-185`); legacy GSI mapping to stubdom is compiled in on x86 (`CONFIG_PCI_SUPP_LEGACY_IRQ` in `tools/libs/light/Makefile:43` and `tools/libs/light/libxl_pci.c:1303,1394-1413`); guest cannot change it.
  - XSM (`CONFIG_XSM`): off by default (`# CONFIG_XSM is not set` in `xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: high` — `0` is explicitly reserved as the unmapped sentinel of `domain_irq_to_pirq()` and cannot represent `-pirq < 0` on forced unbind, yet `pirq == 0` is accepted and leads to a deterministic NULL slot dereference in `clear_domain_irq_pirq()`.
  - `trigger under Qubes defaults: high` — a compromised PV64 stub domain of `sys-net` or `sys-usb` is authorized by `XSM_DM_PRIV` to call `PHYSDEVOP_map_pirq`, `PHYSDEVOP_unmap_pirq`, and `XEN_DOMCTL_bind_pt_irq` on its target HVM domain.

---

## LEAD X44-0146-02 | xen/arch/x86/irq.c:3070 | allocate_and_map_msi_pirq() permanently leaks global host IRQ and x86 vector when map_domain_pirq() returns 0 on an already-mapped target pirq

- **Path from attacker to line:**
  1. PV64 stub domain (`current->domain->target == d`) issues PV hypercall `do_physdev_op(PHYSDEVOP_map_pirq, arg)` (`xen/arch/x86/physdev.c:191,317-352`) with `map.domid = d->domain_id`, `map.type = MAP_PIRQ_TYPE_MSI` (or `MAP_PIRQ_TYPE_MSI_SEG` / `MAP_PIRQ_TYPE_MULTI_MSI`), `map.index = -1`, and `map.pirq` set to any already-mapped `pirq` of `d` (such as `2`, pre-mapped to ISA cascade IRQ 2 on every x86 domain by `init_domain_irq_mapping()` at `xen/arch/x86/irq.c:1368-1381`, or any mapped passthrough `pirq`).
  2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:112,123-128`) passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, takes `read_lock(&d->pci_lock)`, and calls `allocate_and_map_msi_pirq(d, *index, pirq_p, type, msi)`.
  3. `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3035-3036`) calls `create_irq(NUMA_NO_NODE, true)` (`xen/arch/x86/irq.c:265-315`), then calls `allocate_pirq()` (`:3057`) and `map_domain_pirq()` (`:3064`).
  4. `map_domain_pirq()` (`xen/arch/x86/irq.c:2206-2216`) sees `old_irq > 0 && old_irq != irq` and returns `0`, so `allocate_and_map_msi_pirq()` reaches `if ( ret )` (`xen/arch/x86/irq.c:3070`) with `ret == 0` and skips `destroy_irq(irq)` (`:3077`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `map.type`, `map.index` (`-1`), and `map.pirq` (`*pirq_p`).
  ```c
  /* xen/arch/x86/irq.c:3034-3080 */
      case MAP_PIRQ_TYPE_MULTI_MSI:
          if( irq == -1 )
              irq = create_irq(NUMA_NO_NODE, true);
  ...
      write_lock(&d->event_lock);
      pirq = allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr);
      if ( pirq < 0 )
      {
          ret = pirq;
          goto done;
      }

      ret = map_domain_pirq(d, pirq, irq, type, msi);
      if ( !ret )
          *pirq_p = pirq;

   done:
      write_unlock(&d->event_lock);
      if ( ret )
      {
          switch ( type )
          {
          case MAP_PIRQ_TYPE_MSI:
              if ( index == -1 )
          case MAP_PIRQ_TYPE_MULTI_MSI:
                  destroy_irq(irq);
              break;
          }
      }
  ```
  ```c
  /* xen/arch/x86/irq.c:2206-2216 */
      old_irq = domain_pirq_to_irq(d, pirq);
      old_pirq = domain_irq_to_pirq(d, irq);

      if ( (old_irq > 0 && (old_irq != irq) ) ||
           (old_pirq && (old_pirq != pirq)) )
      {
          dprintk(XENLOG_G_WARNING,
                  "dom%d: pirq %d or irq %d already mapped (%d,%d)\n",
                  d->domain_id, pirq, irq, old_pirq, old_irq);
          return 0;
      }
  ```
  - `shown`: `create_irq(NUMA_NO_NODE, true)` transitions a free dynamic `irq_desc` (`nr_irqs_gsi <= irq < nr_irqs`) from `IRQ_UNUSED` to `IRQ_RESERVED` (`irq.c:273`), allocates an x86 CPU interrupt vector via `assign_irq_vector()` (`:291`), grants `irq_permit_access(current->domain, irq)`, and sets `desc->arch.creator_domid = current->domain->domain_id` (`:305-311`).
  - `shown`: Because `irq` was just allocated, `domain_irq_to_pirq(d, irq)` is `0`, so `allocate_pirq()` (`:2930,2967`) returns `*pirq_p` without checking whether `*pirq_p` is already mapped to a different IRQ. In `map_domain_pirq()`, `old_irq = domain_pirq_to_irq(d, pirq)` is `> 0` (`old_irq != irq`), so `map_domain_pirq()` returns `0` at `:2215` before `pci_get_pdev(d, msi->sbdf)` (`:2260`) and without recording `irq` in `d->pirq_tree`, `d->arch.irq_pirq`, or any `msi_desc`.
  - `shown`: Because `ret == 0`, `allocate_and_map_msi_pirq()` skips `destroy_irq(irq)` at `:3070-3080`. When `d` and the stub domain are later destroyed, `free_domain_pirqs()` (`irq.c:2516-2529`), `pci_cleanup_msi()` (`msi.c:1223-1229`), and `rangeset_destroy(d->irq_caps)` never invoke `destroy_irq()` on the unreferenced `irq`, leaving `desc->arch.used == IRQ_RESERVED` and its assigned x86 vector permanently leaked until host reboot.
  - `shown`: Every x86 domain `d` (even an HVM qube with zero PCI devices passed through) has at least `pirq = 2` mapped to ISA IRQ 2 (`domain_pirq_to_irq(d, 2) == 2 > 0`) at domain creation, because `init_IO_APIC_traps()` (`xen/arch/x86/io_apic.c:1749-1751`) clears bit 2 of `io_apic_irqs` via `make_8259A_irq(2)` (`!irq_to_vector(2)` for the 8259A cascade line) and `init_domain_irq_mapping(d)` (`xen/arch/x86/irq.c:1368-1381`, called from `arch_domain_create()` at `xen/arch/x86/domain.c:896`) maps every `!IO_APIC_IRQ(i)` legacy IRQ `1..15`.
  - `inferred`: Repeating `PHYSDEVOP_map_pirq` exhausts all dynamic host IRQs (`nr_irqs - nr_irqs_gsi`) and x86 CPU vectors, causing host-wide denial of service for subsequent MSI/MSI-X allocations by dom0 and other qubes.

- **Preconditions under Qubes defaults:**
  - Attacker runs in any compromised PV64 Linux stub domain (`current->domain->target == d`), regardless of whether `d` has PCI passthrough devices.
  - XSM is disabled (`# CONFIG_XSM is not set` in `xen/.config`).
  - Unestablished: none.

- **Decisive lab observation:**
  Inspect `xl debug-keys i` (`dump_irqs`) or dynamic `create_irq()` availability before and after invoking `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI`, `index = -1`, `pirq = 2`) from a test HVM qube's stub domain, then destroy both the HVM qube and its stub domain: the newly allocated dynamic IRQ and vector remain allocated after domain teardown, and repeated calls cause subsequent MSI allocations across the host to fail with `-ENOSPC` / `-EINVAL`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, `/srv/qubes-lab/repos/xen/xen/arch/x86/irq.c:3021-3084` and `:2209-2216`): identical code, unfixed at `HEAD`.
  - `xsa-history.tsv`: `XSA-46` (`545607eb3cfe`) added `irq_permit_access`/`irq_deny_access` in `create_irq`/`destroy_irq`, and `XSA-237` (`3308374b1be7`) added `pci_get_pdev(d, msi->sbdf)` at `:2260`, after the `:2215` `return 0` site; neither fixed this leak.
  - Tracker grep (`/srv/qubes-lab/tracker`): independently reported from the caller side in sibling wave lane `work/XF44-0011/FINDINGS.md:37` (`LEAD X44-0011-02 | xen/arch/x86/physdev.c:126`, which noted `sys-net`/`sys-usb` passthrough pirqs; here we additionally show pre-mapped ISA `pirq = 2` makes it reachable from any HVM stub domain without PCI passthrough). Not in `advisories/` or `docs/submissions.md`.

- **Comparison with r43:**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:2998-3061` and `:2186-2196`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:allocate_and_map_msi_pirq` and `xenidx.py query --tree r44 "create_irq allocate dynamic MSI irq and destroy_irq on failure"`.
  - Checked all `create_irq()` callers in `r44` (`ns16550.c:433`, `amd/iommu_init.c:738`, `vtd/iommu.c:1223`, `hpet.c:373`, `irq.c:2313`, `irq.c:3036`):
    - Boot/hardware callers (`ns16550`, `iommu`, `hpet`) pass `grant_access = false` and are unreachable from guests.
    - `map_domain_pirq()` multi-MSI loop (`irq.c:2313`) stores `msi_desc[nr].irq = irq` (`:2320`) before any `return 0` is possible and frees it on error via `msi_free_irq(msi_desc)` (`:2372`) — EXCEPT if `prepare_domain_irq_pirq(d, irq, pirq + nr, &info)` fails at `:2314-2317` before `msi_desc[nr].irq = irq` at `:2320`! (Note: `irq.c:2313-2320` is outside chunk `X44-0146`, in `map_domain_pirq`, where if `irq >= 0` and `prepare_domain_irq_pirq` returns `-ENOMEM`, `msi_desc[nr].irq` is still `-1` so `msi_free_irq` also leaks that `irq`.)

- **Optional features and Qubes defaults:**
  - PV64 Linux stub domain (`linux-stubdom`): enabled by default (`True`) for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - XSM (`CONFIG_XSM`): off by default (`# CONFIG_XSM is not set` in `xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: high` — `allocate_and_map_msi_pirq()` treats `map_domain_pirq() == 0` as having consumed `irq`, leaking a global host `irq_desc` and x86 interrupt vector permanently across domain destruction.
  - `trigger under Qubes defaults: high` — reachable in one hypercall from any compromised PV64 stub domain of any HVM qube (with or without PCI passthrough).

---

## LEAD X44-0146-03 | xen/arch/x86/irq.c:3057 | allocate_and_map_msi_pirq() forwards *pirq_p >= 0 for MAP_PIRQ_TYPE_MULTI_MSI without validating msi->entry_nr or contiguous pirq bounds

- **Path from attacker to line:**
  1. PV64 stub domain (`current->domain->target == d`) issues PV hypercall `do_physdev_op(PHYSDEVOP_map_pirq, arg)` (`xen/arch/x86/physdev.c:191,317-352`) with `map.domid = d->domain_id`, `map.type = MAP_PIRQ_TYPE_MULTI_MSI`, `map.table_base = 0` (checked at `physdev.c:333-334`), `map.pirq >= 0` (`< d->nr_pirqs`), and `map.entry_nr = 0` or `map.entry_nr >= 2`.
  2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:112,124-128`) passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` and calls `allocate_and_map_msi_pirq(d, *index, pirq_p, type, msi)`.
  3. `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3034-3064`) does not validate `msi->entry_nr` or `*pirq_p`, calling `allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr)` (`:3057`), which skips its `if ( pirq < 0 )` validation block (`xen/arch/x86/irq.c:2931,2941-2959`), and then calls `map_domain_pirq(d, pirq, irq, type, msi)` (`:3064`).
  4. `map_domain_pirq()` calls `pci_enable_msi()` -> `__pci_enable_msi()` -> `msi_capability_init()` -> `alloc_msi_entry(msi->entry_nr)` (`xen/arch/x86/msi.c:479-497,593-636`) and loops `nr = 1 .. msi->entry_nr - 1` (`xen/arch/x86/irq.c:2289-2342`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `map.type` (`MAP_PIRQ_TYPE_MULTI_MSI`), `map.pirq` (`*pirq_p >= 0`), `map.entry_nr` (`msi->entry_nr`), and `map.bus`/`map.devfn` (`msi->sbdf` of an MSI-capable PCI device assigned to `d`).
  ```c
  /* xen/arch/x86/irq.c:3027-3064 */
      switch ( type )
      {
      case MAP_PIRQ_TYPE_MSI:
          if ( !msi->table_base )
              msi->entry_nr = 1;
          irq = index;
          fallthrough;
      case MAP_PIRQ_TYPE_MULTI_MSI:
          if( irq == -1 )
              irq = create_irq(NUMA_NO_NODE, true);
  ...
      write_lock(&d->event_lock);
      pirq = allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr);
      ...
      ret = map_domain_pirq(d, pirq, irq, type, msi);
  ```
  ```c
  /* xen/arch/x86/irq.c:2931-2959 */
      if ( pirq < 0 )
      {
          if ( current_pirq )
              ...
          else if ( type == MAP_PIRQ_TYPE_MULTI_MSI )
          {
              if ( *nr <= 0 || *nr > MAX_MSI_IRQS )
                  return -EDOM;
              if ( *nr != 1 && !iommu_intremap )
                  return -EOPNOTSUPP;
              ...
              pirq = get_free_pirqs(d, *nr);
  ```
  ```c
  /* xen/arch/x86/msi.c:483-489, 608-636 */
      if ( nvec > dev->msi_maxvec )
          return dev->msi_maxvec;
      ...
      entry = alloc_msi_entry(nvec); /* xmalloc_array(struct msi_desc, 0) -> ZERO_BLOCK_PTR */
      ...
      INIT_LIST_HEAD(&entry->list);  /* dereferences 0xBAD0BAD0BAD0BAD0UL -> #GP */
  ```
  - `shown` (`msi->entry_nr == 0` -> hypervisor `#GP` crash): When `*pirq_p` is in `[0, d->nr_pirqs)` (and not already mapped) and `msi->entry_nr == 0`, `allocate_pirq()` skips `if ( pirq < 0 )` and returns `*pirq_p`. In `msi_capability_init()`, `nvec` (`0`) satisfies `0 <= dev->msi_maxvec` (`msi.c:608`), `multi_msi_enable(control, 0)` evaluates `fls(0) - 1 == -1`, and `alloc_msi_entry(0)` calls `xmalloc_array(struct msi_desc, 0)`, which returns `ZERO_BLOCK_PTR` (`(void *)0xBAD0BAD0BAD0BAD0UL`, `xen/arch/x86/include/asm/config.h:53`, `xen/common/xmalloc_tlsf.c:613-614`). `INIT_LIST_HEAD(&entry->list)` (`msi.c:487`, or `entry->msi.nvec = nvec` at `msi.c:635` if optimized) dereferences the non-canonical pointer and panics the Xen hypervisor with `#GP`.
  - `shown` (`msi->entry_nr >= 2` -> unchecked `pirq + nr` out-of-range and overwrite): When `*pirq_p` is in `[0, d->nr_pirqs)` and `2 <= msi->entry_nr <= dev->msi_maxvec` (`dev->msi_maxvec <= 32`), `allocate_pirq()` skips `!iommu_intremap`, power-of-2 rounding of `msi->entry_nr`, `pirq + nr < d->nr_pirqs`, and checking whether `pirq + 1 .. pirq + entry_nr - 1` are free. In `map_domain_pirq()` (`irq.c:2199,2314-2342`), only vector 0's `pirq < d->nr_pirqs` and `old_irq` are checked:
    1. If `pirq + nr >= d->nr_pirqs` (e.g., `pirq = d->nr_pirqs - 1`, `entry_nr = 2`), `prepare_domain_irq_pirq()` inserts `pirq + nr` into `d->pirq_tree` above `d->nr_pirqs`, where `unmap_domain_pirq()` (`pirq >= d->nr_pirqs` check on primary, or `free_domain_pirqs()` scanning only `< d->nr_pirqs` if primary fails/differs) violates the `pirq < d->nr_pirqs` domain invariant.
    2. If `pirq + nr` (`nr >= 1`) is already mapped to another physical IRQ `old_irq2`, `prepare_domain_irq_pirq()` retrieves the existing `struct pirq *info` (`pirq_get_info` at `irq.c:1323`) and `set_domain_irq_pirq()` (`irq.c:2308,2376`) overwrites `info->arch.irq = new_irq` without unmapping `old_irq2`. When `old_irq2`'s original MSI primary or `unmap_domain_pirq()` later runs, `BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))` or `BUG_ON(desc->msi_desc != msi_desc + i)` at `xen/arch/x86/irq.c:2475-2476` triggers a hypervisor `BUG()` panic.

- **Preconditions under Qubes defaults:**
  - Attacker runs in a PV64 Linux stub domain (`current->domain->target == d`) whose target HVM domain `d` owns an MSI-capable PCI device (`dev->msi_pos != 0`, e.g. `sys-net` or `sys-usb`; for `entry_nr == 0`, single-vector MSI capability `msi_maxvec >= 1` suffices; for `entry_nr >= 2`, multi-message MSI capability `msi_maxvec >= 2` is needed).
  - XSM is disabled (`# CONFIG_XSM is not set` in `xen/.config`).
  - Unestablished: none.

- **Decisive lab observation:**
  On an HVM driver domain (`sys-net`/`sys-usb`) with an MSI-capable PCI device, calling `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MULTI_MSI`, `table_base = 0`, `pirq = 30`, `entry_nr = 0`) from the stub domain must return `-EDOM` (`-33`) rather than causing a Xen `GENERAL PROTECTION FAULT` at `alloc_msi_entry` / `pci_enable_msi`, and `entry_nr = 2` with `pirq = d->nr_pirqs - 1` or overlapping an active `pirq + 1` must be rejected with `-EINVAL` / `-EBUSY`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, `/srv/qubes-lab/repos/xen/xen/arch/x86/irq.c:2931-2976,3021-3084`): unfixed at `HEAD`.
  - `xsa-history.tsv`: `XSA-458` (`57338346f29c`) fixed a double-unlock on the `MAP_PIRQ_TYPE_MULTI_MSI` loop error path in `map_domain_pirq()`, not the missing validation when `pirq >= 0`.
  - Tracker and earlier lane grep: previously found and live-reproduced in earlier lane `EXP-U39` (`EXP-U39-03`, `/srv/qubes-lab/runs/completion-20261212/EXP-U39/finding-03/report.md`, attributed primarily to `allocate_pirq()` in chunk `X44-0145`, and noted in calibration chunk `C-0001-01`). Recorded here because `allocate_and_map_msi_pirq()` (`irq.c:3057`) is the sole `MAP_PIRQ_TYPE_MULTI_MSI` caller of `allocate_pirq()`. Not yet listed in `docs/submissions.md`.

- **Comparison with r43:**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:2909-2953,2998-3061`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:allocate_and_map_msi_pirq` and `xenidx.py query --tree r44 "validate multi-MSI entry_nr vector count and contiguous pirq range"`.
  - Checked hits:
    - `vpci_msi_enable()` (`xen/arch/x86/hvm/vmsi.c:903-925`): always passes `pirq = INVALID_PIRQ` (`-1`) and `vectors` from `vpci_msi_arch_enable()` (`1..32` power of 2 from PCI MSI Multiple Message Enable field), so it always enters `allocate_pirq()`'s `pirq < 0` branch.
    - `__pci_enable_msix()` (`xen/arch/x86/msi.c:1070`): checks `(unsigned int)msi->entry_nr >= pdev->msix->nr_entries` for MSI-X (`MAP_PIRQ_TYPE_MSI` with `table_base != 0`).

- **Optional features and Qubes defaults:**
  - PV64 Linux stub domain (`linux-stubdom`): default `True` for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - PCI passthrough of MSI-capable devices: default on `sys-net` and `sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:180-185`); guest cannot change it.
  - IOMMU interrupt remapping (`iommu_intremap`): defaults to `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`); guest cannot change it.

- **Ratings:**
  - `defect: high` — missing `MAP_PIRQ_TYPE_MULTI_MSI` count and range validation when `*pirq_p >= 0` directly causes a hypervisor `#GP` crash (`entry_nr == 0`) or `pirq_tree` out-of-range / `BUG_ON` crash (`entry_nr >= 2`).
  - `trigger under Qubes defaults: high` — directly reachable from the default PV64 stub domain of `sys-net` or `sys-usb`.

---

## LEAD X44-0146-04 | xen/arch/x86/irq.c:3036 | allocate_and_map_msi_pirq() allocates and destroys dynamic MSI IRQ outside d->event_lock, racing concurrent explicit-index mapping on multi-vCPU callers

- **Path from attacker to line:**
  1. On a caller domain with `>= 2` vCPUs authorized by `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, vCPU 0 invokes `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317,352` -> `physdev_map_pirq()` at `physdev.c:126` -> `allocate_and_map_msi_pirq()` at `xen/arch/x86/irq.c:3020`) with `type = MAP_PIRQ_TYPE_MSI`, `index = -1`, and parameters that fail `allocate_pirq()` or `map_domain_pirq()` (e.g., an unassigned `sbdf` returning `-ENODEV` at `irq.c:2260-2262`).
  2. vCPU 0 runs `irq = create_irq(NUMA_NO_NODE, true)` (`xen/arch/x86/irq.c:3036`), which grants `irq_permit_access(current->domain, irq)` (`irq.c:305`) before `write_lock(&d->event_lock)` (`:3056`), fails `map_domain_pirq()`, and releases `write_unlock(&d->event_lock)` (`:3069`) before calling `destroy_irq(irq)` (`:3077`).
  3. Between vCPU 0's `create_irq()` (`:3036`) / `write_unlock(&d->event_lock)` (`:3069`) and `destroy_irq(irq)` (`:3077`), vCPU 1 of the same caller invokes `PHYSDEVOP_map_pirq` with `type = MAP_PIRQ_TYPE_MSI`, `index = irq`, `pirq = P`, and a valid `sbdf` owned by `d`, succeeding in `map_domain_pirq()` (`irq.c:2196,2264-2378`), after which vCPU 0 runs `destroy_irq(irq)` (`irq.c:317-366`) on the now-live `irq`.

- **What the attacker controls and what goes wrong:**
  Two vCPUs of the calling domain concurrently control `map.index` (`-1` on vCPU 0; guessed/observed `irq` in `[nr_irqs_gsi, nr_irqs)` on vCPU 1), `map.pirq`, and `map.bus`/`map.devfn`.
  ```c
  /* xen/arch/x86/irq.c:3035-3080 */
          if( irq == -1 )
              irq = create_irq(NUMA_NO_NODE, true);
  ...
      write_lock(&d->event_lock);
      pirq = allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr);
      ...
      ret = map_domain_pirq(d, pirq, irq, type, msi);
      if ( !ret )
          *pirq_p = pirq;

   done:
      write_unlock(&d->event_lock);
      if ( ret )
      {
          switch ( type )
          {
          case MAP_PIRQ_TYPE_MSI:
              if ( index == -1 )
          case MAP_PIRQ_TYPE_MULTI_MSI:
                  destroy_irq(irq);
              break;
          }
      }
  ```
  - `shown`: Because `create_irq(NUMA_NO_NODE, true)` grants `irq_permit_access(current->domain, irq)` immediately (`irq.c:305`) while `desc->handler == &no_irq_type` (`irq.c:280`), vCPU 1's concurrent `map_domain_pirq(d, P, irq, MAP_PIRQ_TYPE_MSI, valid_msi)` passes `irq_access_permitted(current->domain, irq)` (`:2196`), allocates and links `msi_desc` (`msi_desc->irq = irq`) onto `pdev->msi_list`, sets `desc->msi_desc = msi_desc`, and binds `d->pirq_tree[P]` -> `irq`.
  - `shown`: When vCPU 0 then executes `destroy_irq(irq)` (`irq.c:317-366`) without re-checking whether `irq` became mapped, `destroy_irq()` clears `desc->msi_desc = NULL` (`:350`), resets `desc->handler = &no_irq_type` (`:358`), and marks `desc->arch.used = IRQ_UNUSED` (`_clear_irq_vector` at `irq.c:246`), while `msi_desc` remains on `pdev->msi_list` with `msi_desc->irq == irq` and `infoP->arch.irq` remains `irq`.
  - `shown`: Once a later `create_irq()` re-allocates `irq` to another MSI/MSI-X device (`desc->msi_desc = other_msi_desc`), `unmap_domain_pirq(d, P)` (`irq.c:2426-2510`) reads `desc->msi_desc` (`other_msi_desc`) and disables/frees the other device's `msi_desc` (or hits `BUG_ON(desc->msi_desc != msi_desc + i)` at `:2476`), and `pci_cleanup_msi(pdev)` (`msi.c:1212-1229`) calls `destroy_irq(irq)` a second time on the re-allocated `irq`.

- **Preconditions under Qubes defaults:**
  - Requires a non-dom0 caller authorized by `xsm_map_domain_pirq(XSM_DM_PRIV, d)` that has at least 2 vCPUs and whose target HVM domain `d` owns an MSI/MSI-X PCI device.
  - Under Qubes defaults, `libxl__spawn_stub_dm()` configures PV64 stub domains with `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so a default stub domain has only 1 vCPU and cannot execute two hypercalls concurrently.
  - Unestablished: none.

- **Decisive lab observation:**
  With a 2-vCPU device-model stub domain targeting an HVM domain with a passed-through MSI device, racing failing `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI`, `index = -1`) on vCPU 0 against valid `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI`, `index = <created_irq>`) on vCPU 1 leaves `d`'s mapped `pirq` pointing at an `IRQ_UNUSED` descriptor (`desc->msi_desc == NULL` in `dump_irqs`) and triggers cross-descriptor teardown or `BUG_ON` when another MSI is allocated and unmapped.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, `/srv/qubes-lab/repos/xen/xen/arch/x86/irq.c:3021-3084`): unfixed at `HEAD`.
  - `xsa-history.tsv`: `XSA-46` (`545607eb3cfe`) and commit `92d9101eab` ("x86: allow stubdom access to irq created for msi") introduced `create_irq(NUMA_NO_NODE, true)` granting caller `irq_caps` before `d->event_lock`; no XSA covers this race.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for this race.

- **Comparison with r43:**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:2998-3061`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:allocate_and_map_msi_pirq` and `xenidx.py query --tree r44 "create_irq allocate dynamic MSI irq and destroy_irq on failure"`.
  - Checked hits: in `map_domain_pirq()` (`irq.c:2313`), `create_irq(NUMA_NO_NODE, true)` for secondary multi-MSI vectors runs while `write_lock(&d->event_lock)` is already held, preventing a second `map_domain_pirq()` on the same target `d` from interleaving before rollback.

- **Optional features and Qubes defaults:**
  - Stub domain vCPU count (`dm_config->b_info.max_vcpus`): hardcoded to `1` in `libxl__spawn_stub_dm()` (`tools/libs/light/libxl_dm.c:2085`), not overridden by `qubes-core-admin/templates/libvirt/xen.xml:195-226`; guest cannot change it.
  - XSM (`CONFIG_XSM`): off by default (`# CONFIG_XSM is not set` in `xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: high` — `create_irq(..., true)` publishes `irq` into `current->domain->irq_caps` outside `d->event_lock` without marking the `irq` exclusive until `map_domain_pirq()`, allowing `destroy_irq(irq)` on the error path to tear down an `irq` concurrently bound by another vCPU.
  - `trigger under Qubes defaults: low` — default Qubes PV64 stub domains are single-vCPU (`max_vcpus = 1` in `libxl_dm.c:2085`), preventing concurrent hypercalls from the same stub domain unless stubdom vCPU count or XSM device-model assignment is modified.
