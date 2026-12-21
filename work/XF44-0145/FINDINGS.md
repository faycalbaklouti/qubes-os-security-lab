# Findings — Chunk X44-0145 (`xen/arch/x86/irq.c:1497-2975`)

## LEAD X44-0145-01 | xen/arch/x86/irq.c:1797 | __pirq_guest_unbind drops desc->lock while action->nr_guests != 0 and reuses stale action

- **Call chain:**
  - PV event channel close path: `do_event_channel_op(EVTCHNOP_close)` (`xen/common/event_channel.c:1416-1421`) -> `evtchn_close` (`xen/common/event_channel.c:704,740`) -> `pirq_guest_unbind` (`xen/arch/x86/irq.c:1845,1866`) -> `__pirq_guest_unbind` (`xen/arch/x86/irq.c:1760,1790-1842`).
  - HVM passthrough unbind / unmap path (callable from a PV64 device-model stub domain): `do_domctl(XEN_DOMCTL_unbind_pt_irq)` (`xen/arch/x86/domctl.c:673`) -> `pt_irq_destroy_bind` (`xen/drivers/passthrough/x86/hvm.c:574,689`) -> `pirq_guest_unbind` (`xen/arch/x86/irq.c:1845,1866`) -> `__pirq_guest_unbind` (`xen/arch/x86/irq.c:1760`), or `do_physdev_op(PHYSDEVOP_unmap_pirq)` (`xen/arch/x86/physdev.c:363,375`) -> `physdev_unmap_pirq` (`xen/arch/x86/physdev.c:140,161`) -> `unmap_domain_pirq` (`xen/arch/x86/irq.c:2402,2452`) -> `pirq_guest_force_unbind` (`xen/arch/x86/irq.c:1881,1909`) -> `__pirq_guest_unbind` (`xen/arch/x86/irq.c:1760`).

