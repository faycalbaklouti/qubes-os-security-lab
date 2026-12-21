# Chunk X44-0005 Findings

Chunk: `X44-0005` (`r44`, `xen/arch/x86/domctl.c:1-1446`, 5 functions).

---

## LEAD X44-0005-01 | xen/arch/x86/domctl.c:255 | XEN_DOMCTL_ioport_permission(allow=0) and XEN_DOMCTL_ioport_mapping leave stale g2m_ioport_list entries allowing retained host PIO access

### Path from attacker to the line
1. Normal/compromised PV64 stub domain (`currd`, `currd->target == d`) for an HVM domain `d` with a passed-through PCI device having an I/O BAR (`PCI_BAR_IO`) invokes `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_ioport_mapping`, `add_mapping = 1`:
   - `do_domctl()` (`xen/common/domctl.c:315, 370, 536, 542`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:685-759`).
   - Passes `is_hvm_domain(d)` (`:696`), `xsm_ioport_mapping(XSM_DM_PRIV, d, ...)` (`:712`), and `ioports_access_permitted(currd, fmp, fmp + np - 1)` (`:719`, granted by `libxl_pci.c:1352, 1655`).
   - Inserts `struct g2m_ioport` into `d->arch.hvm.g2m_ioport_list` (`:747`) and calls `ioports_permit_access(d, fmp, fmp + np - 1)` (`:751`).
2. When dom0 detaches the PCI device from `d` (`qvm-pci detach` / `xl pci-detach` / `libxl_pci.c:2099`), dom0 invokes `XEN_DOMCTL_ioport_permission` with `allow_access = 0`:
   - `do_domctl()` (`xen/common/domctl.c:535, 542`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:234-259`) -> `ioports_deny_access(d, fp, fp + np - 1)` (`:255`).
   - Optionally, QEMU or dom0 also calls `XEN_DOMCTL_ioport_mapping` with `add_mapping = 0` (`xen/arch/x86/domctl.c:760-781`).
3. Thereafter, the HVM domain `d` executes `in`/`out` instructions on guest port `fgp`:
   - HVM PIO exit -> `g2m_portio_accept()` / `g2m_portio_read()` / `g2m_portio_write()` (`xen/arch/x86/hvm/io.c:147-249`, registered unconditionally on every HVM domain by `register_g2m_portio_handler(d)` at `xen/arch/x86/hvm/hvm.c:671`).

### Attacker control and defect
Quoted code (`xen/arch/x86/domctl.c:248-257`):
```c
        iocaps_double_lock(d, true);

        if ( !ioports_access_permitted(currd, fp, fp + np - 1) )
            ret = -EPERM;
        else if ( allow )
            ret = ioports_permit_access(d, fp, fp + np - 1);
        else
            ret = ioports_deny_access(d, fp, fp + np - 1);

        iocaps_double_unlock(d, true);
```
Quoted code (`xen/arch/x86/domctl.c:717-784`):
```c
        iocaps_double_lock(d, true);

        if ( !ioports_access_permitted(currd, fmp, fmp + np - 1) )
            ret = -EPERM;
        else if ( add )
        {
            ...
            write_lock(&hvm->g2m_ioport_lock);
            list_for_each_entry(g2m_ioport, &hvm->g2m_ioport_list, list)
                if (g2m_ioport->mport == fmp )
                {
                    g2m_ioport->gport = fgp;
                    g2m_ioport->np = np;
                    found = 1;
                    break;
                }
            if ( !found )
            {
                g2m_ioport = xmalloc(struct g2m_ioport);
                if ( !g2m_ioport )
                    ret = -ENOMEM;
            }
            if ( !found && !ret )
            {
                g2m_ioport->gport = fgp;
                g2m_ioport->mport = fmp;
                g2m_ioport->np = np;
                list_add_tail(&g2m_ioport->list, &hvm->g2m_ioport_list);
            }
            write_unlock(&hvm->g2m_ioport_lock);
            if ( !ret )
                ret = ioports_permit_access(d, fmp, fmp + np - 1);
            if ( ret && !found && g2m_ioport )
            {
                write_lock(&hvm->g2m_ioport_lock);
                list_del(&g2m_ioport->list);
                write_unlock(&hvm->g2m_ioport_lock);
                xfree(g2m_ioport);
            }
        }
        else
        {
            ...
            write_lock(&hvm->g2m_ioport_lock);
            list_for_each_entry(g2m_ioport, &hvm->g2m_ioport_list, list)
                if ( g2m_ioport->mport == fmp )
                {
                    list_del(&g2m_ioport->list);
                    xfree(g2m_ioport);
                    break;
                }
            write_unlock(&hvm->g2m_ioport_lock);

            ret = ioports_deny_access(d, fmp, fmp + np - 1);
```
And the consumer (`xen/arch/x86/hvm/io.c:183-249`) looks up `hvm->g2m_ioport_list` via `g2m_portio_find_and_lock()` and executes host `inb/inw/inl(mport)` and `outb/outw/outl(data, mport)` directly without calling `ioports_access_permitted(current->domain, ...)`.

Multiple interacting defects in `arch_do_domctl` cause `d->arch.hvm.g2m_ioport_list` to diverge from `d->arch.ioport_caps`:
1. `XEN_DOMCTL_ioport_permission(allow=0)` (`:255`, which is the only revocation hypercall `libxl_pci.c:2099` executes on PCI detach) removes `[fp, fp + np - 1]` from `d->arch.ioport_caps` without removing or trimming overlapping entries in `d->arch.hvm.g2m_ioport_list`. `xc_deassign_device` does not clear `g2m_ioport_list` either; entries remain until `hvm_domain_destroy()` (`xen/arch/x86/hvm/hvm.c:792`).
2. `XEN_DOMCTL_ioport_mapping(add=1)` (`:728-748`) checks only exact `g2m_ioport->mport == fmp`, allowing overlapping entries (e.g., `fmp` and `fmp + 1`), and `add=0` (`:767-774`) removes only the first entry with exact `g2m_ioport->mport == fmp` before breaking, leaving all other entries covering `[fmp, fmp + np - 1]` intact.
3. In `r44`, `XEN_DOMCTL_ioport_mapping(add=1)` (`:719-751`) checks only `ioports_access_permitted(currd, ...)` and implicitly calls `ioports_permit_access(d, ...)` without checking `ioports_access_permitted(d, ...)`. During `libxl` PCI detach (`tools/libs/light/libxl_pci.c:2099-2180`), dom0 revokes `d`'s `ioport_caps` and calls `xc_deassign_device(d, ...)` before revoking `stubdom`'s `ioport_caps`, so the stub domain can even re-insert a `g2m_ioport` entry and re-grant `d->arch.ioport_caps` after `d` lost the device.
4. On `add=1` when `found == 1` (`:729-752`), `g2m_ioport->gport` and `g2m_ioport->np` are mutated before `ioports_permit_access(d, ...)`; if `ioports_permit_access()` fails, line 752 (`if ( ret && !found && g2m_ioport )`) skips rollback, leaving the updated `g2m_ioport` active. Similarly when `found == 0`, `g2m_ioport_lock` is released at line 749 before `ioports_permit_access()` runs at line 751.

