# Findings — Chunk X44-0144 (`xen/arch/x86/irq.c:1-1496`)

## LEAD X44-0144-01 | xen/arch/x86/irq.c:227 | _clear_irq_vector(), _assign_irq_vector(), and irq_move_cleanup_interrupt() leave pending move_cleanup_count live across MSI IRQ teardown and reuse

- **Path from attacker to defect:**
  1. An HVM driver domain (`sys-net` or `sys-usb`) or its PV64 stub domain migrates a mapped passthrough MSI/MSI-X interrupt across vCPUs/pCPUs (`do_event_channel_op(EVTCHNOP_bind_vcpu)` -> `evtchn_bind_vcpu` at `xen/common/event_channel.c:1233` -> `pirq_set_affinity` at `xen/arch/x86/irq.c:979` -> `irq_set_affinity` at `irq.c:969`, or `XEN_DOMCTL_bind_pt_irq` -> `pt_irq_create_bind` at `xen/drivers/passthrough/x86/hvm.c:381` -> `hvm_migrate_pirq` at `xen/arch/x86/hvm/hvm.c:489`), setting `IRQ_MOVE_PENDING`.
  2. One device interrupt arrives on the old pCPU (`do_IRQ` at `irq.c:2041` -> `ack_nonmaskable_msi_irq` at `xen/arch/x86/msi.c:444` -> `move_native_irq` at `irq.c:822` -> `set_msi_affinity` at `msi.c:259` -> `set_desc_affinity` at `irq.c:937` -> `_assign_irq_vector` at `irq.c:691-695`), setting `desc->arch.old_vector`, `desc->arch.old_cpu_mask`, and `desc->arch.move_in_progress = 1`.
  3. A second device interrupt arrives on the new pCPU (`do_IRQ` -> `ack_nonmaskable_msi_irq` -> `irq_complete_move` at `irq.c:924` -> `send_cleanup_vector` at `irq.c:902-909`), setting `desc->arch.move_cleanup_count = cpumask_weight(desc->arch.old_cpu_mask)`, sending `IRQ_MOVE_CLEANUP_VECTOR` (`0x22`) IPI to `old_cpu_mask`, and clearing `desc->arch.move_in_progress = 0`.
  4. Before the old pCPU executes `irq_move_cleanup_interrupt()` (`irq.c:826`), the guest disables MSI/MSI-X or the stub domain calls `PHYSDEVOP_unmap_pirq` (`xen/arch/x86/physdev.c:375` -> `physdev_unmap_pirq` at `physdev.c:161` -> `unmap_domain_pirq` at `irq.c:2510` -> `msi_free_irq` at `msi.c:553` -> `destroy_irq` at `irq.c:360` -> `_clear_irq_vector` at `irq.c:199`), followed by a subsequent `PHYSDEVOP_map_pirq` -> `allocate_and_map_msi_pirq` (`irq.c:3036`) -> `create_irq` (`irq.c:291`) -> `assign_irq_vector` (`irq.c:736`) -> `_assign_irq_vector` (`irq.c:526`).

- **Attacker-controlled inputs and what goes wrong:**
  The guest or stub domain controls the timing of affinity updates and MSI teardown/re-creation while device interrupts arrive. In `_clear_irq_vector` (`xen/arch/x86/irq.c:227-247`):
  ```c
    if ( unlikely(desc->arch.move_in_progress) )
    {
        /* If we were in motion, also clear desc->arch.old_vector */
        ...
        release_old_vec(desc);

        desc->arch.move_in_progress = 0;
    }

    smp_wmb();
    write_atomic(&desc->arch.used, IRQ_UNUSED);
  ```
  And in `_assign_irq_vector` (`xen/arch/x86/irq.c:570-615`):
  ```c
    if ( desc->arch.move_in_progress || desc->arch.move_cleanup_count )
    {
        if ( cpumask_intersects(desc->arch.cpu_mask, &cpu_online_map) )
            return -EAGAIN;
        ...
        if ( cpumask_intersects(desc->arch.old_cpu_mask, mask) )
        {
            desc->arch.vector = desc->arch.old_vector;
            cpumask_and(desc->arch.cpu_mask, desc->arch.old_cpu_mask, mask);
            ...
            if ( desc->arch.used_vectors )
            {
                ASSERT(test_bit(old_vector, desc->arch.used_vectors));
                clear_bit(old_vector, desc->arch.used_vectors);
            }

            return 0;
        }
    }
  ```
  And in `irq_move_cleanup_interrupt` (`xen/arch/x86/irq.c:842-892`):
  ```c
        irq = per_cpu(vector_irq, me)[vector];
        if ((int)irq < 0)
            continue;
        desc = irq_to_desc(irq);
        ...
        spin_lock(&desc->lock);
        ...
        if (!desc->arch.move_cleanup_count)
            goto unlock;

        if ( vector == desc->arch.vector &&
             cpumask_test_cpu(me, desc->arch.cpu_mask) )
            goto unlock;
        ...
        per_cpu(vector_irq, me)[vector] = ~irq;
        desc->arch.move_cleanup_count--;

        if ( desc->arch.move_cleanup_count == 0 )
        {
            ASSERT(vector == desc->arch.old_vector);
            release_old_vec(desc);
        }
  ```
  Consequences:
  - `shown`: `_clear_irq_vector()` only cleans up `old_vector` and `old_cpu_mask` when `desc->arch.move_in_progress` is set (`irq.c:227`), ignoring `desc->arch.move_cleanup_count > 0`. `destroy_irq()` then sets `desc->arch.used = IRQ_UNUSED` (`irq.c:246`) and `desc->arch.used_vectors = NULL` (`irq.c:362`) while `per_cpu(vector_irq, old_cpu)[old_vector] == irq`, `desc->arch.old_vector`, and `desc->arch.move_cleanup_count` are still live. Under `OPT_IRQ_VECTOR_MAP_PERDEV`, `old_vector` is leaked in the old device's `pdev->arch.used_vectors`; if `desc` is reallocated and bound to a second device `pdev2` before `irq_move_cleanup_interrupt()` runs, `release_old_vec()` clears `old_vector` in `pdev2->arch.used_vectors` (or hits `ASSERT(test_bit(vector, desc->arch.used_vectors))` in debug builds at `irq.c:124`).
  - `shown`: If `create_irq()` reallocates `desc` (`desc->arch.used = IRQ_RESERVED`, `desc->arch.vector = IRQ_VECTOR_UNASSIGNED`, `desc->arch.cpu_mask = {}`) before `irq_move_cleanup_interrupt()` runs on the old pCPU, `_assign_irq_vector()` sees `desc->arch.move_cleanup_count != 0` and an empty `desc->arch.cpu_mask`, enters the CPU-offline fallback (`irq.c:588-615`), reuses `desc->arch.old_vector`, and returns `0` at `irq.c:614` without setting `desc->arch.used = IRQ_USED` (leaving `desc->arch.used == IRQ_RESERVED`, which also trips `ASSERT(!test_bit(vector, desc->arch.used_vectors))` at `irq.c:2299` under `OPT_IRQ_VECTOR_MAP_PERDEV` if `old_vector` was still set in `pdev->arch.used_vectors`).
  - `shown`: `irq_move_cleanup_interrupt()` reads `irq = per_cpu(vector_irq, me)[vector]` unlocked (`irq.c:842`) and, after acquiring `desc->lock` (`irq.c:851`), never re-checks `per_cpu(vector_irq, me)[vector] == irq`, `vector == desc->arch.old_vector` (checked only by `ASSERT` at `irq.c:890` when `move_cleanup_count` reaches `0`), or `cpumask_test_cpu(me, desc->arch.old_cpu_mask)`. If `destroy_irq(irq)` cleared `(me, vector)` while `me` spun on `desc->lock`, a second `irq2` took `(me, vector)`, and `irq` was reallocated and entered a new `move_cleanup_count > 0` on another pCPU, `irq_move_cleanup_interrupt()` overwrites `per_cpu(vector_irq, me)[vector] = ~irq` (`irq.c:885`), wiping out `irq2`'s live vector mapping.