- **Inputs, missing check, and quoted code:**
  Two domains `d1` and `d2` bound with `will_share = 1` to the same `ACKTYPE_EOI` host `irq_desc` each hold only their own `write_lock(&d->event_lock)` when unbinding (`xen/arch/x86/irq.c:1851,1888`); cross-domain serialization on `irq_guest_action_t *action` relies solely on `desc->lock`. In `__pirq_guest_unbind` (`xen/arch/x86/irq.c:1775-1842`):
  ```c
      for ( i = 0; (i < action->nr_guests) && (action->guest[i] != d); i++ )
          continue;
      BUG_ON(i == action->nr_guests);
      memmove(&action->guest[i], &action->guest[i+1],
              (action->nr_guests-i-1) * sizeof(action->guest[0]));
      action->nr_guests--;

      switch ( action->ack_type )
      {
      ...
      case ACKTYPE_EOI:
          /* NB. If #guests == 0 then we clear the eoi_map later on. */
          if ( test_and_clear_bool(pirq->masked) &&
               (--action->in_flight == 0) &&
               (action->nr_guests != 0) )
          {
              cpumask_copy(&cpu_eoi_map, action->cpu_eoi_map);
              spin_unlock_irq(&desc->lock);
              on_selected_cpus(&cpu_eoi_map, set_eoi_ready, desc, 0);
              spin_lock_irq(&desc->lock);
          }
          break;
      }

      BUG_ON(pirq->masked);

      if ( action->nr_guests != 0 )
          return NULL;

      BUG_ON(action->in_flight != 0);
      desc->handler->disable(desc);
      desc->status |= IRQ_DISABLED;
      ...
      desc->action = NULL;
      desc->status &= ~(IRQ_GUEST|IRQ_INPROGRESS);
      desc->handler->shutdown(desc);

      /* Caller frees the old guest descriptor block. */
      return action;
  ```
  When `d1` unbinds while `pirq->masked` is true, `--action->in_flight == 0`, and `action->nr_guests != 0` (`d2` is still bound), `d1` drops `desc->lock` at line 1797 to send the `set_eoi_ready` IPI and re-locks `desc->lock` at line 1799. Because `d1` already removed itself from `action->guest[]` and observed `action->nr_guests != 0` before dropping `desc->lock`, `d1` was not the final guest; however, instead of returning `NULL`, `__pirq_guest_unbind` re-reads `if ( action->nr_guests != 0 )` at line 1810 through the cached local pointer `action` without checking whether `guest_action(desc)` changed or was freed while `desc->lock` was dropped. If `d2` concurrently unbinds on another CPU while `desc->lock` is unlocked, `d2` decrements `action->nr_guests` to `0`, clears `desc->action = NULL`, returns `action` to `pirq_guest_unbind` (`xen/arch/x86/irq.c:1866-1875`), and runs `kill_timer(&oldaction->eoi_timer)`, `free_cpumask_var(oldaction->cpu_eoi_map)`, and `xfree(oldaction)`.
  - `shown`: After re-acquiring `desc->lock` at line 1799, the first caller reads `action->nr_guests`, `action->in_flight`, and `action->cpu_eoi_map` (lines 1810, 1813, 1826, 1835) from an `irq_guest_action_t` object that the concurrent final unbinder has already detached from `desc->action` and freed (use-after-free).
  - `shown`: If the freed `action->nr_guests` word still reads `0`, the first caller also returns the same `action` pointer at line 1842 to `pirq_guest_unbind` / `pirq_guest_force_unbind`, executing `kill_timer`, `free_cpumask_var`, and `xfree(oldaction)` a second time (double free) or hitting `BUG_ON(action->in_flight != 0)` / `BUG_ON(!cpumask_empty(action->cpu_eoi_map))` if the freed heap block was modified (hypervisor crash).
  - `shown`: If a domain re-binds `desc` before the first caller re-acquires `desc->lock` at line 1799 (or during line 1830's second lock drop), lines 1837-1839 overwrite the newly installed `desc->action = NULL`, clear `IRQ_GUEST`, and shut down the active interrupt controller while leaking the newly allocated `irq_guest_action_t`.

- **Preconditions under Qubes defaults:**
  Requires two domains sharing a single host IRQ (`will_share = 1`, e.g., `PT_IRQ_TYPE_PCI` where `!is_hardware_domain(d)` sets `share = BIND_PIRQ__WILL_SHARE` at `xen/drivers/passthrough/x86/hvm.c:490`, or PV `BIND_PIRQ__WILL_SHARE`) whose controller `irq_acktype(desc)` returns `ACKTYPE_EOI` (`xen/arch/x86/irq.c:1590,1597`). Under `irq_acktype`, MSIs are non-shareable (`will_share = 0` in `pt_irq_create_bind`), and `IO-APIC-level` returns `ACKTYPE_EOI` only when `ioapic_ack_new` is true (`ioapic_level_type.ack == irq_complete_move`, `xen/arch/x86/io_apic.c:2020-2022`). On x86 hardware where the local APIC supports directed EOI (`directed_eoi_enabled = true`, `xen/arch/x86/apic.c:357-358`), Xen switches `ioapic_ack_new` to `false` unless `ioapic_ack=new` was forced on the Xen command line; on hardware or virtualized IO-APICs without directed EOI support, `ioapic_ack_new` remains `true` by default (`xen/arch/x86/io_apic.c:55`). Also requires two separate driver domains (e.g., `sys-net` and `sys-usb`) to be assigned PCI functions that route to the same shared physical IO-APIC GSI. Whether common Qubes-certified hardware lacks directed EOI while sharing one physical GSI across two passthrough qubes could not be established from source alone.

- **Decisive observation for a lab test:**
  On a multi-pCPU Xen setup with `ioapic_ack=new` (or hardware without directed EOI) and two HVM passthrough domains sharing one `IO-APIC-level` GSI, concurrent unbind (`XEN_DOMCTL_unbind_pt_irq` or domain teardown) while an interrupt is in flight (`pirq->masked == 1` on the first unbinding domain, `pirq->masked == 0` on the second) produces either a debug/TLSF double-free fault on `oldaction` in `pirq_guest_unbind` or `BUG_ON` / `NULL` `desc->action` corruption in `__pirq_guest_unbind`.

- **Duplicate search:**
  - `git log -L 1790,1815:xen/arch/x86/irq.c` in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47a2`, 4.23-unstable): last touched only for `cpumask_var_t` mechanical conversions (`fabfdefe2a`, `4f3e36d7ad`, `cebdd97736`); the lock drop and stale `action->nr_guests` check are still present verbatim at lines 1790-1843.
  - `xsa-history.tsv`: none of `XSA-36, 46, 83, 221, 237, 343, 356, 360, 458` touch `__pirq_guest_unbind`.
  - Grep of `/srv/qubes-lab/tracker`, `JUDGE-QUEUE/{items,claimed,done,held}`, `docs/submissions.md`, and `earlier-reviews.tsv` for `__pirq_guest_unbind`: zero prior findings.

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/irq.c:1742-1825`, lock drop at lines 1779-1781 and stale `if ( action->nr_guests != 0 )` check at line 1792) has identical code.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/irq.c:__pirq_guest_unbind`: checked `pirq_guest_unbind` (`irq.c:1845`), `pirq_guest_force_unbind` (`irq.c:1881`), `pirq_guest_bind` (`irq.c:1630` — drops `desc->lock` at lines 1661 and 1727 and jumps to `goto retry`, re-locking and re-fetching `guest_action(desc)`), `do_IRQ_guest` (`irq.c:1924`), `desc_guest_eoi` (`irq.c:1508` — unlocks `desc->lock` at lines 1539/1545 before `on_selected_cpus` and does not access `action` afterwards), and `irq_guest_eoi_timer_fn` (`irq.c:1214` — unlocks `desc->lock` at line 1263 before `on_selected_cpus` and returns immediately).
  - `xenidx.py query --tree r44 "drop spinlock for on_selected_cpus IPI and reuse action pointer after re-locking"`: checked top 10 IPI callers (`on_selected_cpus`, `send_IPI_mask`, `vlapic_init_sipi_action`, `vmx_pi_unblock_vcpu`, `mtrr/main.c:ipi_handler`); also checked the second lock drop in `__pirq_guest_unbind` (`irq.c:1830-1832`), where `action->nr_guests` is already `0` and `IRQ_DISABLED` is set so no other guest remains in `action->guest[]` and concurrent `pirq_guest_bind` spins on `action->nr_guests == 0` (`irq.c:1719-1730`). Only line 1797 drops `desc->lock` with `action->nr_guests > 0` and continues into final teardown without returning or re-fetching `action`.

- **Optional features, modes, and parameters:**
  - `CONFIG_XSM`: disabled (`# CONFIG_XSM is not set` in `xen/.config`); dummy XSM (`xen/include/xsm/dummy.h:93-95,477-482`) grants `XSM_DM_PRIV` to each HVM qube's PV64 stub domain (`src->target == target`). Guest cannot change.
  - HVM PCI passthrough + PV64 Linux stub domain: enabled by default for qubes with assigned PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:261-263` sets `_default_virt_mode` to `"hvm"`, and `qubes-core-admin/templates/libvirt/xen.xml:187-200` enables `stubdom-linux`). Guest cannot change.
  - `ioapic_ack_new` / `directed_eoi_enabled`: `ioapic_ack_new` defaults to `true` (`xen/arch/x86/io_apic.c:55`), but `xen/arch/x86/apic.c:357-358` sets `ioapic_ack_new = false` when the CPU/LAPIC reports directed-EOI support unless `ioapic_ack=new` is set on the Xen boot command line (which Qubes does not set by default). Guest cannot change.

- **Ratings:**
  - `defect: high` — Clear concurrency / object-lifetime bug: after removing `d` and observing `action->nr_guests != 0`, dropping `desc->lock` invalidates `action`, yet execution falls into the `action->nr_guests == 0` teardown path using the stale pointer.
  - `trigger under Qubes defaults: low` — Requires both `ACKTYPE_EOI` on a shared IO-APIC level interrupt (`ioapic_ack_new == true`, i.e., hardware without LAPIC directed EOI) and two distinct passthrough domains sharing the same physical GSI.

## LEAD X44-0145-02 | xen/arch/x86/irq.c:2367 | map_domain_pirq Multi-MSI rollback omits clear_domain_irq_pirq and leaks failed create_irq

- **Call chain:**
  - PV64 stub domain hypercall path: `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317,352`) -> `physdev_map_pirq` (`xen/arch/x86/physdev.c:95,112,126`) -> `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3020,3064`) -> `map_domain_pirq` (`xen/arch/x86/irq.c:2183,2308-2396`).

- **Inputs, missing check, and quoted code:**
  A PV64 stub domain calls `PHYSDEVOP_map_pirq` with `map.type = MAP_PIRQ_TYPE_MULTI_MSI`, `map.domid = target_domid`, `map.table_base = 0`, and `map.entry_nr >= 2` for an MSI-capable passthrough PCI device owned by `d` (`dev->msi_maxvec >= 2`). Inside `map_domain_pirq` (`xen/arch/x86/irq.c:2307-2396`):
  ```c
              set_domain_irq_pirq(d, irq, info);
              spin_unlock_irqrestore(&desc->lock, flags);
              desc = NULL;

              info = NULL;
              irq = create_irq(NUMA_NO_NODE, true);
              ret = irq >= 0 ? prepare_domain_irq_pirq(d, irq, pirq + nr, &info)
                             : irq;
              if ( ret < 0 )
                  break;
              if ( !ret )
                  __set_bit(nr, prepared);
              msi_desc[nr].irq = irq;
  ...
          if ( ret )
          {
              if ( desc )
                  spin_unlock_irqrestore(&desc->lock, flags);

              pci_disable_msi(msi_desc);
              if ( nr )
              {
                  ASSERT(msi_desc->irq >= 0);
                  desc = irq_to_desc(msi_desc->irq);
                  spin_lock_irqsave(&desc->lock, flags);
                  desc->handler = &no_irq_type;
                  desc->msi_desc = NULL;
                  spin_unlock_irqrestore(&desc->lock, flags);
              }
              while ( nr )
              {
                  if ( irq >= 0 && test_bit(nr, granted) &&
                       irq_deny_access(d, irq) )
                      printk(...);
                  if ( info && test_bit(nr, prepared) )
                      cleanup_domain_irq_pirq(d, irq, info);
                  info = pirq_info(d, pirq + --nr);
                  irq = info->arch.irq;
              }
              msi_desc->irq = -1;
              msi_free_irq(msi_desc);
              goto done;
          }
  ...
  done:
      if ( ret )
      {
          if ( test_bit(0, prepared) )
              cleanup_domain_irq_pirq(d, irq, info);
   revoke:
          if ( test_bit(0, granted) && irq_deny_access(d, irq) )
              printk(...);
      }
  ```
  For every earlier vector `0 .. nr - 1` completed before an error at iteration `nr >= 1`, line 2308 already called `set_domain_irq_pirq(d, irq_k, info_k)` (`xen/arch/x86/irq.c:1335-1341`), setting `info_k->arch.irq = irq_k` (`> 0`) and `d->arch.irq_pirq[irq_k] = pirq + k`. On error (`create_irq` returning `-ENOSPC` when dynamic vectors/IRQs are exhausted, `prepare_domain_irq_pirq` returning `-ENOMEM`, or `setup_msi_irq` failing in `write_msi_msg` / interrupt-remapping table exhaustion), the rollback omits `clear_domain_irq_pirq(d, irq, info)` before calling `cleanup_domain_irq_pirq(d, irq, info)` at lines 2367 and 2391:
  - `shown`: In `cleanup_domain_irq_pirq` (`xen/arch/x86/irq.c:1351-1357`), `pirq_cleanup_check(info_k, d)` returns early at `xen/arch/x86/irq.c:1421` (`if ( pirq->arch.irq ) return;`) because `info_k->arch.irq` was never cleared to `0`, while `radix_tree_delete(&d->arch.irq_pirq, irq_k)` (`xen/arch/x86/irq.c:1356`) deletes `irq_k` from `d->arch.irq_pirq`. Next, `msi_free_irq(msi_desc)` (`xen/arch/x86/msi.c:550-553`) and `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3077`) call `destroy_irq(irq_k)` on `irq_0 .. irq_{nr-1}`. This leaves `info_k` in `d->pirq_tree` with stale `info_k->arch.irq == irq_k > 0` pointing to a destroyed host IRQ that has no entry in `d->arch.irq_pirq`.
  - `shown`: When `unmap_domain_pirq(d, pirq + k)` or domain destruction `free_domain_pirqs(d)` (`xen/arch/x86/irq.c:2524-2525`, which sees `domain_pirq_to_irq(d, pirq + k) == irq_k > 0`) subsequently runs, `unmap_domain_pirq` hits `BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))` at `xen/arch/x86/irq.c:2475` (`domain_irq_to_pirq(d, irq_k)` returns `0 != irq_k`) — a deterministic Xen hypervisor panic.
  - `shown`: While `d` remains alive with stale `info_k->arch.irq == irq_k`, if dynamic host IRQ `irq_k` is reallocated by `create_irq` to another domain (or to Xen), `d` (or its stubdom) still resolves `pirq_spin_lock_irq_desc` (`xen/arch/x86/irq.c:1296-1304`) to the foreign `irq_to_desc(irq_k)`, allowing cross-domain `pirq_guest_eoi` / `pirq_guest_bind` (`PT_IRQ_TYPE_MSI` via stubdom) against another domain's `irq_desc`.
  - `shown`: If `create_irq(NUMA_NO_NODE, true)` succeeds at line 2313 (`irq >= 0`) and `prepare_domain_irq_pirq` returns `< 0` (`-ENOMEM`) at line 2314, `if ( ret < 0 ) break;` exits before `msi_desc[nr].irq = irq;` at line 2320, so `msi_desc[nr].irq` remains `-1` and neither `msi_free_irq` nor `allocate_and_map_msi_pirq` calls `destroy_irq(irq)`, leaking the dynamic host IRQ and its creator access permission.
  - `shown`: Lines 2350-2358 reset `desc->handler = &no_irq_type; desc->msi_desc = NULL;` only for `msi_desc[0].irq` before `msi_free_irq`, leaving `msi_desc[1 .. nr-1].irq` with `pci_msi_maskable` / `pci_msi_nonmaskable` during `destroy_irq`'s `desc->handler->shutdown(desc)` call (`xen/arch/x86/irq.c:346`) after `pci_disable_msi` already disabled MSI on the device.

- **Preconditions under Qubes defaults:**
  Requires a compromised PV64 stub domain (`XSM_DM_PRIV`) managing an HVM domain (`sys-net`, `sys-usb`) with an assigned PCI device whose MSI capability supports at least 2 vectors (`dev->msi_maxvec >= 2`), and a failure on iteration `nr >= 1` of the Multi-MSI loop in `map_domain_pirq`. A stub domain can exhaust dynamic host IRQs / CPU vectors (causing `create_irq` at line 2313 or `assign_irq_vector` inside `setup_msi_irq` -> `write_msi_msg` at line 2289 to return `-ENOSPC` on `nr = 1`) if it can allocate enough MSI/MSI-X mappings (for example via repeated mappings or `XF44-0011`'s `create_irq` leak on already-mapped `pirq`, or across multi-vector MSI-X entries on the assigned device). Whether a single passthrough device's vector budget alone suffices to force `create_irq` / `setup_msi_irq` failure at `nr >= 1` without an accompanying IRQ leak depends on host `nr_irqs` and free dynamic vectors (`NR_DYNAMIC_VECTORS * nr_online_cpus`).

- **Decisive observation for a lab test:**
  When `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr = 2)` fails at `nr = 1` (e.g., when dynamic IRQs or vectors have only 1 free slot left), `PHYSDEVOP_map_pirq` returns `-ENOSPC`, `xl debug-keys i` / domain inspection shows `domain_pirq_to_irq(d, pirq) > 0` while `domain_irq_to_pirq(d, irq)` is `0`, and destroying `d` (or calling `PHYSDEVOP_unmap_pirq(pirq)`) triggers `Xen BUG at arch/x86/irq.c:2475` (`BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))`).

- **Duplicate search:**
  - `git log -L 2310,2375:xen/arch/x86/irq.c` in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47a2`, 4.23-unstable): last touched by `57338346f2` (`XSA-458`, fixing only the double `spin_unlock_irqrestore(&desc->lock, flags)` at line 2346). Lines 2307-2396 in `119f9b8f47a2` still omit `clear_domain_irq_pirq` and still `break` before `msi_desc[nr].irq = irq`.
  - `xsa-history.tsv`: `XSA-458` (`57338346f29c`) fixed the lock imbalance in this exact error block (`Fixes: d1b6d0a02489 ("x86: enable multi-vector MSI")`) without fixing the half-updated `pirq->arch.irq` <-> `d->arch.irq_pirq` state or the leaked `create_irq` in the same block.
  - Grep of `/srv/qubes-lab/tracker`, `JUDGE-QUEUE/{items,claimed,done,held}`, `docs/submissions.md`, and `earlier-reviews.tsv`: zero prior findings on the Multi-MSI rollback loop (`XF44-0011` covers a separate `create_irq` leak when `map_domain_pirq` returns `0` early at line 2215 for `old_irq > 0`).

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/irq.c:2163-2379`, Multi-MSI loop and rollback at lines 2288-2377) has identical code (including `XSA-458`'s `if ( desc )` guard and the missing `clear_domain_irq_pirq`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/irq.c:map_domain_pirq`: checked `allocate_and_map_msi_pirq` (`irq.c:3020`), `unmap_domain_pirq` (`irq.c:2402` — calls `clear_domain_irq_pirq` at line 2479 before `cleanup_domain_irq_pirq` at line 2497, confirming the required two-step teardown), `allocate_pirq` (`irq.c:2924`), `map_domain_emuirq_pirq` (`irq.c:2808` — sets `info->arch.hvm.emuirq` only after `radix_tree_insert` succeeds at line 2864), and `allocate_and_map_gsi_pirq` (`irq.c:2977`).
  - `xenidx.py query --tree r44 "multi-MSI error cleanup loop freeing pirq and revoking irq access on failure"`: checked `msi_free_irq` (`msi.c:545`), `pci_cleanup_msi` (`msi.c:1223`), `msi_free_irqs` (`msi.c:1212`), `vpci_msi_disable` (`vmsi.c:945`), and `vpci/msi.c:cleanup_msi` (`vpci` is not enabled for domUs).