Consequences:
- `shown`: After dom0 detaches a PCI device with an I/O BAR from an HVM domain `d` via `libxl_pci.c:2099` (revoking `ioport_caps` from both `d` and its stub domain) — whenever the stub domain omits `ioport_mapping(add=0)`, creates an offset sub-range entry at `fmp + k`, or dom0 performs a forced detach — `d->arch.hvm.g2m_ioport_list` retains the stale mapping and `g2m_portio_{read,write}` continues executing direct host `in`/`out` hardware I/O to `[mport, mport + np - 1]` until `d` is destroyed.
- `inferred`: If dom0 re-attaches that PCI device to dom0 or another qube while `d` remains running, `d` retains direct hardware I/O port read/write access to a device now owned by dom0 or another qube (cross-domain / host hardware isolation break).
- `shown`: On `found == 1` error in `ioports_permit_access()`, `g2m_ioport_list` is left half-updated with the new `(fgp, np)`.

### Preconditions under Qubes defaults
- `d` is an HVM qube with a PV64 Linux stub domain (`currd`, `currd->target == d`) that has (or previously had) a PCI device with at least one I/O port BAR (`PCI_BAR_IO`) passed through, and that PCI device is later detached while `d` continues running.
- `CONFIG_HVM=y`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_XSM=n` (all Qubes defaults in `xen/.config`).
- What could not be established from source alone: how frequently PCI devices passed through on typical Qubes hardware expose `PCI_BAR_IO` BARs (many modern NVMe/xHCI devices use MMIO-only BARs, whereas legacy/Ethernet/SATA/audio/VGA/Serial PCIe devices still expose I/O BARs) and whether Qubes's normal workflow detaches and reassigns PCI devices from a still-running HVM qube (users can run `qvm-pci detach` on a running HVM qube, handled by `qubes-core-admin/qubes/ext/pci.py:488`).

### Decisive lab observation
Attach a PCI device with an I/O BAR `[fmp, fmp + np - 1]` to a running HVM qube `d` with a PV64 stub domain, map the I/O BAR (either normal QEMU mapping with forced detach / skipped unmap, or an additional mapping at `fmp + 1, np - 1`), then detach the PCI device from `d` (confirming dom0 invoked `xc_domain_ioport_permission(..., 0)` on both `d` and `d-dm`, so `d->arch.ioport_caps` and `stubdom->arch.ioport_caps` no longer contain `[fmp, fmp + np - 1]`). Observe that `in`/`out` instructions from `d` to the mapped guest port still reach the physical host I/O port via `g2m_portio_read`/`g2m_portio_write` (returning real hardware register values rather than `0xff` / unmapped PIO).

### Duplicate search
- Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, 4.23-unstable):
  - `git log -L 686,785:xen/arch/x86/domctl.c` shows three post-4.22 commits:
    - `3845d3854d` (2026-07-22, "x86/domctl: don't imply I/O port permissions from I/O port mapping") fixed defect #3 and #4 (checks `ioports_access_permitted(d, ...)` and no longer calls `ioports_permit_access`/`ioports_deny_access` from `ioport_mapping`).
    - `fa61af950b` (2026-07-22, "x86/HVM: more checking for XEN_DOMCTL_ioport_mapping") and `d86a8d8276` (2026-11-18, off-by-1 fix) rejected overlapping ranges on `add=1` and required exact `(mport, np)` match on `add=0`.
  - **Still unfixed even in 4.23-unstable**: `XEN_DOMCTL_ioport_permission(allow=0)` (`xen/arch/x86/domctl.c:255`) still does NOT remove or trim `d->arch.hvm.g2m_ioport_list`, `g2m_portio_{read,write}` (`xen/arch/x86/hvm/io.c:183-249`) still does NOT check `ioports_access_permitted(current->domain, ...)`, and in 4.23-unstable `fa61af950b` makes `add=0` require exact `(mport, np)` so a stub domain that splits `[fmp, np]` into two non-overlapping halves prevents exact-match removal too. In `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`), all four defects (including the missing `3845d3854d`/`fa61af950b` commits) are present.
- `xsa-history.tsv`: XSA-491 (`7787f8e9396d`, "x86/HVM: add locking to I/O port translation list traversal") added `g2m_ioport_lock` to these lines without fixing capability revocation or overlap handling.
- Tracker grep (`/srv/qubes-lab/tracker`): no advisory or proof mentions `ioport_mapping` or `g2m_ioport`.

### Comparison with r43
`r43` (`xen/arch/x86/domctl.c:222-247, 603-703` and `xen/arch/x86/hvm/io.c:184-250`) has the **exact same code** and all four defects.

### Variants
- `xenidx.py similar r44:xen/arch/x86/domctl.c:arch_do_domctl` -> checked `xen/common/domctl.c:do_domctl` (`XEN_DOMCTL_iomem_permission` at `:399-425` and `XEN_DOMCTL_memory_mapping` at `:427-488`).
- `xenidx.py query --tree r44 "revoke IO port or MMIO permission without removing guest to machine translation mapping"` -> checked top hits:
  - `xen/include/xen/iocap.h:35-49` (`iomem_deny_access`): `XEN_DOMCTL_iomem_permission(allow=0)` similarly revokes `d->iomem_caps` without unmapping MMIO pages already mapped into `d`'s p2m by `XEN_DOMCTL_memory_mapping` (a sibling design pattern in `xen/common/domctl.c`, outside this chunk; note `memory_mapping` already checks `iomem_access_permitted(d, ...)` on `add=1`).
  - `xen/arch/x86/pv/emul-priv-op.c:165-226` (`guest_io_okay`, `admin_io_okay`): PV PIO emulation checks `ioports_access_permitted(currd, ...)` directly on every access (not vulnerable).
  - `xen/arch/x86/hvm/io.c:395-409` (`vpci_mmcfg_deny_access`): `__hwdom_init` only, not runtime revocation.

### Optional features / modes / parameters
- HVM virtualization mode for PCI-passthrough qubes: **on by default** (`qubes-core-admin/qubes/vm/qubesvm.py:261-263` sets `virt_mode = "hvm"` when PCI devices are assigned; `qubes/ext/pci.py:457-460` forbids `pvh` with PCI). Guest cannot change it.
- PV64 Linux stub domain (`linux-stubdom`): **on by default** for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-200`, `qubesvm.py:2512` default `True`). Guest cannot change it.
- `register_g2m_portio_handler(d)`: **always on** for every HVM domain (`xen/arch/x86/hvm/hvm.c:671`). Guest cannot change it.
- `CONFIG_XSM=n`, `CONFIG_HVM=y`, `CONFIG_HAS_PASSTHROUGH=y`: **Qubes defaults** (`qubes-vmm-xen/config`, `r44/xen/.config`). Guest cannot change them.
- Passed-through PCI device having a `PCI_BAR_IO` BAR and being detached while the HVM qube remains running: **hardware- and workflow-dependent** (depends on PCI device BAR types and dom0 running `qvm-pci detach` without shutting down `d`). Guest cannot force detach, though a guest/stubdom can wait for a user-initiated detach.