- **Preconditions under Qubes defaults:**
  - Any HVM driver domain with PCI passthrough (`sys-net` or `sys-usb`, which default to `virt_mode = "hvm"` and `vcpus = 2`) or its PV64 stub domain (`XSM_DM_PRIV`), on a host with `>= 2` physical CPUs and an MSI/MSI-X PCI device.
  - Could not establish from source alone how narrow the IPI delivery delay window on `IRQ_MOVE_CLEANUP_VECTOR` (`0x22`) is on bare-metal hardware when the old pCPU has interrupts disabled or a higher-priority ISR bit active during `destroy_irq()`.

- **Decisive lab observation:**
  On a multi-pCPU test system with a passed-through MSI/MSI-X device, repeatedly migrate an active MSI vector between two pCPUs while toggling MSI/MSI-X enable/unmap, and monitor Xen console / `xl debug-keys i` (`dump_irqs`) for a descriptor left with `used == IRQ_RESERVED` while mapped, a debug `ASSERT` failure at `irq.c:124`, `irq.c:890`, or `irq.c:2299`, or an active IRQ whose `vector_irq` entry was overwritten with `~irq` (`No irq handler for vector`).

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`119f9b8f47`, `4.23-unstable`): `_clear_irq_vector` (`227-247`), `_assign_irq_vector` (`570-615`, last modified by `369558924a` *"x86/irq: handle moving interrupts in _assign_irq_vector()"*), and `irq_move_cleanup_interrupt` (`842-895`, last modified by `ca85682e8c16` / `XSA-356`) are identical to `r44`.
  - `xsa-history.tsv`: `XSA-356` fixed vectors `<= IRQ_MOVE_CLEANUP_VECTOR` (`0x20..0x22`), not `move_cleanup_count` across `_clear_irq_vector` / `destroy_irq`.
  - Tracker and earlier review lanes (`/srv/qubes-lab/tracker`, `EXP-U26`, `EXP-U39`, `EXP-U55`, `XF44-0011`, `XF44-0040`): zero hits for `_clear_irq_vector` or `move_cleanup_count`.

- **Comparison with `r43`:**
  `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:195-243`, `:556-601`, `:809-879`) has the identical defect.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:_clear_irq_vector`, `similar ...:_assign_irq_vector`, `similar ...:irq_move_cleanup_interrupt`, and `query --tree r44 "clear or destroy IRQ vector while interrupt move cleanup count is pending"`.
  - Checked `fixup_irqs` (`xen/arch/x86/irq.c:2665-2680`): unlike `_clear_irq_vector`, `fixup_irqs` explicitly checks `if (desc->arch.move_cleanup_count)` in addition to `if (desc->arch.move_in_progress)`, confirming `_clear_irq_vector` missed the `move_cleanup_count` state.

- **Optional features, modes, and Qubes defaults:**
  - `CONFIG_HAS_PCI_MSI=y` (`xen/.config`, built in; `use_msi` enabled unless `nomsi` boot param, guest cannot change).
  - `opt_noirqbalance` (`noirqbalance` Xen boot param, default `false` at `irq.c:36`, guest cannot change).
  - `opt_irq_vector_map` (`irq_vector_map` Xen boot param, default `OPT_IRQ_VECTOR_MAP_DEFAULT` at `irq.c:44`, set to `OPT_IRQ_VECTOR_MAP_PERDEV` on AMD IOMMU platforms without global intremap per `XSA-36`, guest cannot change; the `_assign_irq_vector` `IRQ_RESERVED` and `vector_irq` clobber consequences do not require `OPT_IRQ_VECTOR_MAP_PERDEV`).
  - Driver domain `virt_mode` (`"hvm"` when PCI devices are assigned, `qubes-core-admin/qubes/vm/qubesvm.py:261-263`, guest cannot change).

- **Ratings:**
  - `defect: high` — `_clear_irq_vector` explicitly handles `move_in_progress` while omitting the second half of the same two-phase migration state (`move_cleanup_count > 0`), and `irq_move_cleanup_interrupt` mutates `vector_irq` without re-validating its unlocked read under `desc->lock`.
  - `trigger under Qubes defaults: medium` — every operation in the path is reachable from a default 2-vCPU HVM driver domain (`sys-net` / `sys-usb`) or its stub domain, gated on hitting the window between `send_cleanup_vector()` on the new pCPU and `irq_move_cleanup_interrupt()` on the old pCPU.

## LEAD X44-0144-02 | xen/arch/x86/irq.c:305 | create_irq() grants caller IRQ access and writes creator_domid unlocked before PIRQ mapping is serialized

- **Path from attacker to defect:**
  1. Caller with `XSM_DM_PRIV` invokes `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317-352`) -> `physdev_map_pirq` (`physdev.c:112-127`, taking only shared `read_lock(&d->pci_lock)`) -> `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3035-3078`, with `index == -1` or `MAP_PIRQ_TYPE_MULTI_MSI`, before `write_lock(&d->event_lock)` at `irq.c:3056`) -> `create_irq(NUMA_NO_NODE, true)` (`irq.c:265-315`).
  2. Also called mid-loop in `map_domain_pirq` (`irq.c:2309-2313`) for `MAP_PIRQ_TYPE_MULTI_MSI` while `write_lock(&d->event_lock)` is held on `d` and `desc->lock` is not held on the new `irq`.

- **Attacker-controlled inputs and what goes wrong:**
  In `create_irq` (`xen/arch/x86/irq.c:301-314`):
  ```c
    else if ( grant_access )
    {
        struct domain *currd = current->domain;

        ret = irq_permit_access(currd, irq);
        if ( ret )
            printk(XENLOG_G_ERR
                   "Could not grant %pd access to IRQ%d (error %d)\n",
                   currd, irq, ret);
        else
            desc->arch.creator_domid = currd->domain_id;
    }
  ```
  And in `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3035-3079`):
  ```c
        if( irq == -1 )
            irq = create_irq(NUMA_NO_NODE, true);
    ...
    write_lock(&d->event_lock);
    pirq = allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr);
    ...
    ret = map_domain_pirq(d, pirq, irq, type, msi);
    ...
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
  Consequences (if the calling domain has `>= 2` vCPUs):
  - `shown`: vCPU 0 calls `PHYSDEVOP_map_pirq` with `MAP_PIRQ_TYPE_MSI`, `index = -1`, and a non-existent `sbdf` (so `map_domain_pirq` will fail at `pci_get_pdev` at `irq.c:2260`). Before `map_domain_pirq` fails and calls `destroy_irq(irq)` at `irq.c:3077`, `create_irq` has already granted `irq_permit_access(currd, irq)` at `irq.c:305`. Because `physdev_map_pirq` only takes `read_lock(&d->pci_lock)`, vCPU 1 of `currd` can concurrently call `PHYSDEVOP_map_pirq` with `MAP_PIRQ_TYPE_MSI`, `index = irq` (passing `irq_access_permitted(current->domain, irq)` at `irq.c:2196` and `desc->handler == &no_irq_type` at `irq.c:2277`), and a valid `sbdf`, successfully binding `irq` to `d` right after vCPU 0 drops `write_unlock(&d->event_lock)` at `irq.c:3069`.
  - `shown`: vCPU 0 then executes `destroy_irq(irq)` (`irq.c:3077`) on the live, newly mapped MSI IRQ of `d`, clearing its vector (`desc->arch.vector = IRQ_VECTOR_UNASSIGNED`), setting `desc->arch.used = IRQ_UNUSED`, and leaving `d`'s `pirq` and `pdev->msi_list` entry pointing to a destroyed `irq_desc`. A subsequent `PHYSDEVOP_unmap_pirq` on `d` calls `msi_free_irq` -> `destroy_irq(irq)` -> `_clear_irq_vector(desc)` and panics Xen at `BUG_ON(!valid_irq_vector(vector))` (`irq.c:205`).
  - `shown`: `desc->arch.creator_domid` is written (`irq.c:311`) and read/cleared (`destroy_irq` `irq.c:325-341`) outside `desc->lock`.