- **Optional features, modes, and parameters:**
  - `CONFIG_XSM`: disabled in `xen/.config`; `xsm/dummy.h:449-454` allows PV64 stub domain (`XSM_DM_PRIV`) to call `PHYSDEVOP_map_pirq` on its target HVM domain. Guest cannot change.
  - `use_msi`: enabled by default (`xen/arch/x86/msi.c:41,1440`, unless ACPI FADT sets `ACPI_FADT_NO_MSI` or `pci=nomsi`). Guest cannot change.
  - `iommu_intremap`: `iommu_intremap_full` by default (`xen/drivers/passthrough/x86/iommu.c:38`), required on x86 passthrough hosts and required by `allocate_pirq` (`irq.c:2945`) for Multi-MSI `nr > 1`. Guest cannot change.

- **Ratings:**
  - `defect: high` — `set_domain_irq_pirq` sets `info->arch.irq = irq` before the next loop iteration, and rollback calls `cleanup_domain_irq_pirq` without `clear_domain_irq_pirq`, corrupting the invariant between `d->pirq_tree` (`info->arch.irq`) and `d->arch.irq_pirq` and guaranteeing a `BUG_ON` crash on unmap/destroy (plus dangling cross-domain `irq_desc` reference if `irq` is reused).
  - `trigger under Qubes defaults: medium` — Directly reachable by `sys-net` / `sys-usb`'s PV64 stub domain on any `msi_maxvec >= 2` passthrough PCI device whenever iteration `nr >= 1` can be made to fail (`-ENOSPC` on dynamic IRQs / vectors / IRTEs).