### Ratings
- `defect: high` — `XEN_DOMCTL_ioport_permission(allow=0)` revokes `ioport_caps` while leaving live host PIO forwarding entries in `g2m_ioport_list`, `g2m_portio_{read,write}` performs raw host `in`/`out` without checking `ioport_caps`, and `ioport_mapping` mishandles overlaps, target permissions, and rollback.
- `trigger under Qubes defaults: medium` — Directly reachable under Qubes defaults for any HVM qube + PV64 stubdom with a PCI device exposing an I/O BAR, but cross-domain impact requires the device to be detached from a still-running HVM qube (and reassigned to dom0 or another qube).

---

## LEAD X44-0005-02 | xen/arch/x86/domctl.c:639 | XEN_DOMCTL_bind_pt_irq lacks d->is_dying check, allowing post-teardown DPCI re-bind leak, NULL deref, and UAF (unpatched XSA-509)

### Path from attacker to the line
1. Compromised PV64 stub domain (`currd`, `currd->target == d`) for an HVM domain `d` with PCI passthrough (`is_iommu_enabled(d) == true`, legacy INTx GSI `irq` permitted to `currd` by `libxl_pci.c:1405, 1655`).
2. Dom0 destroys `d` (`domain_kill(d)` at `xen/common/domain.c:1307`), which sets `d->is_dying = DOMDYING_dying` (`:1320`), runs `domain_relinquish_resources(d)` -> `pci_release_devices(d)` (`xen/arch/x86/domain.c:2483`) -> `arch_pci_clean_pirqs(d)` (`xen/drivers/passthrough/x86/hvm.c:1038`, freeing `hvm_domain_irq(d)->dpci` and unbinding DPCI PIRQs), and transitions `d->is_dying = DOMDYING_dead` (`domain.c:1343`) while `currd->target` still holds a reference keeping `d` in `domlist` (or while `domain_relinquish_resources(d)` is still in memory-relinquish continuations after `case 0:`). Note `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1139-1158`) destroys `stubdom` and `domain` in parallel, and a compromised stubdom can delay its own `libxl__device_pci_destroy_all()` teardown before `xc_domain_pause(stubdom)`.
3. If `d`'s GSI PIRQ was unmapped by `libxl_pci.c:2143`, `currd` can re-map it onto dying `d` via `PHYSDEVOP_map_pirq(d, MAP_PIRQ_TYPE_GSI, ...)` (`xen/arch/x86/physdev.c:112`, `XSM_DM_PRIV`, also lacking `d->is_dying`).
4. `currd` invokes `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_bind_pt_irq`, `domain = d->domain_id`:
   - `do_domctl()` (`xen/common/domctl.c:370` `rcu_lock_domain_by_id`, `:539-542` bypasses both `xsm_domctl` and `domctl_lock`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:615-651`) -> `pt_irq_create_bind(d, bind)` (`xen/arch/x86/domctl.c:639`, defined at `xen/drivers/passthrough/x86/hvm.c:220`).

### Attacker control and defect
Quoted code (`xen/arch/x86/domctl.c:615-651`):
```c
    case XEN_DOMCTL_bind_pt_irq:
    {
        struct xen_domctl_bind_pt_irq *bind = &domctl->u.bind_pt_irq;
        int irq;

        ret = -EINVAL;
        if ( !is_hvm_domain(d) )
            break;

        ret = xsm_bind_pt_irq(XSM_DM_PRIV, d, bind);
        if ( ret )
            break;

        irq = domain_pirq_to_irq(d, bind->machine_irq);
        if ( irq <= 0 )
            ret = -EPERM;

        read_lock(&currd->caps_lock);

        if ( !irq_access_permitted(currd, irq) )
            ret = -EPERM;
        else if ( is_iommu_enabled(d) )
        {
            pcidevs_lock();
            ret = pt_irq_create_bind(d, bind);
            pcidevs_unlock();

            if ( ret < 0 )
                printk(XENLOG_G_ERR "pt_irq_create_bind failed (%ld) for %pd\n",
                       ret, d);
        }
        else
            ret = -ESRCH;

        read_unlock(&currd->caps_lock);
        break;
    }
```
Neither `do_domctl()`, `arch_do_domctl()`, `pt_irq_create_bind()`, nor `pirq_guest_bind()` checks `d->is_dying` in `r44`, and `XEN_DOMCTL_bind_pt_irq` does not acquire `domctl_lock` (`xen/common/domctl.c:539-542`). Furthermore, `is_iommu_enabled(d)` (`xen/include/xen/sched.h:1250`, testing immutable `d->options & XEN_DOMCTL_CDF_iommu`), `d->pirq_tree`, and `d->vcpu[0]` all remain valid while `d` is `DOMDYING_dying` or `DOMDYING_dead` until `complete_domain_destroy(d)` runs after `currd` drops `currd->target`.

Thus `currd` causes `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:245-255, 430-452, 521`) to allocate a new `struct hvm_irq_dpci` (`hvm_domain_irq(d)->dpci`), allocate `digl`/`girq` entries, set `pirq_dpci->dom = d` and `pirq_dpci->flags = HVM_IRQ_DPCI_MAPPED | ...`, and register `d` on the hardware `irq_desc->action->guest[]` via `pirq_guest_bind(d->vcpu[0], info, share)` **after** `arch_pci_clean_pirqs(d)` (`xen/drivers/passthrough/x86/hvm.c:1038`) has already run and will never run again.

When `currd` subsequently exits and drops `currd->target` (`xen/common/domain.c:1529`), `domain_destroy(d)` sets `d->refcnt = DOMAIN_DESTROYED` (`xen/common/domain.c:1552`) and queues `complete_domain_destroy(d)` (`:1561`), which runs `arch_domain_destroy(d)` (`xen/arch/x86/domain.c:960-982`):
- Line 963: `hvm_domain_destroy(d)` executes `XFREE(d->arch.hvm.irq)` (`xen/arch/x86/hvm/hvm.c:790`) without freeing `hvm_domain_irq(d)->dpci`, `girq`, or `digl`, and **before** `free_domain_pirqs(d)` at line 968 unbinds the hardware IRQ.
- Line 968: `free_domain_pirqs(d)` calls `unmap_domain_pirq()` -> `pirq_guest_force_unbind()`, which does not call `pt_pirq_softirq_reset()` or drain pending `dpci_softirq` entries before `complete_domain_destroy(d)` frees `d->pirq_tree` (`domain.c:1534`) and `d` (`domain.c:769`).

Consequences:
- `shown`: Guaranteed permanent Xen heap memory leak (`struct hvm_irq_dpci`, `struct hvm_girq_dpci_mapping`, `struct dev_intx_gsi_link`) on every trigger, because `hvm_domain_destroy()` never frees `d->arch.hvm.irq->dpci`.
- `shown`: If the bound hardware IRQ fires between `hvm_domain_destroy(d)` (`XFREE(d->arch.hvm.irq)` at `xen/arch/x86/domain.c:963`) and `free_domain_pirqs(d)` (`:968`), `do_IRQ_guest()` -> `hvm_do_IRQ_dpci(d, pirq)` -> `domain_get_irq_dpci(d)` (`xen/drivers/passthrough/x86/hvm.c:156`, `return hvm_domain_irq(d)->dpci;`) dereferences `d->arch.hvm.irq == NULL` in hard-IRQ context (immediate Xen hypervisor crash).
- `shown`: If the bound hardware IRQ fires after `domain_destroy(d)` sets `d->refcnt = DOMAIN_DESTROYED` (`domain.c:1552`) and before `hvm_domain_destroy(d)`, `hvm_do_IRQ_dpci()` -> `raise_softirq_for()` (`hvm.c:80`) calls `get_knownalive_domain(d)` (`xen/include/xen/sched.h:739-743`). In Qubes release builds (`CONFIG_DEBUG=n`), its `ASSERT(!(atomic_read(&d->refcnt) & DOMAIN_DESTROYED))` is compiled out, so `d->refcnt` is silently incremented from `DOMAIN_DESTROYED` without blocking `complete_domain_destroy(d)`. `pirq_dpci` is queued on `per_cpu(dpci_list, cpu)`; when `dpci_softirq()` -> `hvm_dirq_assist(d, pirq_dpci)` subsequently runs after `complete_domain_destroy(d)` frees `d->arch.hvm.irq`, `pirq` (containing `pirq_dpci`), and `d`, Xen performs a NULL-pointer dereference (`hvm.c:838`) or use-after-free on `pirq_dpci` and `d` (host crash / memory corruption).
- `inferred`: In `CONFIG_DEBUG=y` builds, `get_knownalive_domain()` triggers an immediate `ASSERT` panic.

### Preconditions under Qubes defaults
- Compromised PV64 stub domain (`currd`, e.g. `sys-net-dm` or `sys-usb-dm`) for an HVM qube `d` with a passed-through PCI device (`is_iommu_enabled(d) == true`) and a permitted legacy INTx GSI (`irq_access_permitted(currd, irq) == true`).
- `d` undergoes destruction (`qvm-shutdown`, `qvm-kill`, or guest-triggered poweroff/crash) while `currd` is still executing (enabled by parallel destruction in `libxl__domain_destroy()` at `libxl_domain.c:1139-1158` and stubdom control over its own pcifront teardown).
- `CONFIG_HVM=y`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_XSM=n`, `CONFIG_DEBUG=n` (all Qubes defaults).
- What could not be established from source alone: exact timing margins of `libxl__domain_destroy()` in Qubes `libvirt`/`libxl` when `d` shuts down vs `stubdom` shutdown, and how reliably an interrupt arrives in the `DOMAIN_DESTROYED`..`free_domain_pirqs` window on a given PCI device (though level-triggered shared INTx lines unmasked by `pirq_guest_bind` fire repeatedly if unacknowledged).

### Decisive lab observation
Destroy an HVM qube `d` with a passed-through PCI device while its stub domain `currd` stays running past `pci_release_devices(d)`, have `currd` invoke `XEN_DOMCTL_bind_pt_irq` on `d` once `d->is_dying != 0` (optionally re-mapping the GSI via `PHYSDEVOP_map_pirq` first), and observe: (1) `XEN_DOMCTL_bind_pt_irq` returns `0` instead of `-ESRCH` on the dying domain, re-allocating `hvm_domain_irq(d)->dpci` (leak observable via Xen heap stats / debug instrumentation), and (2) upon subsequent stubdom exit while the bound hardware IRQ fires, Xen crashes with a NULL dereference in `hvm_do_IRQ_dpci`/`hvm_dirq_assist` or a UAF / `ASSERT` failure in `get_knownalive_domain` / `dpci_softirq`.

### Duplicate search
- Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, 4.23-unstable): **FIXED upstream as XSA-509 / CVE-2026-62437** by commit `328a1461430f` (2026-08-26, "x86/pass-through: disallow pt_irq_create_bind() on dying domains"), which adds `if ( d->is_dying ) { write_unlock(&d->event_lock); return -ESRCH; }` inside `pt_irq_create_bind()` at `xen/drivers/passthrough/x86/hvm.c:236`.
- **Unpatched in Qubes OS trees**: Neither `r44` (`qubes-vmm-xen` `main`, 4.22.0-1) nor `r43` (`qubes-vmm-xen` `release4.3`, 4.19.6-9) carries XSA-509 (`meta/r44/patches.tsv` and `meta/r43/patches.tsv` do not include it, and neither `r44` nor `r43` has `if ( d->is_dying )` in `pt_irq_create_bind()` or `arch_do_domctl()`).
- `xsa-history.tsv`: XSA-509 is not listed on `xen/arch/x86/domctl.c` because the upstream fix patched `xen/drivers/passthrough/x86/hvm.c`. XSA-492 (`e263eeaf71`) removed `domctl_lock` from `XEN_DOMCTL_bind_pt_irq`, widening the race window against `domain_kill(d)`.
- Tracker grep (`/srv/qubes-lab/tracker`): no entry for XSA-509 or post-teardown `bind_pt_irq` on dying domains (Advisory 37 covers `u.pci.device`/`intx` bounds, not `d->is_dying`).