- **Preconditions under Qubes defaults:**
  - Requires a domain permitted to reach `allocate_and_map_msi_pirq` (`xsm_map_domain_pirq(XSM_DM_PRIV, d)` in `physdev.c:112`, or `vpci_msi_enable` if `has_vpci(d)` were enabled) to execute concurrently on `>= 2` vCPUs.
  - Under Qubes OS defaults, `XSM_DM_PRIV` is held only by the PV64 device-model stub domain (and dom0), and `libxl__build_device_model_args` / `libxl__spawn_stub_dm` (`tools/libs/light/libxl_dm.c:2082`) sets `dm_config->b_info.max_vcpus = 1` on stub domains, while `has_vpci(d)` (`X86_EMU_VPCI`) is not enabled for unprivileged HVM or PVH domains.

- **Decisive lab observation:**
  In a configuration with a 2-vCPU stub domain (or DomU vPCI if enabled), race vCPU 0 calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, index=-1, bad_sbdf)` against vCPU 1 calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, index=<allocated_irq>, valid_sbdf)` followed by `PHYSDEVOP_unmap_pirq`: Xen panics at `BUG_ON(!valid_irq_vector(vector))` in `_clear_irq_vector` (`xen/arch/x86/irq.c:205`).

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`119f9b8f47`): `create_irq` (`265-315`), `destroy_irq` (`317-366`, `creator_domid` added by `92d9101eab` *"x86: allow stubdom access to irq created for msi"*), and `allocate_and_map_msi_pirq` (`3020-3083`) are unchanged.
  - `xsa-history.tsv`: `XSA-46` (`545607eb3cfe`) added Dom0 `irq_permit_access` in `create_irq`; `92d9101eab` extended it to stub domains without locking against concurrent `index = irq` calls.
  - Tracker (`/srv/qubes-lab/tracker`): `XF44-0011` found the single-threaded IRQ leak when `map_domain_pirq` returns `0` on `old_irq > 0`; this concurrent hijack-before-`destroy_irq` race is not in the tracker.

- **Comparison with `r43`:**
  `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:261-362` and `:2998-3061`) has the identical code.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:create_irq` and `query --tree r44 "grant IRQ access permission to domain before mapping completes and destroy IRQ on error"`.
  - Checked `map_domain_pirq` (`irq.c:2226-2237` and `:2322-2330`): those grant `irq_permit_access(d, irq)` to target domain `d` while holding `write_lock(&d->event_lock)` and revoke it under the same lock on failure (`irq.c:2361-2362, 2393`).

- **Optional features, modes, and Qubes defaults:**
  - `CONFIG_XSM` (`# CONFIG_XSM is not set` in `xen/.config`; dummy policy `xsm/dummy.h:93-96` grants `XSM_DM_PRIV` when `src->target == d`; guest cannot change).
  - Stub domain vCPU count: `dm_config->b_info.max_vcpus = 1` in `tools/libs/light/libxl_dm.c:2082` (Qubes default 1 vCPU; neither guest nor stub domain can increase `max_vcpus`).
  - `has_vpci(d)`: `X86_EMU_VPCI` is disabled for all non-hardware domains (`xen/arch/x86/domain.c`, guest cannot change).

- **Ratings:**
  - `defect: medium` — `create_irq` publishes `irq_permit_access(currd, irq)` before the caller holds `d->event_lock` or `desc->lock`, allowing an unserialized `index = irq` mapping to collide with `destroy_irq(irq)` when a caller has `>= 2` vCPUs.
  - `trigger under Qubes defaults: low` — under Qubes defaults only a stub domain has `XSM_DM_PRIV` and `libxl_dm.c:2082` fixes stub domains to `max_vcpus = 1`.

## LEAD X44-0144-03 | xen/arch/x86/irq.c:345 | destroy_irq() clears IRQ_GUEST and raw-xfrees live irq_guest_action_t on bound secondary multi-MSI IRQs

- **Path from attacker to defect:**
  1. A PV64 stub domain (`XSM_DM_PRIV`) maps a multi-vector MSI capability (`entry_nr >= 2`) on its target HVM domain's passed-through PCI device via `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:332-352`, `MAP_PIRQ_TYPE_MULTI_MSI`) -> `physdev_map_pirq` (`physdev.c:126`) -> `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3034-3064`) -> `map_domain_pirq` (`irq.c:2289-2342`), allocating `pirq + 0 .. pirq + nr - 1` and `msi_desc[0..nr-1].irq`.
  2. The stub domain binds secondary vector `pirq + 1` (`irq1 = msi_desc[1].irq`) via `XEN_DOMCTL_bind_pt_irq` (`xen/arch/x86/domctl.c:615-640` -> `pt_irq_create_bind` at `xen/drivers/passthrough/x86/hvm.c:310` -> `pirq_guest_bind` at `irq.c:1630-1748`), setting `desc1->status |= IRQ_GUEST` and `desc1->action = (struct irqaction *)action1` (with allocated `action1->cpu_eoi_map` and initialized `action1->eoi_timer`). If the multi-MSI device lacks per-vector masking (`!msi_maskable_irq(desc1->msi_desc)`, `xen/arch/x86/msi.c:308-313`), `action1->ack_type` is `ACKTYPE_EOI` (`irq.c:1590`), and a single interrupt on `irq1` arms `action1->eoi_timer` for `NOW() + MILLISECS(1)` (`do_IRQ_guest` at `irq.c:1975`).
  3. The stub domain calls `do_physdev_op(PHYSDEVOP_unmap_pirq)` on base `pirq` (`physdev.c:363-375` -> `physdev_unmap_pirq` at `physdev.c:161` -> `unmap_domain_pirq` at `irq.c:2402-2511`). `unmap_domain_pirq` calls `pirq_guest_force_unbind(d, info)` **only** on `pirq + 0` (`irq.c:2452`), never on `pirq + i` for `i >= 1`, and then calls `msi_free_irq(msi_desc)` (`irq.c:2510` -> `xen/arch/x86/msi.c:550-554`), which loops over all `nr` entries and calls `destroy_irq(entry[nr].irq)` (`irq.c:317-366`) on the still-bound `irq1`.