## LEAD X44-0145-03 | xen/arch/x86/irq.c:2452 | unmap_domain_pirq only force-unbinds entry 0 of a Multi-MSI group

- **Call chain:**
  - PV64 stub domain unmap path: `do_physdev_op(PHYSDEVOP_unmap_pirq)` (`xen/arch/x86/physdev.c:363,375`) -> `physdev_unmap_pirq` (`xen/arch/x86/physdev.c:140,161`) -> `unmap_domain_pirq` (`xen/arch/x86/irq.c:2402,2438,2452-2510`).
  - Subsequent unbind / teardown path hitting corrupted secondary `pirq`: `do_domctl(XEN_DOMCTL_unbind_pt_irq)` (`xen/arch/x86/domctl.c:673`) -> `pt_irq_destroy_bind` (`xen/drivers/passthrough/x86/hvm.c:689`) -> `pirq_guest_unbind` (`xen/arch/x86/irq.c:1845,1858-1859`), or PCI cleanup `arch_pci_clean_pirqs` -> `pci_clean_dpci_irq` (`xen/drivers/passthrough/x86/hvm.c:1025`) -> `pirq_guest_unbind` (`xen/arch/x86/irq.c:1858-1859`).

- **Inputs, missing check, and quoted code:**
  After mapping a Multi-MSI group `[pirq, pirq + nr)` (`nr = msi_desc->msi.nvec >= 2`) via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI)` and binding a secondary vector `pirq + i` (`1 <= i < nr`) via `XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI)` (or `EVTCHNOP_bind_pirq`), the stub domain calls `PHYSDEVOP_unmap_pirq` on the primary `pirq` without first unbinding `pirq + i`. In `unmap_domain_pirq` (`xen/arch/x86/irq.c:2428-2510`):
  ```c
      if ( msi_desc && msi_desc->msi_attrib.type == PCI_CAP_ID_MSI )
      {
          if ( msi_desc->msi_attrib.entry_nr )
          {
              ...
              ret = -EBUSY;
              goto done;
          }
          nr = msi_desc->msi.nvec;
      }
      ...
      forced_unbind = pirq_guest_force_unbind(d, info);
      if ( forced_unbind )
          dprintk(XENLOG_G_WARNING, "dom%d: forcing unbind of pirq %d\n",
                  d->domain_id, pirq);

      if ( msi_desc != NULL )
          pci_disable_msi(msi_desc);

      for ( i = 0; i < nr; i++, info = pirq_info(d, pirq + i) )
      {
          ...
          if ( !forced_unbind )
              clear_domain_irq_pirq(d, irq, info);
          else
          {
              info->arch.irq = -irq;
              radix_tree_replace_slot(
                  radix_tree_lookup_slot(&d->arch.irq_pirq, irq),
                  radix_tree_int_to_ptr(-pirq));
          }
          ...
          if ( !forced_unbind )
              cleanup_domain_irq_pirq(d, irq, info);
          ...
      }

      if (msi_desc)
          msi_free_irq(msi_desc);
  ```
  Line 2452 calls `pirq_guest_force_unbind` only on entry `0` (`info` for `pirq`), never on secondary entries `pirq + 1 .. pirq + nr - 1`, and then reuses entry `0`'s `forced_unbind` flag for every entry `i` in the loop before `msi_free_irq(msi_desc)` calls `destroy_irq(entry[i].irq)` (`xen/arch/x86/msi.c:550-553`):
  - `shown`: For any bound secondary entry `i > 0`, `destroy_irq(entry[i].irq)` (`xen/arch/x86/irq.c:344-365`) detaches `action = desc->action` and calls `xfree(action)` directly without calling `kill_timer(&action->eoi_timer)` or `free_cpumask_var(action->cpu_eoi_map)` (and without flushing `action->cpu_eoi_map` for non-maskable `ACKTYPE_EOI` MSI). If an interrupt on `entry[i].irq` fired within the preceding 1 ms so `action->eoi_timer` is active (`do_IRQ_guest`, `xen/arch/x86/irq.c:1975`), freeing `action` leaves a live `struct timer` inside freed Xen heap memory (timer-heap use-after-free when `eoi_timer` expires or the per-CPU timer heap/list is mutated).
  - `shown`: When entry `0` is unbound (`forced_unbind == false`) while secondary entry `i > 0` is bound (`pirq_dpci(info_i)->flags & HVM_IRQ_DPCI_MAPPED`), line 2479 `clear_domain_irq_pirq` sets `info_i->arch.irq = 0` while `pirq_cleanup_check` (`xen/arch/x86/irq.c:1428`) keeps `info_i` in `d->pirq_tree` because `pirq_dpci->flags != 0`. When `XEN_DOMCTL_unbind_pt_irq` is next called on `pirq + i` — or automatically when `d` shuts down or the PCI device is detached (`arch_pci_clean_pirqs` -> `pci_clean_dpci_irq`, `xen/drivers/passthrough/x86/hvm.c:1025`) — `pirq_guest_unbind(d, info_i)` (`xen/arch/x86/irq.c:1854-1859`) gets `desc == NULL`, computes `irq = -pirq->arch.irq` (`0`), and hits `BUG_ON(irq <= 0)` — a deterministic Xen hypervisor panic requiring zero interrupt traffic.
  - `shown`: When entry `0` IS bound (`forced_unbind == true`) and secondary entry `i > 0` is also bound, lines 2482-2485 set `info_i->arch.irq = -irq_i` and store `-pirq` (missing `+ i`) in `d->arch.irq_pirq[irq_i]`, and `msi_free_irq` destroys `irq_i`. Because `irq_i` is now free, a subsequent MSI allocation by `d` can reuse `irq_i` (installing `d->arch.irq_pirq[irq_i] = new_pirq`), after which unbinding `pirq + i` enters `pirq_guest_unbind` (`xen/arch/x86/irq.c:1856-1878`) and deletes `d->arch.irq_pirq[irq_i]` out from under `new_pirq` (leading to `BUG_ON` at `xen/arch/x86/irq.c:2475` when `new_pirq` is later unmapped).

- **Preconditions under Qubes defaults:**
  Requires a PV64 stub domain (`XSM_DM_PRIV`) whose target HVM domain (`sys-net`, `sys-usb`) has an assigned PCI device with MSI capability `dev->msi_maxvec >= 2` (i.e. `PCI_MSI_FLAGS_QMASK >= 1` in PCI config space, common on PCIe xHCI, AHCI, NVMe, and Wi-Fi/Ethernet controllers even when the guest OS normally uses MSI-X). Both `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` and `XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq` are permitted to the stub domain under Qubes' default dummy XSM policy (`xen/include/xsm/dummy.h:449-482`). No hardware interrupt traffic is needed for the `BUG_ON(irq <= 0)` host crash; interrupt delivery on `pirq + 1` within the 1 ms `eoi_timer` window triggers the `eoi_timer` heap use-after-free.

- **Decisive observation for a lab test:**
  From a passthrough HVM domain's stub domain (with any `msi_maxvec >= 2` assigned PCI function, such as QEMU `nec-usb-xhci` or real xHCI/NIC hardware), sequence (1) `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr = 2)` returning `pirq`, (2) `XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI, machine_irq = pirq + 1)`, (3) `PHYSDEVOP_unmap_pirq(pirq)`, and (4) `XEN_DOMCTL_unbind_pt_irq(PT_IRQ_TYPE_MSI, machine_irq = pirq + 1)` (or destroying the HVM domain). Step (4) immediately panics release and debug Xen builds with `Xen BUG at arch/x86/irq.c:1859` (`BUG_ON(irq <= 0)` in `pirq_guest_unbind`).

- **Duplicate search:**
  - `git log -L 2450,2500:xen/arch/x86/irq.c` in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47a2`, 4.23-unstable): introduced in `d1b6d0a024` (`x86: enable multi-vector MSI`) and refactored in `f811f890ff` (`x86/irq: simplify loop in unmap_domain_pirq`); still present verbatim at lines 2451-2509 of `119f9b8f47a2`.
  - `xsa-history.tsv`: not covered by any of `XSA-36, 46, 83, 221, 237, 343, 356, 360, 458`.
  - Grep of `/srv/qubes-lab/tracker`, `JUDGE-QUEUE/{items,claimed,done,held}`, `docs/submissions.md`, and `earlier-reviews.tsv` (`EXP-U39`, `EXP-U55`, `XF44-0011`, `H3-xen-boundary`): zero prior findings (`EXP-U55-01` / `XF44-0011` cover `msi_free_irq` non-RCU list deletion racing `msixtbl_addr_to_desc`, not `unmap_domain_pirq` skipping `pirq_guest_force_unbind` on secondary Multi-MSI entries).

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/irq.c:2382-2494`, single `pirq_guest_force_unbind` at line 2432 and loop at lines 2440-2487) has identical code.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/irq.c:unmap_domain_pirq`: checked `physdev_unmap_pirq` (`physdev.c:140`), `free_domain_pirqs` (`irq.c:2516`), `unmap_domain_pirq_emuirq` (`irq.c:2869`), `map_domain_pirq` (`irq.c:2183`), and `pirq_guest_unbind` (`irq.c:1845`).
  - `xenidx.py query --tree r44 "unmap multi-vector MSI loop unbinding guest pirq before msi_free_irq"`: checked `vpci_msi_disable` (`vmsi.c:945-968`, which loops `i = 0 .. nr - 1` calling `pt_irq_destroy_bind` before `unmap_domain_pirq`, showing that vPCI explicitly unbinds all secondary entries whereas `PHYSDEVOP_unmap_pirq` enters `unmap_domain_pirq` directly without unbinding `i > 0`), `msi_free_irq` (`msi.c:545`), `msi_free_irqs` (`msi.c:1212`), `pci_cleanup_msi` (`msi.c:1223`, called after `arch_pci_clean_pirqs` unbinds every `pirq_dpci` entry), and `pt_irq_destroy_bind` (`passthrough/x86/hvm.c:574`).