### Comparison with r43
`r43` (`xen/arch/x86/domctl.c:533-569`, `xen/common/domctl.c:558`, `xen/drivers/passthrough/x86/hvm.c:220-265`) has the **exact same unpatched code** (no `d->is_dying` check, no `domctl_lock`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/domctl.c:arch_do_domctl` and `xenidx.py query --tree r44 "bind or map passthrough pirq or device model resource on dying domain without checking is_dying"`:
  - Checked `xen/arch/x86/physdev.c:95-138` (`physdev_map_pirq`, `XSM_DM_PRIV`) and `xen/arch/x86/irq.c:2183-2399, 2977-3083` (`map_domain_pirq`, `allocate_and_map_{gsi,msi}_pirq`): none check `d->is_dying`, enabling a stub domain to re-map PIRQs onto dying `d` (used as a helper step above, and cleaned up only at `free_domain_pirqs` during `arch_domain_destroy`).
  - Checked `xen/arch/x86/domctl.c:653-683` (`XEN_DOMCTL_unbind_pt_irq`): safe on dying `d` because `pt_irq_destroy_bind()` returns `-EINVAL` when `hvm_irq_dpci == NULL` (`hvm.c:624`).
  - Checked `xen/arch/x86/domctl.c:685-785` (`XEN_DOMCTL_ioport_mapping`): `g2m_ioport_list` is freed in `hvm_domain_destroy()` after `domlist_remove(d)` + RCU grace period, so adding entries while `d` is dying does not leak past `hvm_domain_destroy()`.

### Optional features / modes / parameters
- HVM mode + IOMMU (`XEN_DOMCTL_CDF_iommu`): **on by default** for PCI-passthrough qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-263, 1660-1666`). Guest cannot change it.
- PV64 Linux stub domain (`linux-stubdom`): **on by default** for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-200`, `qubesvm.py:2512`). Guest cannot change it.
- `CONFIG_XSM=n`, `CONFIG_DEBUG=n`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HVM=y`: **Qubes defaults** (`qubes-vmm-xen/config`, `r44/xen/.config`). Guest cannot change them.
- Legacy INTx GSI permission on stubdom: **granted by default** by `libxl_pci.c:1397-1413, 1655` whenever a PCI device has a legacy IRQ (`irq > 0` in sysfs). Guest cannot change it.