- **Attacker-controlled inputs and what goes wrong:**
  The stub domain controls `MAP_PIRQ_TYPE_MULTI_MSI` (`entry_nr >= 2`), which PIRQs (`pirq + 0`, `pirq + 1`) are bound via `XEN_DOMCTL_bind_pt_irq`, and when `PHYSDEVOP_unmap_pirq(pirq)` is invoked. In `destroy_irq` (`xen/arch/x86/irq.c:344-366`):
  ```c
    spin_lock_irqsave(&desc->lock, flags);
    desc->status  &= ~IRQ_GUEST;
    desc->handler->shutdown(desc);
    desc->status |= IRQ_DISABLED;
    action = desc->action;
    desc->action  = NULL;
    desc->msi_desc = NULL;
    cpumask_setall(desc->affinity);
    spin_unlock_irqrestore(&desc->lock, flags);
    ...
    xfree(action);
  ```
  Consequences:
  - `shown` (Xen heap use-after-free): When `irq1` is non-maskable (`!msi_maskable_irq`, `ACKTYPE_EOI`) and `PHYSDEVOP_unmap_pirq(pirq)` runs within 1 ms after an interrupt armed `action1->eoi_timer` (`irq.c:1975`), `destroy_irq(irq1)` frees `action1` via `xfree(action)` (`irq.c:365`) **without** calling `kill_timer(&action1->eoi_timer)` (contrast `pirq_guest_force_unbind` at `irq.c:1916`). `action1->eoi_timer` remains linked in Xen's per-CPU timer heap/list inside freed Xen heap memory, causing a hypervisor heap use-after-free and memory corruption when `timer_softirq_action()` expires or reorders the timer.
  - `shown` (deterministic host `BUG_ON` crash): If the stub domain leaves `pirq + 0` unbound and binds only `pirq + 1`, `forced_unbind` at `unmap_domain_pirq` (`irq.c:2452`) is `false`, so the `i = 1` loop (`irq.c:2478-2479`) calls `clear_domain_irq_pirq(d, irq1, info1)` (setting `info1->arch.irq = 0`) while `pirq_dpci(info1)->flags` still has `HVM_IRQ_DPCI_MAPPED` set, and `destroy_irq(irq1)` frees `action1`. When the stub domain subsequently calls `XEN_DOMCTL_unbind_pt_irq` on `pirq + 1` (or the qube shuts down and `pci_clean_dpci_irq` at `xen/drivers/passthrough/x86/hvm.c:1025` runs), `pirq_guest_unbind(d, info1)` (`irq.c:1854-1859`) sees `pirq_spin_lock_irq_desc(info1, NULL) == NULL` and executes `irq = -pirq->arch.irq; BUG_ON(irq <= 0);` with `irq == 0`, panicking the Xen host even on maskable multi-MSI devices with zero interrupts fired.
  - `shown` (NULL pointer dereference race + stuck APIC EOI): If `pirq + 0` was also bound (`forced_unbind == true`), `unmap_domain_pirq` (`irq.c:2482-2485`) sets `info1->arch.irq = -irq1` and `d->arch.irq_pirq[irq1] = -pirq` at `i = 1` while `desc1->status` still has `IRQ_GUEST` set until `destroy_irq(irq1)` at `irq.c:2510`; an interrupt or `irq_guest_eoi_timer_fn` firing on `irq1` in that window looks up `pirq_info(d, domain_irq_to_pirq(d, irq1))` (`-pirq` -> `NULL`) and dereferences `NULL` at `irq.c:1966` or `irq.c:1239`. Any `pending_eoi` entry already pushed for `irq1` (`ACKTYPE_EOI`) is never marked ready via `set_eoi_ready`.
  - `shown` (Xen heap memory leak): Every `destroy_irq()` call on a bound secondary multi-MSI descriptor leaks `action->cpu_eoi_map` because `free_cpumask_var()` is never called before `xfree(action)` (when `NR_CPUS > 2 * BITS_PER_LONG`, or in any build that allocates `cpumask_var_t` out-of-line; note `CONFIG_NR_CPUS=256` > 128 in Qubes `xen/.config`, so `cpumask_var_t` is dynamically heap-allocated via `xmalloc` on every `pirq_guest_bind`!).

- **Preconditions under Qubes defaults:**
  - Single-vCPU PV64 stub domain (`XSM_DM_PRIV`, default for `sys-net`, `sys-usb`, and any HVM qube with PCI passthrough) where the passed-through PCI device advertises a PCI MSI capability (`PCI_CAP_ID_MSI`) with `Multiple Message Capable >= 1` (`>= 2` vectors).
  - For the deterministic `BUG_ON(irq <= 0)` host crash and the `cpu_eoi_map` Xen heap leak (`CONFIG_NR_CPUS=256`), any multi-MSI device suffices with no device interrupt needed; for the active `eoi_timer` Xen heap use-after-free, the MSI capability must lack per-vector masking (`PCI_MSI_FLAGS_MASKBIT == 0`) and deliver at least one interrupt within 1 ms before unmap.

- **Decisive lab observation:**
  From a 1-vCPU stub domain managing an HVM qube with a multi-MSI PCI device (e.g. `Multiple Message Capable >= 2`), call `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr=2)`, call `XEN_DOMCTL_bind_pt_irq` only on `pirq + 1`, call `PHYSDEVOP_unmap_pirq(pirq)`, and then call `XEN_DOMCTL_unbind_pt_irq` on `pirq + 1` (or destroy the domain): Xen panics immediately at `Xen BUG at arch/x86/irq.c:1859` (`pirq_guest_unbind`). On a non-maskable multi-MSI device, firing an interrupt on `pirq + 1` and immediately calling `PHYSDEVOP_unmap_pirq(pirq)` corrupts/crashes inside `timer_softirq_action` within 1 ms.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`119f9b8f47`): `destroy_irq` (`irq.c:317-366`) and `unmap_domain_pirq` (`irq.c:2402-2514`, multi-MSI added by `d1b6d0a02489` *"x86: enable multi-vector MSI"*) are unchanged.
  - `xsa-history.tsv`: `XSA-458` (`57338346f29c`) fixed an error-path double unlock in `map_domain_pirq` for multi-vector MSI, not `unmap_domain_pirq` / `destroy_irq` on bound secondary multi-MSI vectors.
  - Tracker and earlier review lanes (`/srv/qubes-lab/tracker`, `EXP-U39`, `EXP-U55`, `XF44-0011`): `EXP-U39-03` found `allocate_pirq` `entry_nr=0` when `pirq >= 0`; zero hits for `destroy_irq` freeing bound `irq_guest_action_t` or `unmap_domain_pirq` missing per-vector `pirq_guest_force_unbind`.