- **Optional features, modes, and parameters:**
  - `CONFIG_XSM`: disabled in `xen/.config`; `xsm/dummy.h:463-482` grants `XSM_DM_PRIV` (`PHYSDEVOP_unmap_pirq`, `XEN_DOMCTL_bind_pt_irq`, `XEN_DOMCTL_unbind_pt_irq`) to the HVM domain's PV64 stub domain. Guest cannot change.
  - HVM PCI passthrough + PV64 Linux stub domain: default for Qubes passthrough qubes (`sys-net`, `sys-usb`) via `qubes-core-admin/qubes/vm/qubesvm.py:261-263` and `templates/libvirt/xen.xml:187-200`. Guest cannot change.
  - `iommu_intremap` and `use_msi`: both enabled by default on x86 Qubes passthrough hosts (`xen/drivers/passthrough/x86/iommu.c:38`, `xen/arch/x86/msi.c:41,1440`). Guest cannot change.

- **Ratings:**
  - `defect: high` — `unmap_domain_pirq` explicitly handles `nr = msi_desc->msi.nvec` entries in its loop yet runs `pirq_guest_force_unbind` (and computes `-pirq`) only for entry `0`, causing both an active `eoi_timer` heap use-after-free in `destroy_irq` and a 100% deterministic `BUG_ON(irq <= 0)` hypervisor panic on unbind/teardown.
  - `trigger under Qubes defaults: high` — Unconditionally reachable in 4 hypercalls from a compromised `sys-net` or `sys-usb` PV64 stub domain whenever any assigned PCI device reports `msi_maxvec >= 2` (such as standard USB xHCI controllers).