### Ratings
- `defect: high` — Confirmed upstream Xen security vulnerability (XSA-509 / CVE-2026-62437) causing guaranteed Xen heap leak and hypervisor NULL-dereference / release-build `get_knownalive_domain` UAF crash, currently unpatched in both Qubes `r44` and `r43`.
- `trigger under Qubes defaults: high` — Reached directly from any compromised PCI-passthrough PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) under Qubes defaults whenever its target HVM qube is shut down or destroyed.

---

## LEAD X44-0005-03 | xen/arch/x86/domctl.c:638 | XEN_DOMCTL_bind_pt_irq holds pcidevs_lock across pt_irq_create_bind same-pCPU softirq busy-wait, enabling host deadlock

### Path from attacker to the line
1. Compromised PV64 stub domain (`currd`, `currd->target == d`) for a running HVM qube `d` with a passed-through PCI device and an already-bound active PIRQ (`pirq` -> `irq`, `irq_access_permitted(currd, irq) == true`).
2. `currd` repeatedly invokes `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_bind_pt_irq`, `domain = d->domain_id`, `bind->machine_irq = pirq`:
   - `do_domctl()` (`xen/common/domctl.c:370, 539-542`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:615-651`).
   - Passes `is_hvm_domain(d)` (`:621`), `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (`:624`), `irq_access_permitted(currd, irq)` (`:634`), `is_iommu_enabled(d)` (`:636`).
   - Acquires `read_lock(&currd->caps_lock)` (`:632`) and global `pcidevs_lock()` (`:638`), then calls `pt_irq_create_bind(d, bind)` (`:639`, defined at `xen/drivers/passthrough/x86/hvm.c:220-278`) with local IRQs enabled.

### Attacker control and defect
Quoted code (`xen/arch/x86/domctl.c:632-649`):
```c
        read_lock(&currd->caps_lock);

        if ( !irq_access_permitted(currd, irq) )
            ret = -EPERM;
        else if ( is_iommu_enabled(d) )
        {
            pcidevs_lock();
            ret = pt_irq_create_bind(d, bind);
            pcidevs_unlock();

            if ( ret < 0 )
                printk(XENLOG_G_ERR "pt_irq_create_bind failed (%ld) for %pd\n",
                       ret, d);
        }
        else
            ret = -ESRCH;

        read_unlock(&currd->caps_lock);
```
Quoted callee (`xen/drivers/passthrough/x86/hvm.c:231-278`):
```c
 restart:
    write_lock(&d->event_lock);
    ...
    if ( pt_pirq_softirq_active(pirq_dpci) )
    {
        write_unlock(&d->event_lock);
        cpu_relax();
        goto restart;
    }
```
And interrupt return to Xen ring 0 (`xen/arch/x86/x86_64/entry.S:701-704`, `xen/include/asm-generic/hardirq.h:18`):
```asm
ret_from_intr:
        GET_CURRENT(bx)
        testb $3, UREGS_cs(%rsp)
        jz    restore_all_xen
```
When the bound hardware PCI interrupt fires on the **same pCPU `C`** on which `currd` is executing `XEN_DOMCTL_bind_pt_irq` (local IRQs remain enabled across `read_lock(&currd->caps_lock)`, `pcidevs_lock()`, and `write_lock(&d->event_lock)`):
1. `common_interrupt` -> `do_IRQ()` -> `do_IRQ_guest()` -> `hvm_do_IRQ_dpci()` -> `raise_softirq_for(pirq_dpci)` (`xen/drivers/passthrough/x86/hvm.c:73-87`) sets `STATE_SCHED` in `pirq_dpci->state`, appends `pirq_dpci` to `this_cpu(dpci_list)` (pCPU `C`'s private per-CPU list), and marks `HVM_DPCI_SOFTIRQ` pending on pCPU `C`.
2. `irq_exit()` only decrements `__local_irq_count`, and `ret_from_intr` sees ring-0 `CS` and jumps straight to `restore_all_xen` -> `iretq` **without running softirqs**.
3. pCPU `C` reaches `pt_irq_create_bind()` line 273, sees `pt_pirq_softirq_active(pirq_dpci) == true` (`STATE_SCHED` set), drops `d->event_lock`, executes `cpu_relax()` (which does NOT run softirqs), and jumps to `restart:` forever.
4. No other pCPU can drain pCPU `C`'s `per_cpu(dpci_list, C)`. The only other function that clears `STATE_SCHED` is `pt_pirq_softirq_reset()` inside `pt_irq_destroy_bind()`, which requires `pcidevs_lock()` (held by the livelocked pCPU `C` at `domctl.c:638`) and is not invoked unless `currd` or dom0 unbinds it. `arch_do_domctl()` has no `-ERESTART` hypercall continuation path to drop `pcidevs_lock()` / `currd->caps_lock` and exit to `do_softirq()`.

Consequences:
- `shown`: Permanent livelock of pCPU `C` while holding global `pcidevs_lock()` (`domctl.c:638`) and `read_lock(&currd->caps_lock)` (`domctl.c:632`). Any other CPU attempting a PCI operation or domain teardown (`pci_release_devices()` / `free_domain_pirqs()`) blocks forever on `pcidevs_lock()`.
- `inferred`: Triggers the Xen NMI watchdog panic (if enabled) or permanently hangs the host / prevents any further PCI or domain-destruction operations.

### Preconditions under Qubes defaults
- Compromised PV64 stub domain (`currd`, e.g. `sys-net-dm` or `sys-usb-dm`) for an HVM qube `d` with a passed-through PCI device whose IRQ is active and can be delivered to a pCPU where `currd` runs.
- `opt_noirqbalance` defaults to `false` (`xen/arch/x86/irq.c:36`), routing the IRQ to `d->vcpu[0]->processor`, while `currd` is scheduled across host pCPUs including `d->vcpu[0]->processor`.
- `CONFIG_HVM=y`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_XSM=n` (Qubes defaults).
- What could not be established from source alone: exact interrupt rate needed on specific hardware to hit the window between hypercall entry and `hvm.c:273` on the same pCPU (an attacker stubdom can loop `XEN_DOMCTL_bind_pt_irq` continuously while driving traffic/activity on the PCI device; note also repeated `PT_IRQ_TYPE_PCI` calls allocate unbounded `digl`/`girq` entries in `hvm.c:430-452`).

### Decisive lab observation
On an HVM qube `d` with an active passed-through PCI device generating interrupts (e.g., network/USB traffic) and `currd` (`d-dm`) invoking `XEN_DOMCTL_bind_pt_irq` repeatedly on the same `machine_irq` (on the same pCPU receiving the PCI IRQ), observe a pCPU hanging indefinitely inside `pt_irq_create_bind()` -> `restart` loop while holding `pcidevs_lock()` (visible via Xen debug key `0` / stack dump or NMI watchdog crash).

### Duplicate search
- Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, 4.23-unstable): **Still unfixed**. Commit `d70db94288` (2026-10-29) changed `pcidevs_lock()` at `xen/arch/x86/domctl.c:638` to `read_lock(&d->pci_lock)`, which reduces global `pcidevs_lock` contention but leaves the exact same unrecoverable same-pCPU `pt_pirq_softirq_active()` / `cpu_relax(); goto restart;` livelock at `xen/drivers/passthrough/x86/hvm.c:281-285` while holding `read_lock(&currd->caps_lock)` and `read_lock(&d->pci_lock)`.
- `xsa-history.tsv`: Not fixed by any listed XSA.
- Tracker grep (`/srv/qubes-lab/tracker`): No advisory or proof covers the `pt_pirq_softirq_active` same-pCPU livelock.

### Comparison with r43
`r43` (`xen/arch/x86/domctl.c:556-560`, `xen/drivers/passthrough/x86/hvm.c:273-278`) has the **exact same code** (holding global `pcidevs_lock()` across the `cpu_relax(); goto restart;` loop).

### Variants
- `xenidx.py similar r44:xen/arch/x86/domctl.c:arch_do_domctl` and `xenidx.py query --tree r44 "busy wait loop with cpu_relax waiting for softirq completion while holding lock"`:
  - Checked `xen/drivers/passthrough/x86/hvm.c:1035` (`pci_clean_dpci_irq`): properly returns `-ERESTART` when `pt_pirq_softirq_active(pirq_dpci)` is true instead of spinning with `cpu_relax()` — confirming `-ERESTART` continuation is the intended pattern.
  - Checked `xen/arch/x86/irq.c:1719-1730` (`pirq_guest_bind`): contains a similar `spin_unlock_irq(&desc->lock); cpu_relax(); goto retry;` loop waiting for `action->nr_guests == 0` (`ACKTYPE_EOI` release) without running softirqs (worth checking separately in the `irq.c` chunk).
  - Checked `xen/drivers/passthrough/x86/hvm.c:1072-1113` (`dpci_softirq`): re-queues on `STATE_RUN`, runs only in softirq context.

### Optional features / modes / parameters
- HVM mode + IOMMU + PV64 stub domain (`linux-stubdom`): **on by default** for PCI-passthrough qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-263, 2512`; `templates/libvirt/xen.xml:195-200`). Guest cannot change them.
- `opt_noirqbalance`: defaults to `false` (`xen/arch/x86/irq.c:36`); whether `false` or `true`, a stubdom vCPU is not pinned away from the IRQ's target pCPU under Qubes defaults (`unknown` if a user manually pins vCPUs). Guest cannot change it.
- `CONFIG_XSM=n`, `CONFIG_HVM=y`, `CONFIG_HAS_PASSTHROUGH=y`: **Qubes defaults** (`qubes-vmm-xen/config`). Guest cannot change them.

### Ratings
- `defect: high` — Unrecoverable same-pCPU softirq self-deadlock while holding global `pcidevs_lock()` (and `currd->caps_lock`), causing host hang / NMI watchdog panic.
- `trigger under Qubes defaults: high` — Any compromised PCI-passthrough PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) can repeatedly invoke `XEN_DOMCTL_bind_pt_irq` on its active PCI IRQ until an interrupt arrives on the calling pCPU; no non-default feature is required.