- **Comparison with `r43`:**
  `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:313-362` and `:2382-2494`, with `CONFIG_NR_CPUS=256`) has the identical code and heap-allocated `cpumask_var_t`.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:destroy_irq` and `query --tree r44 "free irqaction or destroy IRQ without unbinding guest action or killing timer"`.
  - Checked `release_irq` (`irq.c:1081-1101`): `__init` and unused on x86.
  - Checked `pci_cleanup_msi` (`xen/arch/x86/msi.c:1223-1229` -> `msi_free_irqs` -> `msi_free_irq` -> `destroy_irq`): only called from `pci_remove_device` (`xen/drivers/passthrough/pci.c:882`, dom0 `PHYSDEVOP_manage_pci_remove`).
  - Checked `map_domain_pirq` multi-MSI error path (`irq.c:2349-2373`): newly mapped vectors in `map_domain_pirq` cannot yet have `pirq_guest_bind` called on them because `write_lock(&d->event_lock)` is held throughout `map_domain_pirq`.

- **Optional features, modes, and Qubes defaults:**
  - `CONFIG_HAS_PCI_MSI=y` and `CONFIG_NR_CPUS=256` (`xen/.config`, built in; `NR_CPUS > 2 * BITS_PER_LONG` makes `cpumask_var_t` a heap pointer in `xen/include/xen/cpumask.h:425`; guest cannot change).
  - `CONFIG_XSM` (`# CONFIG_XSM is not set`; dummy XSM `XSM_DM_PRIV` permits the default 1-vCPU PV64 stub domain of `sys-net`/`sys-usb` to call `PHYSDEVOP_map_pirq`, `XEN_DOMCTL_bind_pt_irq`, `PHYSDEVOP_unmap_pirq`, and `XEN_DOMCTL_unbind_pt_irq` on its target HVM domain).

- **Ratings:**
  - `defect: high` — `destroy_irq` blindly strips `IRQ_GUEST` and calls `xfree(action)` on a `struct irq_guest_action_t` without killing its embedded `eoi_timer`, freeing `cpu_eoi_map`, or detaching guest bindings, while `unmap_domain_pirq` only force-unbinds `pirq + 0` of a multi-MSI group.
  - `trigger under Qubes defaults: high` — deterministically triggerable from a standard 1-vCPU Qubes PV64 stub domain whenever the assigned PCI device supports `>= 2` MSI vectors (`Multiple Message Capable >= 1`).

## LEAD X44-0144-04 | xen/arch/x86/irq.c:1030 | irq_ratelimit_timer_fn() unconditionally calls handler->enable() on unbound or disabled IRQs

- **Path from attacker to defect:**
  1. A passthrough PCI device assigned to a driver domain (`sys-net`, `sys-usb`) or HVM qube delivers `>= 10,000` interrupts within a 10 ms quantum while bound (`desc->status & IRQ_GUEST`).
  2. `do_IRQ` (`xen/arch/x86/irq.c:2045-2066`) calls `desc->handler->disable(desc)`, arms `irq_ratelimit_timer` for `now + MILLISECS(10)`, and links `desc->rl_link` onto `irq_ratelimit_list` (without setting `IRQ_DISABLED` in `desc->status`).
  3. Before the 10 ms timer fires, the guest or stub domain unbinds the PIRQ (`EVTCHNOP_close` -> `evtchn_close` at `xen/common/event_channel.c:740` -> `pirq_guest_unbind` at `irq.c:1866`, or `XEN_DOMCTL_unbind_pt_irq` -> `pt_irq_destroy_bind` at `xen/drivers/passthrough/x86/hvm.c:663` -> `pirq_guest_unbind`, or `PHYSDEVOP_unmap_pirq` -> `pirq_guest_force_unbind` at `irq.c:2452`), which runs `__pirq_guest_unbind` (`irq.c:1816-1840`): masking hardware, setting `desc->status |= IRQ_DISABLED`, clearing `IRQ_GUEST`, and setting `desc->action = NULL` — **without** removing `desc->rl_link` from `irq_ratelimit_list`.
  4. When the 10 ms timer expires, `timer_softirq_action` invokes `irq_ratelimit_timer_fn` (`xen/arch/x86/irq.c:1020-1037`).

- **Attacker-controlled inputs and what goes wrong:**
  The untrusted device and driver domain / stub domain control the interrupt rate and unbind timing within the 10 ms window. In `irq_ratelimit_timer_fn` (`xen/arch/x86/irq.c:1020-1037`):
  ```c
  static void cf_check irq_ratelimit_timer_fn(void *data)
  {
      struct irq_desc *desc, *tmp;
      unsigned long flags;

      spin_lock_irqsave(&irq_ratelimit_lock, flags);

      list_for_each_entry_safe ( desc, tmp, &irq_ratelimit_list, rl_link )
      {
          spin_lock(&desc->lock);
          desc->handler->enable(desc);
          list_del(&desc->rl_link);
          INIT_LIST_HEAD(&desc->rl_link);
          spin_unlock(&desc->lock);
      }

      spin_unlock_irqrestore(&irq_ratelimit_lock, flags);
  }
  ```
  Consequences:
  - `shown`: `irq_ratelimit_timer_fn` unconditionally invokes `desc->handler->enable(desc)` (`irq.c:1030`) without checking `if ( !(desc->status & IRQ_DISABLED) )` (or `desc->status & IRQ_GUEST`).
  - `shown`: For a passed-through IO-APIC level-triggered GSI (`ioapic_level_type`, whose `.shutdown = mask_IO_APIC_irq` leaves `desc->handler = &ioapic_level_type` and whose `.enable` is `unmask_IO_APIC_irq` at `xen/arch/x86/io_apic.c:1734-1743`), `irq_ratelimit_timer_fn` unmasks the physical IO-APIC pin in hardware while `desc->status` has `IRQ_DISABLED` set and `IRQ_GUEST` cleared (`desc->action == NULL`).
  - `shown`: Under the default `ioapic_ack_new = true` (`xen/arch/x86/io_apic.c:55, 2020-2023`), `ioapic_level_type.ack` is `irq_complete_move` (does not mask the IO-APIC pin) and `ioapic_level_type.end` is `end_level_ioapic_irq_new` (`io_apic.c:1668-1714`), which issues `end_nonmaskable_irq` (`ack_APIC_irq()`) and never masks the IO-APIC pin when `is_level` is true. Because `IRQ_GUEST` is clear, `do_IRQ` (`irq.c:2043-2086`) skips the `IRQ_GUEST`-only ratelimiter entirely and jumps to `out:`, EOIing the unmasked level-triggered pin on every `iret` and livelocking the target physical CPU in an un-ratelimited hardware interrupt storm for as long as the device holds its INTx line asserted.