## LEAD X44-0145-04 | xen/arch/x86/irq.c:2931 | allocate_pirq skips Multi-MSI count and range validation when caller passes pirq >= 0

- **Call chain:**
  - PV64 stub domain hypercall path: `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317,352`) -> `physdev_map_pirq` (`xen/arch/x86/physdev.c:95,112,126`) -> `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3020,3057,3064`) -> `allocate_pirq` (`xen/arch/x86/irq.c:2924,2931-2974`), then into `map_domain_pirq` (`xen/arch/x86/irq.c:2183,2264,2314,2376`).

- **Inputs, missing check, and quoted code:**
  In `PHYSDEVOP_map_pirq` (`xen/arch/x86/physdev.c:332-353`), the caller controls `map.type = MAP_PIRQ_TYPE_MULTI_MSI`, `map.table_base = 0`, `map.index = -1`, `map.pirq` (`signed int`), and `map.entry_nr` (`signed int`, copied to `msi.entry_nr`). `allocate_and_map_msi_pirq` creates a fresh dynamic `irq` (`domain_irq_to_pirq(d, irq) == 0`) and passes `*pirq_p` (`map.pirq`) and `&msi->entry_nr` (`nr`) to `allocate_pirq` (`xen/arch/x86/irq.c:2924-2975`):
  ```c
      current_pirq = domain_irq_to_pirq(d, irq);
      if ( pirq < 0 )
      {
          if ( current_pirq )
          {
              ...
          }
          else if ( type == MAP_PIRQ_TYPE_MULTI_MSI )
          {
              if ( *nr <= 0 || *nr > MAX_MSI_IRQS )
                  return -EDOM;
              if ( *nr != 1 && !iommu_intremap )
                  return -EOPNOTSUPP;

              while ( *nr & (*nr - 1) )
                  *nr += *nr & -*nr;
              pirq = get_free_pirqs(d, *nr);
              ...
          }
          ...
      }
      else if ( current_pirq && pirq != current_pirq )
      {
          ...
          return -EEXIST;
      }

      return pirq;
  ```
  When the caller supplies `map.pirq >= 0` (with `map.pirq < d->nr_pirqs`), `if ( pirq < 0 )` at line 2931 is false, `current_pirq` is `0`, and `allocate_pirq` returns `pirq` while skipping every `MAP_PIRQ_TYPE_MULTI_MSI` check at lines 2943-2958 (`*nr` range `[1, MAX_MSI_IRQS]`, `!iommu_intremap`, power-of-two rounding of `*nr`, and `get_free_pirqs(d, *nr)` verifying `pirq + *nr <= d->nr_pirqs` and `is_free_pirq` for all entries `0 .. *nr - 1`). Nor does `map_domain_pirq` validate `msi->entry_nr` or `[pirq + 1, pirq + msi->entry_nr)`:
  - `shown`: With `map.pirq >= 0` (`< d->nr_pirqs`) and `map.entry_nr = 0`, `map_domain_pirq` calls `pci_enable_msi` -> `__pci_enable_msi` -> `msi_capability_init(pdev, msi->irq, desc, /* nvec = */ 0)` (`xen/arch/x86/msi.c:608-616`). Unsigned `0 > dev->msi_maxvec` is false on every MSI-capable PCI device (`msi_maxvec >= 1`), `multi_msi_enable(control, 0)` computes `fls(0) - 1 = -1` (setting `PCI_MSI_FLAGS_QSIZE` to reserved `7`), and `alloc_msi_entry(0)` (`xen/arch/x86/msi.c:483-487`) calls `xmalloc_array(struct msi_desc, 0)` -> `_xmalloc(0, 8)` returning `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL`, `xen/arch/x86/include/asm/config.h:53`, non-NULL) and executes `INIT_LIST_HEAD(&entry->list)`, dereferencing `0xBAD0BAD0BAD0BAD0UL` for write — immediate `#GP` fault and deterministic Xen host crash.
  - `shown`: With `map.pirq = P >= 0` (where `P` is free, `P + 1 < d->nr_pirqs`, and `P + 1` is already mapped and bound to another host IRQ `old_irq` on `d`) and `map.entry_nr = 2` (on a device with `msi_maxvec >= 2`), `map_domain_pirq` lines 2206-2210 check only `pirq` (`P`), not `P + 1`. At `nr = 1`, `prepare_domain_irq_pirq(d, irq_1, P + 1, &info)` (`xen/arch/x86/irq.c:2314`) fetches the existing `struct pirq *info` for `P + 1`, and line 2376 `set_domain_irq_pirq(d, irq_1, info)` overwrites `info->arch.irq = irq_1`. That orphans `old_irq` (`irq_to_desc(old_irq)->action->guest[]` still holds `struct domain *d`, while no `i < d->nr_pirqs` has `domain_pirq_to_irq(d, i) == old_irq`). When `d` is later destroyed, `free_domain_pirqs(d)` (`xen/arch/x86/irq.c:2523-2525`) never unmaps or unbinds `old_irq`, leaving a dangling pointer to freed `struct domain *d` in `irq_to_desc(old_irq)->action->guest[]` (hypervisor use-after-free of `struct domain` in `do_IRQ_guest` / `irq_guest_eoi_timer_fn` / `__pirq_guest_unbind`).
  - `shown`: With `map.pirq = d->nr_pirqs - 1` and `map.entry_nr = 2` (`msi_maxvec >= 2`), `map_domain_pirq` inserts `pirq + 1 == d->nr_pirqs` into `d->pirq_tree` and `d->arch.irq_pirq` outside the `[0, d->nr_pirqs)` domain bound.
  - `shown`: With `map.pirq >= 0` and `map.entry_nr = 3` (`msi_maxvec >= 4`) or `!iommu_intremap`, `allocate_pirq` skips power-of-two rounding (`multi_msi_enable(control, 3)` programs 2 hardware vectors while Xen allocates 3 `msi_desc` entries and host IRQs) and skips the `!iommu_intremap` rejection at line 2945.