---

## LEAD X44-0005-04 | xen/arch/x86/domctl.c:302 | XEN_DOMCTL_gsi_permission calls gsi_2_irq before xsm_irq_permission, leaking host IO-APIC topology and spamming un-rate-limited KERN_ERR

### Path from attacker to the line
1. **Any unprivileged domain** (HVM qube, PVH qube, PV64 stub domain, or driver domain) invokes `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_gsi_permission`, `domain = 0` (dom0 always exists), `flags = 0`, and arbitrary `uint32_t gsi`:
   - `do_domctl()` (`xen/common/domctl.c:370` locks dom0, `:538, 542` dispatches directly to `arch_do_domctl()` **before** `xsm_domctl()`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:291-312`).
   - Line 299 validates `flags`, then line 302 invokes `gsi_2_irq(gsi)` (`xen/arch/x86/io_apic.c:997-1014`) -> `mp_find_ioapic(gsi)` (`xen/arch/x86/mpparse.c:851-865`) and `apic_pin_2_gsi_irq(ioapic, pin)` (`xen/arch/x86/io_apic.c:2182-2193`) **before** `xsm_irq_permission(XSM_PRIV, d, irq, flags)` at line 309.

### Attacker control and defect
Quoted code (`xen/arch/x86/domctl.c:291-312`):
```c
    case XEN_DOMCTL_gsi_permission:
    {
        int irq;
        unsigned int gsi = domctl->u.gsi_permission.gsi;
        uint32_t flags = domctl->u.gsi_permission.flags;

        /* Check only valid bits are set */
        ret = -EINVAL;
        if ( flags & ~XEN_DOMCTL_GSI_ACTION_MASK )
            break;

        irq = gsi_2_irq(gsi);
        if ( irq <= 0 )
        {
            ret = irq ?: -EACCES;
            break;
        }

        ret = xsm_irq_permission(XSM_PRIV, d, irq, flags);
        if ( ret )
            break;
```
Quoted callees (`xen/arch/x86/io_apic.c:997-1014` and `xen/arch/x86/mpparse.c:851-865`):
```c
int gsi_2_irq(unsigned int gsi)
{
    int ioapic, irq;
    unsigned int pin;

    if ( gsi > highest_gsi() )
        return -ERANGE;

    ioapic = mp_find_ioapic(gsi);
    if ( ioapic < 0 )
        return -EINVAL;

    pin = gsi - io_apic_gsi_base(ioapic);

    irq = apic_pin_2_gsi_irq(ioapic, pin);

    return irq ?: -EINVAL;
}
```
```c
int mp_find_ioapic(unsigned int gsi)
{
    ...
    printk(KERN_ERR "ERROR: Unable to locate IOAPIC for GSI %u\n", gsi);

    return -1;
}
```
The attacker controls `gsi` (`0..0xffffffff`) and `flags`. Because `gsi_2_irq(gsi)` runs before `xsm_irq_permission(XSM_PRIV, ...)`:
- For `gsi > highest_gsi()`, Xen returns `-ERANGE`.
- For `gsi <= highest_gsi()` where no IO-APIC covers `gsi` (a GSI hole between IO-APICs) or `apic_pin_2_gsi_irq` returns `0`, Xen returns `-EINVAL` — and for GSI holes, `mp_find_ioapic()` emits an **un-rate-limited** `printk(KERN_ERR "ERROR: Unable to locate IOAPIC for GSI %u\n", gsi)` (using `KERN_ERR`, not `XENLOG_G_ERR`).
- For every `gsi` mapped to a positive host IRQ, execution reaches line 309 (`xsm_irq_permission`) and returns `-EPERM`.

Consequences:
- `shown`: Any unprivileged guest (HVM or PVH AppVM with zero privileges) can enumerate the physical host's exact `highest_gsi()` and every IO-APIC GSI range / unmapped GSI pin (`-ERANGE` vs `-EINVAL` vs `-EPERM` oracle, plus domid existence oracle via `-EPERM` vs `-EINVAL`/`-ERANGE`).
- `shown`: On any host with a gap between IO-APIC GSI ranges below `highest_gsi()` (multi-IO-APIC systems with non-contiguous ACPI MADT `gsi_base`), any unprivileged guest can emit un-rate-limited `KERN_ERR` messages into Xen's console ring buffer and serial console at hypercall rate.
- `inferred`: On systems with serial console enabled, un-rate-limited `printk(KERN_ERR)` from an untrusted AppVM can degrade host responsiveness and flood/overwrite Xen's diagnostic dmesg ring.

### Preconditions under Qubes defaults
- Any unprivileged HVM, PVH, PV64 stub domain, or driver domain. No PCI passthrough or stubdom privilege is required.
- `CONFIG_XSM=n` (Qubes default); note even with XSM/Flask, `gsi_2_irq(gsi)` runs before `xsm_irq_permission()`.
- Topology leak works on every x86 Qubes host unconditionally; the un-rate-limited `KERN_ERR` console spam requires a physical host whose ACPI MADT IO-APIC entries have at least one GSI gap below `highest_gsi()` (cannot be established from source which specific hardware platforms have GSI gaps).

### Decisive lab observation
From an unprivileged PVH AppVM (no PCI devices, no stubdom), call `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_gsi_permission`, `domain = 0`, `flags = 0`, sweeping `gsi = 0..256`. Observe distinct return codes `-EPERM` (mapped GSIs), `-EINVAL` (GSI 0 / unmapped pins / GSI holes), and `-ERANGE` (starting at `highest_gsi() + 1`), matching dom0's host IO-APIC layout; on a host with a GSI gap below `highest_gsi()`, observe un-rate-limited `ERROR: Unable to locate IOAPIC for GSI <N>` lines flooding `xl dmesg`.

### Duplicate search
- Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, 4.23-unstable): **Still unfixed**. `git log -L 291,325:xen/arch/x86/domctl.c` shows XSA-492 commit `6b71151cd84c` (2026-06-04) moved `XEN_DOMCTL_gsi_permission` ahead of `xsm_domctl()`, placing `gsi_2_irq(gsi)` before `xsm_irq_permission(XSM_PRIV, ...)`; only `8eb26a701b` (bool conversion) touched it since.
- `xsa-history.tsv`: Introduced by XSA-492 (`6b71151cd84c`).
- Tracker grep (`/srv/qubes-lab/tracker`): No advisory or proof mentions `gsi_permission` or `gsi_2_irq`.

### Comparison with r43
`r43` (Xen 4.19.6-9) does **not** have `XEN_DOMCTL_gsi_permission` in `xen/arch/x86/domctl.c` at all (`grep` found zero occurrences in `r43/xen/`). This defect was introduced after 4.19 (when `XEN_DOMCTL_gsi_permission` was added in `d6e9a2aab3` and then moved before `xsm_domctl()` in XSA-492 `6b71151cd84c`), so it affects `r44` (Xen 4.22.0-1) and `4.23-unstable`, not `r43`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/domctl.c:arch_do_domctl` and `xenidx.py query --tree r44 "validate domain type or lookup irq or gsi before xsm permission check in domctl"`:
  - Checked `XEN_DOMCTL_irq_permission` (`xen/arch/x86/domctl.c:261-277`): calls `domain_pirq_to_irq(currd, pirq)` before `xsm_irq_permission`, reading only `currd`'s own `pirq_tree` (no host IO-APIC leak or `KERN_ERR` printk; covered for domid-existence oracle in `X44-0005-05`).
  - Checked `XEN_DOMCTL_get_device_group` (`xen/common/domctl.c:531` -> `xen/drivers/passthrough/iommu.c:634`): checks `is_iommu_enabled(d)` (`-EOPNOTSUPP`) before `xsm_get_device_group(XSM_PRIV, ...)` at `xen/drivers/passthrough/pci.c:1776` (leaks per-domain IOMMU status across domains, outside this chunk).

### Optional features / modes / parameters
- None beyond standard x86 Qubes OS 4.4 (`r44`, Xen 4.22.0-1) defaults (`CONFIG_XSM=n` in `qubes-vmm-xen/config`). Guest cannot change it.
- Un-rate-limited `KERN_ERR` spam additionally requires a host with a GSI gap `< highest_gsi()` (hardware/ACPI MADT property, `unknown` prevalence across Qubes laptops/desktops; common on multi-IO-APIC servers/workstations).

### Ratings
- `defect: medium` — Executes host IO-APIC lookup and un-rate-limited `KERN_ERR` console logging before the `XSM_PRIV` authorization check.
- `trigger under Qubes defaults: high` — Reachable by every unprivileged PVH/HVM AppVM on Qubes 4.4 (`r44`) with zero special preconditions for the topology oracle (and `medium` for console spam, conditional on a host GSI gap).

---

## LEAD X44-0005-05 | xen/arch/x86/domctl.c:696 | Pre-XSM domain-type, range, and pirq_tree checks across six arch_do_domctl sub-ops leak live domids and PV vs HVM/PVH domain types

### Path from attacker to the line
1. **Any unprivileged domain** (HVM qube, PVH qube, PV64 stub domain, or driver domain) invokes `__HYPERVISOR_domctl` with arbitrary `op->domain` (`0..DOMID_FIRST_RESERVED - 1`) and `op->cmd` set to any of six sub-ops dispatched before `xsm_domctl()` at `xen/common/domctl.c:535-542`:
   - `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:685-714`)
   - `XEN_DOMCTL_bind_pt_irq` (`xen/arch/x86/domctl.c:615-626`)
   - `XEN_DOMCTL_unbind_pt_irq` (`xen/arch/x86/domctl.c:653-664`)
   - `XEN_DOMCTL_ioport_permission` (`xen/arch/x86/domctl.c:234-246`)
   - `XEN_DOMCTL_irq_permission` (`xen/arch/x86/domctl.c:261-276`)
   - `XEN_DOMCTL_gsi_permission` (`xen/arch/x86/domctl.c:291-311`)
2. `do_domctl()` (`xen/common/domctl.c:370-372`) looks up `d = rcu_lock_domain_by_id(op->domain)` and explicitly masks missing domains as `-EPERM` for non-control domains (`return is_control_domain(current->domain) ? -ESRCH : -EPERM;`), then calls `arch_do_domctl()` at line 542 without running `xsm_domctl()`.

### Attacker control and defect
Quoted code (`xen/common/domctl.c:370-373` and `xen/arch/x86/domctl.c:653-664, 685-714`):
```c
    default:
        d = rcu_lock_domain_by_id(op->domain);
        if ( !d )
            return is_control_domain(current->domain) ? -ESRCH : -EPERM;
        break;
```
```c
    case XEN_DOMCTL_unbind_pt_irq:
    {
        struct xen_domctl_bind_pt_irq *bind = &domctl->u.bind_pt_irq;
        int irq = domain_pirq_to_irq(d, bind->machine_irq);

        ret = -EINVAL;
        if ( !is_hvm_domain(d) )
            break;

        ret = xsm_unbind_pt_irq(XSM_DM_PRIV, d, bind);
        if ( ret )
            break;
```
```c
    case XEN_DOMCTL_ioport_mapping:
    {
        ...
        ret = -EOPNOTSUPP;
        if ( !is_hvm_domain(d) )
        {
            printk(XENLOG_G_ERR "ioport_map against non-HVM domain\n");
            break;
        }

        ret = -EINVAL;
        if ( ((fgp | fmp | (np - 1)) >= MAX_IOPORTS) ||
            ((fgp + np) > MAX_IOPORTS) || ((fmp + np) > MAX_IOPORTS) )
        {
            ...
            break;
        }

        ret = xsm_ioport_mapping(XSM_DM_PRIV, d, fmp, fmp + np - 1, add);
```
Calling `XEN_DOMCTL_ioport_mapping` with `nr_ports = 0` and sweeping `op->domain` from `0` to `32751` yields three distinct error codes before `xsm_ioport_mapping()` ever runs:
- `-EPERM`: `op->domain` does not exist (`xen/common/domctl.c:372`).
- `-EOPNOTSUPP`: `op->domain` exists and is a PV domain (dom0 or a PV64 stub domain `*-dm`, `domctl.c:695-700`).
- `-EINVAL`: `op->domain` exists and is an HVM or PVH domain (AppVM, sys-net, sys-usb, etc., `domctl.c:702-710`).

Similarly, `ioport_permission` (`:241`, `np = 0` -> `-EINVAL`), `irq_permission` (`:267`, `pirq >= currd->nr_pirqs` -> `-EINVAL`), `gsi_permission` (`:299`, invalid `flags` -> `-EINVAL`), `bind_pt_irq` (`:621`, PV -> `-EINVAL`), and `unbind_pt_irq` (`:659`, PV -> `-EINVAL`) all return non-`-EPERM` errors before their `xsm_*` checks, completely bypassing the `-EPERM` domain-existence hiding at `xen/common/domctl.c:372`. In addition, `XEN_DOMCTL_unbind_pt_irq` (`:656`) executes `domain_pirq_to_irq(d, bind->machine_irq)` (a radix-tree walk into another domain `d->pirq_tree`) before checking either `is_hvm_domain(d)` or `xsm_unbind_pt_irq()`.

Consequences:
- `shown`: Any unprivileged qube can enumerate the exact set of currently running domain IDs on the Qubes OS host, distinguish PV domains (dom0 and every PV64 stub domain) from HVM/PVH qubes, and track qube start/stop activity over time.
- `shown`: Any unprivileged qube can force a `radix_tree_lookup(&d->pirq_tree, bind->machine_irq)` on an arbitrary victim domain `d` (including dom0) before XSM authorization via `XEN_DOMCTL_unbind_pt_irq` (`:656`).

### Preconditions under Qubes defaults
- Any unprivileged HVM, PVH, PV64 stub domain, or driver domain. Zero special privileges or features required.
- `CONFIG_XSM=n` (Qubes default); also applies identically with XSM/Flask because all these checks precede `xsm_*`.
- Nothing unestablished for the return-code oracle; cache-timing exploitability of the pre-XSM `d->pirq_tree` lookup at `:656` was not evaluated.

### Decisive lab observation
From an unprivileged PVH AppVM, invoke `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_ioport_mapping`, `nr_ports = 0`, sweeping `domain = 0..64`. Observe `-EOPNOTSUPP` on dom0 (`0`) and every running `*-dm` stub domain, `-EINVAL` on every running PVH/HVM qube, and `-EPERM` on every unused domain ID, exactly matching `xl list` in dom0.

### Duplicate search
- Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, 4.23-unstable): **Still unfixed** (identical pre-XSM checks at lines `241, 267, 299, 622, 657-660, 697-711`).
- `xsa-history.tsv`: Introduced by XSA-492 (`9f54e10bf3`, `6b71151cd8`, `e263eeaf71`, `9ac94138a5`), which moved these sub-ops ahead of `xsm_domctl()` without checking XSM before domain-type/parameter validation.
- Tracker grep (`/srv/qubes-lab/tracker`): No advisory or proof covers the `arch_do_domctl` pre-XSM domid/type oracle or `unbind_pt_irq` pre-XSM `d->pirq_tree` lookup.