- **Preconditions under Qubes defaults:**
  - `irq_ratelimit_threshold` is non-zero (`10000` per 10 ms by default, `irq.c:65`).
  - A driver domain (`sys-net` or `sys-usb`) or HVM qube has a passed-through PCI device routed via an IO-APIC GSI (INTx) capable of generating `>= 10,000` interrupts in 10 ms and keeping its INTx line asserted after unbind.
  - Could not establish from source alone whether physical PCIe root-complex INTx emulation on modern chipsets can sustain 10,000 level-triggered cycles in 10 ms (1 MHz guest EOI rate via `PHYSDEVOP_eoi` / HVM EOI) to enter `irq_ratelimit_list` before unbinding.

- **Decisive lab observation:**
  With a passed-through PCI device using INTx (or lowered `irq_ratelimit=` boot threshold to confirm mechanism), trigger ratelimiting on the GSI so `desc` enters `irq_ratelimit_list`, unbind the PIRQ before 10 ms elapses while leaving the device asserting INTx, and observe 10 ms later in `xl debug-keys z` (`print_IO_APIC`) and `xl debug-keys i` (`dump_irqs`) that the IO-APIC RTE mask bit becomes `0` (unmasked) despite `desc->status` having `IRQ_DISABLED` set and `action == NULL`, accompanied by a continuous `irq_count` storm on the target pCPU.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`119f9b8f47`): `irq_ratelimit_timer_fn` (`irq.c:1020-1037`) is unchanged since its introduction in commit `74ebd6f959` (*"x86: irq ratelimit"*, 2009).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: zero hits for `irq_ratelimit_timer_fn` or `irq_ratelimit_list`.

- **Comparison with `r43`:**
  `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:1003-1020`) is byte-for-byte identical.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:irq_ratelimit_timer_fn` and `query --tree r44 "timer callback enables IRQ handler without checking IRQ_DISABLED status flag"`.
  - Checked `fixup_irqs` (`irq.c:2743-2760`): `fixup_irqs` also calls `desc->handler->disable(desc)` then `desc->handler->enable(desc)`, gated at `irq.c:2728` on `if (!desc->action || ...)` so unbound descriptors (`desc->action == NULL`) are skipped, though a bound descriptor that had `IRQ_DISABLED` set via `disable_irq()` would also be enabled during CPU offlining (dom0-only).

- **Optional features, modes, and Qubes defaults:**
  - `irq_ratelimit` (`irq_ratelimit_threshold = 10000` in `irq.c:65`; Qubes `qubes-vmm-xen` and `qubes-core-admin` do not pass `irq_ratelimit=0`, so ratelimiting is enabled by default; guest cannot change).
  - `ioapic_ack` (`ioapic_ack_new = true` by default in `io_apic.c:55`, switched to `false` only at `apic.c:357` if `nr_ioapics > 1 && !directed_eoi_enabled && !ioapic_ack_forced`; modern single-IO-APIC or directed-EOI x86 hosts keep `ioapic_ack_new = true`; guest cannot change).

- **Ratings:**
  - `defect: high` — `irq_ratelimit_timer_fn` violates the `IRQ_DISABLED` invariant by calling `desc->handler->enable(desc)` on descriptors that were unbound/disabled during the 10 ms ratelimit window.
  - `trigger under Qubes defaults: medium` — enabled by default for any passthrough PCI device using INTx GSI, conditioned on driving 10,000 EOIed interrupts within 10 ms to arm the ratelimiter before unbinding.

## LEAD X44-0144-05 | xen/arch/x86/irq.c:1261 | irq_guest_eoi_timer_fn() holds per-CPU scratch_cpumask live across spin_unlock_irq() into on_selected_cpus()

- **Path from attacker to defect:**
  1. A passthrough PCI device using an `ACKTYPE_EOI` interrupt (any level-triggered IO-APIC GSI under default `ioapic_ack_new = true`, or a non-maskable MSI) fires in a driver domain (`sys-net`, `sys-usb`) or HVM qube (`do_IRQ` -> `do_IRQ_guest` at `xen/arch/x86/irq.c:1947-1976`), recording the pCPU in `action->cpu_eoi_map`, pushing an unready entry onto `this_cpu(pending_eoi)`, and arming `action->eoi_timer` for `NOW() + MILLISECS(1)`.
  2. The guest withholds EOI for 1 ms, causing `timer_softirq_action` to run `irq_guest_eoi_timer_fn` (`xen/arch/x86/irq.c:1214-1270`).

- **Attacker-controlled inputs and what goes wrong:**
  The guest controls EOI withholding (forcing `irq_guest_eoi_timer_fn` every 1 ms) and DMA/interrupt activity. In `irq_guest_eoi_timer_fn` (`xen/arch/x86/irq.c:1234-1266`):
  ```c
    for ( i = 0; i < action->nr_guests; i++ )
    {
        struct domain *d = action->guest[i];
        struct pirq *pirq = pirq_info(d, domain_irq_to_pirq(d, irq));

        if ( test_and_clear_bool(pirq->masked) )
            action->in_flight--;
    }
    ...
    case ACKTYPE_EOI:
        cpu_eoi_map = this_cpu(scratch_cpumask);
        cpumask_copy(cpu_eoi_map, action->cpu_eoi_map);
        spin_unlock_irq(&desc->lock);
        on_selected_cpus(cpu_eoi_map, set_eoi_ready, desc, 0);
        return;
  ```
  Consequences:
  - `shown`: `irq_guest_eoi_timer_fn` writes `this_cpu(scratch_cpumask)` while interrupts are disabled, then calls `spin_unlock_irq(&desc->lock)` (`irq.c:1263`, re-enabling local hardware interrupts on the current pCPU) **before** `on_selected_cpus(cpu_eoi_map, ...)` acquires `call_lock` and copies `selected` (`xen/common/smp.c:56-58`). In contrast, `desc_guest_eoi` (`irq.c:1511, 1534-1549`) and `__pirq_guest_unbind` (`irq.c:1764, 1796-1799, 1826-1832`) use a private stack `cpumask_t cpu_eoi_map`.
  - `shown`: `msi_compose_msg` (`xen/arch/x86/msi.c:166`) overwrites `this_cpu(scratch_cpumask)` and is called from hardirq context when an IOMMU fault/event MSI has `IRQ_MOVE_PENDING` set (`iommu_msi_ack` at `xen/drivers/passthrough/amd/iommu_init.c:435` -> `move_masked_irq` -> `set_x2apic_affinity` at `amd/iommu_init.c:498`, and `dma_msi_ack` at `xen/drivers/passthrough/vtd/iommu.c:1162` -> `move_masked_irq` -> `dma_msi_set_affinity` at `vtd/iommu.c:1185`). If such an interrupt preempts between `irq.c:1263` and `smp.c:58`, `cpu_eoi_map` is overwritten with the IOMMU MSI's CPU mask.
  - `shown`: Because `irq_guest_eoi_timer_fn` already cleared `pirq->masked` and decremented `action->in_flight` to `0` (`irq.c:1239-1240`), any pCPU dropped from `cpu_eoi_map` never receives `set_eoi_ready`, leaving its `pending_eoi` entry at `ready = 0` (blocking lower-priority Local APIC EOIs on that pCPU) and its bit set in `action->cpu_eoi_map` until unbind or a subsequent EOI cycle.

- **Preconditions under Qubes defaults:**
  - Driver domain (`sys-net`, `sys-usb`) or HVM qube with an `ACKTYPE_EOI` passthrough interrupt (GSI or non-maskable MSI).
  - Preemption between `irq.c:1263` and `smp.c:58` by a higher-priority hardirq handler that writes `this_cpu(scratch_cpumask)` (specifically an IOMMU MSI whose `IRQ_MOVE_PENDING` flag is set; note IOMMU MSIs do not change affinity during normal guest runtime unless dom0/CPU offlining moves them).

- **Decisive lab observation:**
  Inspect `this_cpu(scratch_cpumask)` across `spin_unlock_irq(&desc->lock)` in `irq_guest_eoi_timer_fn` (`irq.c:1261-1264`) while triggering concurrent IOMMU fault MSI affinity movement on the same pCPU: `on_selected_cpus` receives the clobbered mask instead of `action->cpu_eoi_map`, leaving `action->cpu_eoi_map` non-empty and `pending_eoi` unready on the missed pCPU.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`119f9b8f47`): `irq_guest_eoi_timer_fn` (`irq.c:1260-1265`) is unchanged since commit `b31b785dbd82` (*"x86/IRQ: eliminate some on-stack cpumask_t instances"*, July 2019).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: zero hits for `irq_guest_eoi_timer_fn` or `scratch_cpumask`.

- **Comparison with `r43`:**
  `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:1243-1249`) has the identical code.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:irq_guest_eoi_timer_fn` and `query --tree r44 "copy cpumask into per-cpu scratch_cpumask then unlock spinlock enabling interrupts before on_selected_cpus"`, and audited every `scratch_cpumask` reference in `r44`:
    - `xen/arch/x86/irq.c:203` (`_clear_irq_vector`): local interrupts stay disabled under `spin_lock_irqsave(&desc->lock, flags)`.
    - `xen/arch/x86/irq.c:2637` (`fixup_irqs`): runs with local interrupts disabled during CPU offline (`!cpu_online(cpu)`).
    - `xen/arch/x86/io_apic.c:2137` (`io_apic_set_pci_routing`, dom0/boot) and `:2334` (`ioapic_guest_write`, holds `spin_lock_irqsave(&ioapic_lock, flags)`).
    - `xen/arch/x86/mm.c:3047, 3773, 3818, 4537, 4557`: hypercall paths run with local interrupts enabled (`BUG_ON(in_irq())` at `mm.c:3049`), which also assume no hardirq touches `this_cpu(scratch_cpumask)` — an assumption violated by `msi_compose_msg` (`xen/arch/x86/msi.c:166`) when called from `iommu_msi_ack` / `dma_msi_ack` in hardirq context (outside this chunk).