- **Preconditions under Qubes defaults:**
  Requires a PV64 stub domain (`XSM_DM_PRIV`) managing an HVM domain (`sys-net`, `sys-usb`) with any assigned MSI-capable PCI device (`msi_maxvec >= 1` for the `entry_nr = 0` `ZERO_BLOCK_PTR` crash; `msi_maxvec >= 2` for the `P + 1` overwrite -> `struct domain` use-after-free and `d->nr_pirqs` out-of-bounds insertion). Every standard PCIe NIC or USB controller assigned to `sys-net` or `sys-usb` exposes an MSI capability with `msi_maxvec >= 1`.

- **Decisive observation for a lab test:**
  - For `entry_nr = 0`: a single `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, pirq = 30, index = -1, entry_nr = 0, table_base = 0)` call from a passthrough HVM domain's stub domain immediately panics Xen with a `#GP` fault writing to `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0`) in `alloc_msi_entry` / `pci_enable_msi`.
  - For `entry_nr = 2` overlapping `P + 1`: mapping and binding `P + 1` to `old_irq`, then calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, pirq = P, index = -1, entry_nr = 2, table_base = 0)` overwrites `(P + 1)->arch.irq`, and destroying `d` leaves `d` listed in `irq_to_desc(old_irq)->action->guest[]` (`xl debug-keys i` or hardware interrupt after `d` is destroyed accesses freed `struct domain`).

- **Duplicate search:**
  - `git log -L 2930,2974:xen/arch/x86/irq.c` in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47a2`, 4.23-unstable): introduced in `d1b6d0a024` (`x86: enable multi-vector MSI`), touched mechanically by `573ac7b22a` and `9875c69c4b`; still present verbatim at lines 2932-2975 of `119f9b8f47a2`.
  - `xsa-history.tsv`: not covered by any XSA in `xsa-history.tsv`.
  - Earlier audit lanes & tracker (`/srv/qubes-lab/tracker`, `JUDGE-QUEUE`, `docs/submissions.md`, `earlier-reviews.tsv`):
    - **`EXP-U39-03` (`EXP-U39/finding-03/report.md`, `EXP-U39/findings.json:67`)** previously identified and live-reproduced the `entry_nr = 0` `ZERO_BLOCK_PTR` host `#GP` crash and `pirq + nr > d->nr_pirqs` range bypass in `allocate_pirq` (`r43` / Xen 4.19.6-7). Not yet posted in `docs/submissions.md` or `JUDGE-QUEUE/{items,claimed,done,held}`.
    - The second consequence documented above — overwriting an already-mapped and bound `(pirq + 1)->arch.irq` via `entry_nr >= 2` to orphan `old_irq` across `free_domain_pirqs(d)` and leave a dangling `struct domain *` pointer in `irq_to_desc(old_irq)->action->guest[]` after domain destruction (elevating impact beyond host-crash DoS to a hypervisor `struct domain` use-after-free when `msi_maxvec >= 2`) — was not noted in `EXP-U39-03`.

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/irq.c:2902-2953`, `if ( pirq < 0 )` gate at line 2909) has identical code.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/irq.c:allocate_pirq`: checked `allocate_and_map_msi_pirq` (`irq.c:3020`), `map_domain_pirq` (`irq.c:2183`), `allocate_and_map_gsi_pirq` (`irq.c:2977` — passes `type = MAP_PIRQ_TYPE_GSI`, single entry), `physdev_hvm_map_pirq` (`physdev.c:34` — only accepts `MAP_PIRQ_TYPE_GSI`), `map_domain_emuirq_pirq` (`irq.c:2808` — single entry, checks `old_emuirq` and `old_pirq` at lines 2826-2836), and `get_free_pirq` (`irq.c:2137`).
  - `xenidx.py query --tree r44 "validate count and range only when index is negative skipping explicit index"`: checked top 10 hits (`check_indexes`, `rt_range_valid`, `valid_numa_range`, `handle_iomem_range`, `vm_index`, `qinval_next_index`, `hpet_check_access_length`); none exhibit the negative-auto-allocate vs explicit-index bypass.