### Comparison with r43
`r43` (`xen/common/domctl.c:372`) already returns raw `-ESRCH` (not `-EPERM`) when `op->domain` does not exist; however, `r43` (`xen/arch/x86/domctl.c:538-544, 574-582, 613-632`) has the **exact same pre-XSM PV-vs-HVM type oracle** (`-EOPNOTSUPP` / `-EINVAL` vs `-EPERM`) and the **exact same pre-XSM `domain_pirq_to_irq(d, bind->machine_irq)` lookup** in `unbind_pt_irq` (`r43/xen/arch/x86/domctl.c:574`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/domctl.c:arch_do_domctl` and `xenidx.py query --tree r44 "validate domain type or lookup irq or gsi before xsm permission check in domctl"`:
  - Checked `xen/common/domctl.c:406-409` (`XEN_DOMCTL_iomem_permission`), `:436-441` (`XEN_DOMCTL_memory_mapping`), and `:492-524` (`XEN_DOMCTL_set_target`): all three perform pre-XSM validation (and `set_target` checks `!is_hvm_domain(e)` -> `-EOPNOTSUPP` and `d == e` -> `-EINVAL` before `xsm_set_target`), yielding the same cross-domain domid-existence and PV-vs-HVM oracle in `xen/common/domctl.c`.
  - Checked `xen/common/domctl.c:531` -> `xen/drivers/passthrough/iommu.c:634` (`XEN_DOMCTL_get_device_group`): checks `is_iommu_enabled(d)` (`-EOPNOTSUPP`) before `xsm_get_device_group(XSM_PRIV, ...)` at `xen/drivers/passthrough/pci.c:1776`, leaking whether any domain `d` has IOMMU / PCI passthrough enabled.
  - Checked `xen/arch/x86/domctl.c:326-336` (`XEN_DOMCTL_getpageframeinfo3`): calls `xsm_domctl(XSM_PRIV, d, domctl)` first (not vulnerable).

### Optional features / modes / parameters
- None: unconditionally reachable in default Qubes OS 4.4 (`r44`) and 4.3 (`r43`) builds (`CONFIG_XSM=n`). Guest cannot change it.

### Ratings
- `defect: low` — Cross-domain metadata / existence-and-type information leak bypassing `xen/common/domctl.c:372`'s `-EPERM` masking, plus pre-XSM `d->pirq_tree` lookup; low severity under Qubes's threat model (information leak of co-resident qube count/IDs/types, no memory corruption or privilege escalation).
- `trigger under Qubes defaults: high` — Trivially triggerable by every unprivileged qube under Qubes OS defaults with a single hypercall loop.