- **Optional features, modes, and Qubes defaults:**
  - `ioapic_ack_new = true` (`xen/arch/x86/io_apic.c:55`, default `ACKTYPE_EOI` for level-triggered GSIs; guest cannot change).
  - Intel VT-d / AMD-Vi IOMMU enabled by default in Qubes (`iommu=required` for PCI passthrough domains; guest cannot change).

- **Ratings:**
  - `defect: high` — holding a non-reentrant per-CPU scratch buffer live across `spin_unlock_irq()` is a direct concurrency bug introduced by `b31b785dbd82`.
  - `trigger under Qubes defaults: low` — while `irq_guest_eoi_timer_fn` is easily triggered every 1 ms by a guest, the only in-tree hardirq writer of `scratch_cpumask` (`msi_compose_msg` via IOMMU MSI `move_masked_irq`) requires `IRQ_MOVE_PENDING` on the IOMMU MSI, which guests cannot trigger under Qubes defaults.

## LEAD X44-0144-06 | xen/arch/x86/irq.c:1454 | flush_ready_eoi() pops ready pending_eoi entries without issuing APIC EOI after MSI unmap resets handler to no_irq_type

- **Path from attacker to defect:**
  1. On physical CPU `P`, a lower-vector non-maskable PCI MSI (`pci_msi_nonmaskable` at `xen/arch/x86/msi.c:468-477`, `.end = end_nonmaskable_irq`, `ack_type = ACKTYPE_EOI` per `irq.c:1590`) assigned to an HVM driver domain (`sys-net`, `sys-usb`) or its stub domain fires at vector `V_low` (`do_IRQ` -> `do_IRQ_guest` at `irq.c:1947-1958`), leaving `V_low` set in pCPU `P`'s hardware Local APIC `ISR` register and pushing `peoi[0] = {irq = irqA, vector = V_low, ready = 0}` onto `per_cpu(pending_eoi, P)`.
  2. Before `V_low` is EOIed (within `< 1 ms`), a higher-priority `ACKTYPE_EOI` interrupt `irqB` (`V_high > V_low`, e.g. a PCI INTx GSI or second non-maskable MSI) fires on pCPU `P`, pushing `peoi[1] = {irq = irqB, vector = V_high, ready = 0}` above `peoi[0]` on `per_cpu(pending_eoi, P)`.
  3. While `peoi[1]` (`irqB`) is still un-EOIed (`peoi[1].ready == 0`), the guest disables MSI in PCI config space or the stub domain calls `do_physdev_op(PHYSDEVOP_unmap_pirq)` on `pirqA` (`xen/arch/x86/physdev.c:363-375` -> `physdev_unmap_pirq` -> `unmap_domain_pirq` at `irq.c:2452-2510`):
     - `pirq_guest_force_unbind(d, infoA)` (`irq.c:2452` -> `__pirq_guest_unbind` at `irq.c:1826-1833`) runs `on_selected_cpus(&cpu_eoi_map, set_eoi_ready, descA, 1)`. On pCPU `P`, `set_eoi_ready` (`irq.c:1485-1496`) sets `peoi[0].ready = 1`, then calls `flush_ready_eoi()`, which immediately stops at `peoi[1].ready == 0` without popping or EOIing `peoi[0]`.
     - `unmap_domain_pirq` (`irq.c:2490`) and `msi_free_irq` -> `destroy_irq` (`irq.c:358`) then overwrite `descA->handler = &no_irq_type`.
  4. Within `< 1 ms`, `irqB` is EOIed (via guest `PHYSDEVOP_eoi` / HVM EOI or `irqB`'s 1 ms `eoi_timer`), calling `flush_ready_eoi()` (`xen/arch/x86/irq.c:1438-1460`) on pCPU `P`.

- **Attacker-controlled inputs and what goes wrong:**
  The guest or stub domain controls unmapping `pirqA` while withholding EOI on higher-vector `irqB` for `< 1 ms`. In `flush_ready_eoi` (`xen/arch/x86/irq.c:1446-1460`) and `xen/common/irq.c:6-17`:
  ```c
    sp = pending_eoi_sp(peoi);

    while ( (--sp >= 0) && peoi[sp].ready )
    {
        irq = peoi[sp].irq;
        ASSERT(irq > 0);
        desc = irq_to_desc(irq);
        spin_lock(&desc->lock);
        if ( desc->handler->end )
            desc->handler->end(desc, peoi[sp].vector);
        spin_unlock(&desc->lock);
    }

    pending_eoi_sp(peoi) = sp+1;
  ```
  ```c
  const hw_irq_controller no_irq_type = {
      ...
  #ifdef irq_end_none /* Hook is optional per arch */
      .end       = irq_end_none,
  #endif
  };
  ```
  Consequences:
  - `shown`: On x86, `irq_end_none` is not defined (`xen/arch/x86/include/asm/irq.h`), so `no_irq_type.end == NULL` (and if `irqA` was immediately reallocated to a maskable MSI/MSI-X, `pci_msi_maskable.end` is also `NULL` at `xen/arch/x86/msi.c:457-465`). When `flush_ready_eoi()` drains `peoi[1]` (`irqB`, issuing `ack_APIC_irq()` for `V_high`) and reaches `peoi[0]` (`irqA`, `ready == 1`), `if (desc->handler->end)` is false (`NULL`), so `flush_ready_eoi()` **skips** `end_nonmaskable_irq` / `ack_APIC_irq()` while still popping `peoi[0]` off `pending_eoi` (`pending_eoi_sp(peoi) = 0` at `irq.c:1459`).
  - `shown`: `__pirq_guest_unbind` even notes at `irq.c:1821-1825` (*"We will need to make this a stronger barrier if in future we allow an interrupt vectors to be re-bound to a different PIC. In that case we would need to flush all ready EOIs before returning as otherwise the desc->handler could change and we would call the wrong 'end' hook"*), overlooking that MSI unmap/destroy already changes `desc->handler` from `&pci_msi_nonmaskable` to `&no_irq_type`.
  - `inferred` (from x86 Local APIC architecture): Because `V_low` was delivered through the physical CPU's Local APIC and never received an APIC EOI (`ack_APIC_irq()`), bit `V_low` remains permanently set in that physical CPU's hardware Local APIC `ISR` register (`PPR >= (V_low & 0xf0)`) while `pending_eoi` is now empty. All hardware interrupts at vectors `0x20 .. (V_low | 0xf)` on that physical CPU (including `IRQ_MOVE_CLEANUP_VECTOR = 0x22`, `HPET_BROADCAST_VECTOR = 0x30`, and dom0 storage/network/timer device vectors below `V_low | 0xf`) are permanently blocked in hardware until host reboot; repeating across physical CPUs with high dynamic vectors (up to `0xef`) freezes host interrupt delivery completely.

- **Preconditions under Qubes defaults:**
  - An HVM driver domain (`sys-net`, `sys-usb`) or its PV64 stub domain has a passed-through PCI device whose MSI capability lacks per-vector masking (`PCI_MSI_FLAGS_MASKBIT == 0`, so `setup_msi_irq` selects `pci_msi_nonmaskable` and `ACKTYPE_EOI`), plus at least one second `ACKTYPE_EOI` interrupt able to fire on the same pCPU at a higher vector (such as a PCI INTx GSI or a second non-maskable MSI vector).
  - Requires no stub-domain compromise when the HVM guest itself can toggle PCI `MSI Enable` in config space (causing unmodified stubdom QEMU to unmap the MSI PIRQ) while withholding guest EOI on the higher-vector interrupt.

- **Decisive lab observation:**
  In a nested or bare-metal lab with an emulated or physical non-maskable PCI MSI device (`PCI_MSI_FLAGS_MASKBIT == 0`) and a second `ACKTYPE_EOI` IRQ pinned to the same pCPU: fire the lower-vector non-maskable MSI (`V_low`), fire the higher-vector `ACKTYPE_EOI` IRQ (`V_high > V_low`) without EOIing either, disable/unmap the non-maskable MSI within 1 ms, then allow `V_high` to EOI. Inspect `apic_isr_read(V_low)` / `xl debug-keys` on that pCPU: `pending_eoi_sp` is `0`, `apic_isr_read(V_low)` remains `1` permanently, and no vector `<= (V_low | 0xf)` can be delivered on that pCPU anymore.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`119f9b8f47`): `flush_ready_eoi` (`irq.c:1438-1460`), `__pirq_guest_unbind` (`irq.c:1819-1839`), `unmap_domain_pirq` (`irq.c:2488-2492`), `destroy_irq` (`irq.c:358`), and `no_irq_type` (`xen/common/irq.c:6-17`) are unchanged.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: zero hits for `flush_ready_eoi` or `no_irq_type.end`.