- **Optional features, modes, and parameters:**
  - `CONFIG_XSM`: disabled in `xen/.config`; `xsm/dummy.h:449-454` grants `XSM_DM_PRIV` (`PHYSDEVOP_map_pirq`) to the HVM domain's PV64 stub domain. Guest cannot change.
  - HVM PCI passthrough + PV64 Linux stub domain: default for Qubes passthrough qubes (`sys-net`, `sys-usb`) via `qubes-core-admin/qubes/vm/qubesvm.py:261-263` and `templates/libvirt/xen.xml:187-200`. Guest cannot change.
  - `use_msi`: enabled by default (`xen/arch/x86/msi.c:41,1440`). Guest cannot change.

- **Ratings:**
  - `defect: high` — Gating Multi-MSI `nr` and contiguous-free-range validation behind `if ( pirq < 0 )` allows `nvec == 0` (`ZERO_BLOCK_PTR` write crash), out-of-bounds `pirq >= d->nr_pirqs`, and silent overwrite of live `pirq->arch.irq` mappings (dangling `struct domain *` UAF after domain teardown).
  - `trigger under Qubes defaults: high` — Single hypercall from a compromised `sys-net` or `sys-usb` PV64 stub domain triggers the `entry_nr = 0` crash on every MSI-capable PCIe device (`msi_maxvec >= 1`), and triggers the `(pirq + 1)->arch.irq` overwrite / `struct domain` UAF on any `msi_maxvec >= 2` device.