- **Comparison with `r43`:**
  `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/irq.c:1420-1442`, `:1801-1821`, `:2468-2472`, and `xen/common/irq.c:6-17`) has the identical code.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/irq.c:flush_ready_eoi` and `query --tree r44 "pop pending EOI stack and skip APIC EOI when irq_desc handler changed to no_irq_type"`.
  - Checked `fixup_eoi` (`xen/arch/x86/irq.c:2786-2806`): marks all `peoi` entries `ready = 1` and calls `flush_ready_eoi()`, which suffers the same skipped `ack_APIC_irq()` if an unmapped MSI entry is already on `peoi` when a pCPU goes offline.
  - Checked `do_IRQ_guest` (`irq.c:1930-1938`): when `!action->nr_guests`, also checks `if (desc->handler->end) desc->handler->end(desc, vector)`, though `!action->nr_guests` is unreachable after `destroy_irq` clears `IRQ_GUEST` (instead an in-flight interrupt after `destroy_irq` hits `do_IRQ`'s non-guest `IRQ_DISABLED` path at `irq.c:2085 -> 2108`, which ALSO skips `ack_APIC_irq()` if `desc->handler` was already switched to `&no_irq_type` because `no_irq_type.ack` `irq_ack_none` DOES call `ack_bad_irq` -> `ack_APIC_irq()`, so an interrupt arriving *after* `desc->handler = &no_irq_type` IS ACKed by `irq_ack_none`, whereas one that arrived *before* `unmap_domain_pirq` and sat on `pending_eoi` is never ACKed!).

- **Optional features, modes, and Qubes defaults:**
  - `CONFIG_HAS_PCI_MSI=y` (`xen/.config`, built in; guest cannot change).
  - Non-maskable PCI MSI (`PCI_MSI_FLAGS_MASKBIT == 0` in the physical PCI device's MSI capability structure; hardware property of the passed-through PCI device, guest cannot change).
  - `ioapic_ack_new = true` (`xen/arch/x86/io_apic.c:55`, makes any level-triggered IO-APIC GSI `ACKTYPE_EOI`, providing a readily available second `ACKTYPE_EOI` source if the qube also has a GSI or a multi-vector non-maskable MSI device; guest cannot change).

- **Ratings:**
  - `defect: high` — `flush_ready_eoi` pops an in-service APIC vector from `pending_eoi` without issuing `ack_APIC_irq()` whenever `desc->handler` was reset to `&no_irq_type` (or reallocated to `pci_msi_maskable`) during unmap, directly realizing the hazard anticipated in `__pirq_guest_unbind`'s own comment.
  - `trigger under Qubes defaults: medium` — triggerable from an unprivileged HVM driver domain (`sys-net` / `sys-usb`) or its stub domain without needing stub-domain compromise, conditioned on the assigned PCI device exposing a non-maskable MSI capability (`PCI_MSI_FLAGS_MASKBIT == 0`).
