# Findings — Chunk X44-0154 (`xen/drivers/passthrough/amd/iommu_init.c:1-1500`, tree `r44`)

## LEAD X44-0154-01 | xen/drivers/passthrough/amd/iommu_init.c:558 | Driver-domain DMA fault storm causes un-ratelimited logging, O(ivrs_bdf_entries) spinlocked scans, and softirq tasklet livelock

### Path from attacker to line
1. A driver domain (e.g., `sys-net` or `sys-usb`) programs a passed-through PCI device to issue DMA requests to unmapped guest physical addresses (causing `IOMMU_EVENT_IO_PAGE_FAULT`), or a compromised PCIe device issues unsupported requests such as translated/PRI requests when `DTE.I`/`DTE.PPR` is clear (causing `IOMMU_EVENT_INVALID_DEV_REQUEST`).
2. AMD-Vi hardware appends 16-byte entries to the Event Log ring and raises its Event Log MSI / x2APIC interrupt (`IOMMU_STATUS_EVENT_LOG_INT`).
3. `do_IRQ()` invokes `iommu_interrupt_handler()` (`xen/drivers/passthrough/amd/iommu_init.c:713-732`), which clears `event_int_en`/`ppr_int_en` and calls `tasklet_schedule(&amd_iommu_irq_tasklet)` (`iommu_init.c:731`).
4. `__do_softirq()` (`xen/common/softirq.c:36-54`) runs `tasklet_softirq_action()` (`xen/common/tasklet.c:138-151`) -> `do_tasklet_work()` (`xen/common/tasklet.c:78-104`) -> `do_amd_iommu_irq()` (`xen/drivers/passthrough/amd/iommu_init.c:688-709`).
5. `do_amd_iommu_irq()` calls `iommu_check_event_log()` (`iommu_init.c:704` -> `:586-628`), which calls `iommu_read_log()` (`iommu_init.c:595` -> `:288-355`), which acquires `spin_lock(&log->lock)` (`iommu_init.c:298`) and invokes `parse_event_log_entry()` (`iommu_init.c:338` -> `:526-584`) for each queued event entry.
6. After `pci_check_disable_device()` (`xen/drivers/passthrough/pci.c:1181-1207`, called from `iommu_init.c:578`) clears `PCI_COMMAND_MASTER` after 10 faults in 10 ms, the driver domain writes `PCI_COMMAND` with `PCI_COMMAND_MASTER = 0` then `PCI_COMMAND_MASTER = 1` through dom0 `xen-pciback` (`drivers/xen/xen-pciback/conf_space_header.c:84-90`), which calls `pci_clear_master()` and `pci_set_master()` even in non-permissive mode, restarting the fault stream.

### What the attacker controls and what goes wrong
The driver domain controls the DMA fault rate, faulting IOVA (`addr`), access flags, and `PCI_COMMAND_MASTER` state of its passed-through PCI device(s) (and a compromised PCIe endpoint controls whether non-`IO_PAGE_FAULT` events such as `INVALID_DEV_REQUEST` are generated).

Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:550-628, 711`):
```c
    if ( code == IOMMU_EVENT_IO_PAGE_FAULT )
    {
        unsigned int bdf;
        unsigned int device_id = MASK_EXTR(entry[0], IOMMU_EVENT_DEVICE_ID_MASK);
        unsigned int domain_id = MASK_EXTR(entry[1], IOMMU_EVENT_DOMAIN_ID_MASK);
        unsigned int flags = MASK_EXTR(entry[1], IOMMU_EVENT_FLAGS_MASK);
        uint64_t addr = *(uint64_t *)(entry + 2);

        printk(XENLOG_ERR "AMD-Vi: %s: %pp d%u addr %016"PRIx64
               " flags %#x%s%s%s%s%s%s%s%s%s%s\n", ...);

        if ( iommu_verbose )
            amd_iommu_print_entries(iommu, device_id, daddr_to_dfn(addr));

        for ( bdf = 0; bdf < ivrs_bdf_entries; bdf++ )
            if ( get_dma_requestor_id(iommu->sbdf.seg, bdf) == device_id )
                pci_check_disable_device(iommu->sbdf.seg, PCI_BUS(bdf),
                                         PCI_DEVFN(bdf));
    }
    else
        printk(XENLOG_ERR "%s %08x %08x %08x %08x\n",
               code_str, entry[0], entry[1], entry[2], entry[3]);
```
```c
    /* iommu_check_event_log(), lines 600-626 */
    entry = readl(iommu->mmio_base + IOMMU_STATUS_MMIO_OFFSET);
    if ( entry & IOMMU_STATUS_EVENT_LOG_OVERFLOW )
        iommu_reset_log(iommu, &iommu->event_log, set_iommu_event_log_control);
    else
    {
        if ( !iommu->ctrl.event_int_en )
        {
            iommu->ctrl.event_int_en = true;
            writeq(iommu->ctrl.raw,
                   iommu->mmio_base + IOMMU_CONTROL_MMIO_OFFSET);
            tasklet_schedule(&amd_iommu_irq_tasklet);
        }
    }

    entry = readl(iommu->mmio_base + IOMMU_STATUS_MMIO_OFFSET);
    if ( entry & IOMMU_STATUS_EVENT_LOG_INT )
        tasklet_schedule(&amd_iommu_irq_tasklet);
```
```c
static DECLARE_SOFTIRQ_TASKLET(amd_iommu_irq_tasklet, do_amd_iommu_irq, NULL);
```

Consequences:
- **Un-ratelimited `XENLOG_ERR` console flooding (`shown`)**: `parse_event_log_entry()` uses `XENLOG_ERR` (`"<0>"`, `xen/include/xen/config.h:55`) rather than `XENLOG_G_ERR` or `XENLOG_G_WARNING` (contrast Intel VT-d `vtd/iommu.c:971-994`, which uses `XENLOG_G_WARNING`). Under Xen defaults (`xenlog_lower_thresh = XENLOG_LOWER_THRESHOLD = 3`, `xen/drivers/char/console.c:153, 907-909`), `XENLOG_ERR` is never rate-limited. Every event log entry acquires `console_lock` with interrupts disabled (`console.c:1013-1014`) and overwrites the Xen console ring (and blocks on serial/VGA if enabled).
- **Unpreempted `O(ivrs_bdf_entries)` per-fault scan under `log->lock` (`shown`)**: For every `IO_PAGE_FAULT` entry (up to 511 entries per `iommu_read_log()` invocation), lines 576-579 loop `bdf` from `0` to `ivrs_bdf_entries - 1` (up to `65536` on systems with high PCI buses), calling `get_dma_requestor_id(iommu->sbdf.seg, bdf)` (`pci_amd_iommu.c:74-85`) on every iteration, which performs a `radix_tree_lookup(&ivrs_maps, seg)` via `get_ivrs_mappings()` (`iommu_init.c:1151-1154`). Up to `511 * 65536` (~33.5 million) radix-tree lookups execute in a single `spin_lock(&log->lock)` critical section without preemption.
- **Fault-throttling bypass (`shown`)**: `pci_check_disable_device()` is only called inside `if ( code == IOMMU_EVENT_IO_PAGE_FAULT )` (line 550); non-page-fault events (`INVALID_DEV_REQUEST`, code 8) never invoke it. Even for `IO_PAGE_FAULT`, `pci_check_disable_device()` (`pci.c:1205-1206`) only clears `PCI_COMMAND_MASTER` without revoking config writes, and `xen-pciback`'s `command_write()` (`conf_space_header.c:84-90`) unconditionally allows toggling `PCI_COMMAND_MASTER` back on in non-permissive mode.
- **Softirq tasklet livelock / pCPU starvation (`shown` mechanism, `inferred` sustained starvation rate)**: `amd_iommu_irq_tasklet` is a `DECLARE_SOFTIRQ_TASKLET` (`iommu_init.c:711`) running inside `__do_softirq()` (`xen/common/softirq.c:36-54`). Whenever faults arrive while draining a batch, `iommu_check_event_log()` calls `tasklet_schedule(&amd_iommu_irq_tasklet)` (lines 615, 625) while `t->is_running == 1`; `do_tasklet_work()` (`xen/common/tasklet.c:99-103`) immediately re-enqueues it and raises `TASKLET_SOFTIRQ`, preventing `__do_softirq()` from exiting to return to guest or dom0 vCPUs on that pCPU.
- **Non-default `iommu_verbose` unlocked page-table walk (`shown` unlocked call, `inferred` UAF race)**: If `iommu=verbose` is set (off by default in Qubes), line 574 calls `amd_iommu_print_entries()` (`iommu_map.c:552-594`) holding only `log->lock`, without `iommu->lock`, `pcidevs_lock`, or `d->arch.paging.lock`, racing with concurrent device teardown or IOMMU page-table unmaps.

### Preconditions under Qubes defaults
- Host with AMD-Vi IOMMU enabled (standard on AMD Qubes OS hosts).
- Attacker has code execution in a driver domain (`sys-net` or `sys-usb`, HVM with PV64 stubdom under Qubes defaults) with at least one passed-through PCI device; `CONFIG_XSM` is off.
- Qubes default Xen command line has `console=none` (`qubes-anaconda/qubesos.conf:56`), so slow serial console I/O is absent by default (console ring churn and `console_lock` contention still occur).
- Could not establish without a live AMD host test: the exact achievable fault rate through `xen-pciback` `PCI_COMMAND_MASTER` re-enabling vs `ivrs_bdf_entries` scan duration needed to keep `IOMMU_STATUS_EVENT_LOG_INT` continuously asserted and trigger an NMI watchdog timeout or full pCPU lockup under `console=none`.

### Decisive observation for a lab test
On an AMD Qubes OS host with a passthrough PCI device in a test driver domain:
1. Trigger repeated DMA transactions to an unmapped GPA while toggling `PCI_COMMAND_MASTER` off and on through `xen-pciback` when disabled.
2. Observe in `xl dmesg` whether `AMD-Vi: IO_PAGE_FAULT:` floods the Xen ring buffer without any rate-limiting suppression (unlike VT-d `XENLOG_G_WARNING`), and measure pCPU softirq occupancy (`xenpm` / `xl vcpu-list` / dom0 responsiveness) and whether the pCPU servicing `amd_iommu_irq_tasklet` stalls or trips the watchdog when `ivrs_bdf_entries` is large.

### Duplicate search
- Newest upstream `xen` (`dev-qubes` / 4.23-unstable on `aws`, `/srv/qubes-lab/repos/xen`): `git log -n 5 -L :parse_event_log_entry:xen/drivers/passthrough/amd/iommu_init.c` (latest `a6b1b892e4`) and `:iommu_check_event_log:` (latest `127b5050e5`) show identical code; not fixed upstream.
- `xsa-history.tsv`: `XSA-36` (`2175710e8eee`, SP5100 erratum 28), `XSA-373`, `XSA-378`, `XSA-442`, `XSA-524` — none address Event Log printk rate-limiting, the `O(ivrs_bdf_entries)` BDF loop, or softirq tasklet livelock.
- Tracker grep (`/srv/qubes-lab/tracker`): `H2-public-fixes/verdicts.json:62` only discussed and dropped `code == 0` in `parse_event_log_entry` (unreachable due to `iommu_read_log`'s erratum wait loop); no existing issue/advisory covers this fault-storm / softirq livelock / `XENLOG_ERR` / `O(ivrs_bdf_entries)` defect.

### Comparison with `r43`
Identical code in `r43`: `parse_event_log_entry()` (`r43` lines 540-598), `iommu_check_event_log()` (`r43` lines 600-642), `do_amd_iommu_irq()` / `DECLARE_SOFTIRQ_TASKLET` (`r43` lines 702-725). Only cosmetic `iommu->seg` -> `iommu->sbdf.seg` refactoring differs between `r43` and `r44`.

### Variants checked
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_init.c:parse_event_log_entry -k 10`:
  - `parse_ppr_log_entry` (`iommu_init.c:630-642`): no `printk` and no BDF loop; Xen never enables `DTE.PPR`, so devices cannot log to PPR.
  - `iommu_check_event_log` (`iommu_init.c:586-628`) and `do_amd_iommu_irq` (`iommu_init.c:688-709`): directly part of this lead.
  - `iommu_check_ppr_log` (`iommu_init.c:644-686`): same softirq self-rescheduling pattern (`673, 683`), dormant while `DTE.PPR` is unused.
- `xenidx.py query --tree r44 "IOMMU fault handler tasklet unratelimited printk interrupt storm" -k 10`:
  - `vtd/iommu.c:iommu_page_fault_do_one` (960-1002): uses `XENLOG_G_WARNING` (guest rate-limited), O(1) `pci_check_disable_device` on all fault types — does **not** have the un-ratelimited `XENLOG_ERR` or `O(ivrs_bdf_entries)` scan defects.
  - `vtd/iommu.c:__do_iommu_page_fault` (1023-1090) & `do_iommu_page_fault` (1092-1110): uses `softirq_tasklet_init` (`vtd/iommu.c:2705`), drains fault records in a `while (1)` loop until `DMA_FRCD_F` clears (without self-rescheduling the tasklet), though still relies on `pci_check_disable_device()` which `xen-pciback` lets a driver domain undo.

### Optional features / modes / parameters
- `AMD-Vi IOMMU` (`iommu=1`): enabled by default on AMD Qubes OS hosts (`xen/drivers/passthrough/iommu.c`, required for PCI passthrough); guest cannot change it.
- `PCI passthrough` (`sys-net` / `sys-usb`): enabled by default in Qubes OS (`qubes-core-admin` assigns NIC/USB controllers to driver domains using HVM + PV64 stubdom + dom0 `xen-pciback`); guest cannot attach arbitrary devices, only uses assigned devices.
- `xen-pciback` `permissive` mode: default `false` in Qubes OS (`qubes-core-admin` / Linux `xen-pciback`), yet `command_write()` (`conf_space_header.c:84-90`) allows `PCI_COMMAND_MASTER` toggling even when `permissive == false`; guest cannot change `permissive` mode.
- `console=` (`GRUB_CMDLINE_XEN_DEFAULT`): default `console=none` in Qubes OS (`qubes-anaconda/qubesos.conf:56`); guest cannot change it.
- `loglvl` / `guest_loglvl`: Xen defaults (`xenlog_lower_thresh = 3`, `xenlog_guest_lower_thresh = 0`, `xen/drivers/char/console.c:152-155`); guest cannot change it.
- `iommu_verbose` (`iommu=verbose`): default `false` (`xen/drivers/passthrough/iommu.c:35`, not set in `qubes-anaconda/qubesos.conf:56`); guest cannot change it.
- `watchdog` (`watchdog=true`): default `false` in Xen (`xen/arch/x86/nmi.c`, not set in `qubes-anaconda/qubesos.conf:56`); guest cannot change it.

### Ratings
- `defect: high` — Un-ratelimited `XENLOG_ERR` (unlike VT-d's `XENLOG_G_WARNING`), unpreempted `O(ivrs_bdf_entries)` radix-tree scan per fault under `log->lock`, missing `pci_check_disable_device()` on non-page-fault events, and unbounded softirq tasklet self-rescheduling are all directly shown in code.
- `trigger under Qubes defaults: medium` — Reachable from `sys-net`/`sys-usb` on any AMD Qubes host via passthrough PCI DMA faults and `xen-pciback` Bus Master re-enabling, though Qubes defaults to `console=none` (avoiding serial stalls) and real-world pCPU lockup severity depends on `ivrs_bdf_entries` and hardware fault rate vs `xen-pciback` round-trip latency.

---

## LEAD X44-0154-02 | xen/drivers/passthrough/amd/iommu_init.c:884 | Deterministic self-deadlock on S3 resume in enable_iommu() -> set_x2apic_affinity() (dom0-triggered clear bug)

### Path from attacker to line
**Not guest-triggerable (dom0-only clear bug, noted per review instructions).**
1. At boot on an AMD system with x2APIC and IOMMU x2APIC interrupt support (`ga_sup && xt_sup`, default on modern AMD Ryzen/EPYC), `iov_enable_xt()` -> `amd_iommu_init(true)` (`iommu_init.c:1455-1500`) sets `iommu->ctrl.int_cap_xt_en = true` (`1437`) and calls `amd_iommu_init_one(iommu, !xt /* false */)` (`1486`). Because `intr == false`, `iommu->msi.irq` is `0` during boot's `enable_iommu()`, so lines 876-894 are skipped.
2. Later during boot, `amd_iommu_init_late()` (`iommu_init.c:1502-1539`) calls `set_iommu_interrupt_handler(iommu)` (`1516`), setting `iommu->msi.irq = irq` (`> 0`, `798`).
3. When dom0 initiates ACPI S3 suspend/resume via `XENPF_enter_acpi_sleep` -> `acpi_enter_sleep()` -> `enter_state()` (`xen/arch/x86/acpi/power.c:254`) -> `device_power_up(SAVED_ALL)` (`power.c:121`) -> `iommu_resume()` (`xen/drivers/passthrough/iommu.c:622`) -> `amd_iommu_resume()` (`iommu_init.c:1595-1618`), Xen calls `disable_iommu(iommu)` (`1606`, clearing `iommu->enabled = 0`) and then `enable_iommu(iommu)` (`1607`).
4. `enable_iommu()` acquires non-recursive `iommu->lock` (`iommu_init.c:858`), enters `if ( iommu->msi.irq > 0 )` (`876`), acquires `desc->lock` (`880`), enters `if ( iommu->ctrl.int_cap_xt_en )` (`882`), and calls `set_x2apic_affinity(desc, NULL)` (`884`), which attempts to acquire `iommu->lock` again (`iommu_init.c:509`).

### What the attacker controls and what goes wrong
No untrusted domain controls this path; it is triggered unconditionally whenever trusted dom0 performs an ACPI S3 suspend/resume cycle on an AMD x2APIC host.

Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:854-895` and `487-513`):
```c
static void enable_iommu(struct amd_iommu *iommu)
{
    unsigned long flags;

    spin_lock_irqsave(&iommu->lock, flags);
...
    if ( iommu->msi.irq > 0 )
    {
        struct irq_desc *desc = irq_to_desc(iommu->msi.irq);

        spin_lock(&desc->lock);

        if ( iommu->ctrl.int_cap_xt_en )
        {
            set_x2apic_affinity(desc, NULL);
            spin_unlock(&desc->lock);
        }
        else
        {
            set_msi_affinity(desc, NULL);
            spin_unlock(&desc->lock);

            amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED);
        }
    }
```
```c
static void cf_check set_x2apic_affinity(
    struct irq_desc *desc, const cpumask_t *mask)
{
    struct amd_iommu *iommu = desc->action->dev_id;
    unsigned int dest = set_desc_affinity(desc, mask);
    union amd_iommu_x2apic_control ctrl = {};
    unsigned long flags;

    if ( dest == BAD_APICID )
        return;
    ...
    spin_lock_irqsave(&iommu->lock, flags);
    writeq(ctrl.raw, iommu->mmio_base + IOMMU_XT_INT_CTRL_MMIO_OFFSET);
    writeq(ctrl.raw, iommu->mmio_base + IOMMU_XT_PPR_INT_CTRL_MMIO_OFFSET);
    spin_unlock_irqrestore(&iommu->lock, flags);
}
```

Consequences:
- **Deterministic self-deadlock hanging the host on S3 resume (`shown`)**: `iommu->lock` is a non-recursive `spinlock_t` (`xen/drivers/passthrough/amd/iommu.h:78`, `xen/common/spinlock.c:336-361`). On S3 resume, BSP (CPU 0) is online so `set_desc_affinity(desc, NULL)` returns CPU 0's APIC ID (not `BAD_APICID`), and line 509 spins forever waiting for `iommu->lock` already held by CPU 0 at line 858, with local IRQs disabled and before `watchdog_enable()` runs (`power.c:264`).
- **Lock-order inversion (`shown`)**: Line 880 acquires `desc->lock` while holding `iommu->lock`, inverting the `desc->lock -> iommu->lock` ordering used by `iommu_msi_unmask()` (`408`), `iommu_msi_mask()` (`419`), `set_x2apic_affinity()` (`509`), and `iov_adjust_irq_affinities()` (`812-814`).

### Preconditions under Qubes defaults
- AMD host booted with x2APIC enabled (Xen default `opt_x2apic = true`, `xen/arch/x86/apic.c:82`) and AMD-Vi reporting `ga_sup && xt_sup` (standard on modern AMD Ryzen/EPYC hardware).
- Dom0 triggers S3 sleep and resume (e.g., laptop suspend/resume). Not triggerable by an unprivileged qube, stubdom, or driver domain.

### Decisive observation for a lab test
On an AMD x2APIC Qubes OS host (where `xl dmesg` shows x2APIC enabled with AMD-Vi `int_cap_xt_en` / `IOMMU-x2APIC`), initiate ACPI S3 suspend and wake the machine; observe that Xen hangs unconditionally inside `device_power_up()` -> `amd_iommu_resume()` -> `enable_iommu()` -> `set_x2apic_affinity()` before printing `"Finishing wakeup from ACPI S3 state."` (`power.c:258`).

### Duplicate search
- Newest upstream `xen` (`/srv/qubes-lab/repos/xen`): `git log -n 5 -L :enable_iommu:xen/drivers/passthrough/amd/iommu_init.c` (latest `83187a21fd`, introduced in `d9e49d1afe` *"AMD/IOMMU: adjust setup of internal interrupt for x2APIC mode"*) and `:set_x2apic_affinity:` (latest `287f541c6e`) show the exact same self-deadlock; not fixed upstream.
- `xsa-history.tsv`: no XSA covers this defect.
- Tracker grep (`/srv/qubes-lab/tracker`): zero hits for `set_x2apic_affinity` deadlock or `enable_iommu` S3 hang.

### Comparison with `r43`
Identical code in `r43`: `enable_iommu()` (`r43` lines 869-935, lock at 873, `desc->lock` at 895, `set_x2apic_affinity(desc, NULL)` at 899) and `set_x2apic_affinity()` (`r43` lines 501-527, second `spin_lock_irqsave(&iommu->lock)` at 523).

### Variants checked
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_init.c:enable_iommu -k 10`: `disable_iommu` (920-947) does not call any IRQ affinity callback; `amd_iommu_init_late` (1526) acquires only `desc->lock` (not `iommu->lock`) before calling `set_x2apic_affinity`.
- `xenidx.py query --tree r44 "IOMMU resume re-enable spinlock deadlock set affinity" -k 10`:
  - `vtd/iommu.c:vtd_resume` (3016-3053): writes cached `iommu->msi.msg.{data,address_lo,address_hi}` directly to MMIO under `iommu->register_lock` rather than calling `set_msi_affinity()` — not affected.
  - `amd/iommu_init.c:iov_adjust_irq_affinities` (803-819): acquires `desc->lock` first, not `iommu->lock` — not affected.

### Optional features / modes / parameters
- `x2apic` (`opt_x2apic`): default `true` in Xen (`xen/arch/x86/apic.c:82`); enabled automatically when CPU has x2APIC and IOMMU supports `ga_sup && xt_sup` (`iov_supports_xt`, `iommu_intr.c:640-675`); guest cannot change it.
- ACPI S3 suspend (`XENPF_enter_acpi_sleep`): dom0-only (`xsm_platform_op`); guest cannot trigger it.

### Ratings
- `defect: high` — 100% deterministic self-deadlock in code on every AMD x2APIC S3 resume, plus lock-order inversion between `iommu->lock` and `desc->lock`.
- `trigger under Qubes defaults: low` — Not triggerable by an attacker in the threat model (dom0-only S3 resume); rated `low` under threat-model triggerability despite being a severe reliability bug on AMD Qubes laptops.

---

## LEAD X44-0154-03 | xen/drivers/passthrough/amd/iommu_init.c:201 | S3 resume zeroes hardware command/event/PPR ring pointers without resetting software pointers, causing command-ring hang/replay and post-resume event-log loss

### Path from attacker to line
1. **Command buffer path (dom0 S3 resume, advanced by normal or guest-induced IOMMU flushes)**: Prior to S3 suspend, normal IOMMU flushes (including grant/map/unmap or ballooning flushes in domains with PCI passthrough) advance `iommu->cmd_buffer.tail` (`iommu_cmd.c:50`) to a non-zero value `T` in `[16, cmd_buffer.size - 16]`. When dom0 resumes from S3 (`power.c:254,121` -> `amd_iommu_resume()` `iommu_init.c:1607` -> `enable_iommu()` `iommu_init.c:897`), `set_iommu_command_buffer_control(iommu, IOMMU_CONTROL_ENABLED)` (`iommu_init.c:197-210`) zeroes hardware MMIO `CMD_BUFFER_HEAD` and `CMD_BUFFER_TAIL` without resetting `iommu->cmd_buffer.tail = 0`. Immediately afterward, `enable_iommu()` line 917 calls `amd_iommu_flush_all_caches(iommu)` -> `send_iommu_command()` (`iommu_cmd.c:26-55`).
2. **Event/PPR log path (driver-domain assisted across dom0 S3 resume)**: Before S3 suspend, a driver domain (`sys-net`/`sys-usb`) causes one or more DMA faults, advancing `iommu->event_log.head` (`iommu_init.c:343`) to `H > 0` while clearing consumed `entry[1]` words to `0` (`iommu_init.c:341`). On dom0 S3 resume, `enable_iommu()` (`901, 904`) calls `set_iommu_event_log_control(iommu, IOMMU_CONTROL_ENABLED)` (`250-265`) and `set_iommu_ppr_log_control(iommu, IOMMU_CONTROL_ENABLED)` (`267-285`), which zero hardware MMIO `HEAD` and `TAIL` without resetting `iommu->event_log.head = 0` or `iommu->ppr_log.head = 0`. After resume, the driver domain triggers new DMA faults -> `iommu_interrupt_handler()` -> `iommu_check_event_log()` -> `iommu_read_log()` (`288-355`).

### What the attacker controls and what goes wrong
Dom0 controls S3 suspend/resume; prior to S3, any driver domain can deterministically set `iommu->event_log.head` to a chosen multiple of 16 in `[16, 8176]` by triggering `k` DMA faults, and guest-driven IOMMU invalidations advance `iommu->cmd_buffer.tail`.

Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:197-210, 250-285, 897-917` and `iommu_cmd.c:34-52`):
```c
static void set_iommu_command_buffer_control(struct amd_iommu *iommu,
                                             bool enable)
{
    /* Reset head and tail pointer manually before enablement */
    if ( enable )
    {
        writeq(0, iommu->mmio_base + IOMMU_CMD_BUFFER_HEAD_OFFSET);
        writeq(0, iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET);
    }

    iommu->ctrl.cmd_buf_en = enable;

    writeq(iommu->ctrl.raw, iommu->mmio_base + IOMMU_CONTROL_MMIO_OFFSET);
}
```
```c
static void cf_check set_iommu_event_log_control(
    struct amd_iommu *iommu, bool enable)
{
    /* Reset head and tail pointer manually before enablement */
    if ( enable )
    {
        writeq(0, iommu->mmio_base + IOMMU_EVENT_LOG_HEAD_OFFSET);
        writeq(0, iommu->mmio_base + IOMMU_EVENT_LOG_TAIL_OFFSET);
    }
    ...
```
```c
    /* iommu_cmd.c:34-52, send_iommu_command() */
    tail = iommu->cmd_buffer.tail + sizeof(cmd_entry_t);
    if ( tail == iommu->cmd_buffer.size )
        tail = 0;

    while ( tail == (readl(iommu->mmio_base +
                           IOMMU_CMD_BUFFER_HEAD_OFFSET) &
                     IOMMU_RING_BUFFER_PTR_MASK) )
    {
        printk_once(XENLOG_ERR "AMD IOMMU %pp: no cmd slot available\n",
                    &iommu->sbdf);
        cpu_relax();
    }

    memcpy(iommu->cmd_buffer.buffer + iommu->cmd_buffer.tail,
           cmd, sizeof(cmd_entry_t));

    iommu->cmd_buffer.tail = tail;

    writel(tail, iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET);
```

Consequences:
- **Infinite spin-loop hang on S3 resume when `cmd_buffer.tail == cmd_buffer.size - 16` (`shown`)**: Hardware `CMD_BUFFER_HEAD` and `CMD_BUFFER_TAIL` were both zeroed at lines 203-204. On the very first command (`enable_iommu()` line 917 `amd_iommu_flush_all_caches()`, or `amd_iommu_resume()` line 1615 `invalidate_all_devices()`), `send_iommu_command()` computes `tail = (size - 16) + 16 -> 0`, which equals hardware `HEAD` (`0`). Because hardware `TAIL` is still `0`, hardware never advances `HEAD`, and CPU 0 spins forever in `while ( tail == (readl(HEAD) & mask) )` with `iommu->lock` held and IRQs disabled — hanging the entire host even on non-x2APIC AMD systems unaffected by `X44-0154-02`.
- **Stale command replay on S3 resume for all other non-zero `cmd_buffer.tail = T` (`shown`)**: `send_iommu_command()` writes the new command at offset `T` and writes MMIO `TAIL = T + 16` while hardware `HEAD == 0`, causing hardware to execute `T / 16` stale command entries from `cmd_buffer[0 .. T-16]` (including prior `COMPLETION_WAIT` DMA writes to `per_cpu(poll_slot)` and stale invalidations).
- **Post-resume Event Log 1 ms stalls and silent fault loss (`shown`)**: Unlike `iommu_reset_log()` (`iommu_init.c:393`), which explicitly sets `log->head = 0` before invoking `set_iommu_event_log_control(iommu, ENABLED)`, `enable_iommu()` leaves `iommu->event_log.head = H > 0` while hardware `HEAD` and `TAIL` are zeroed. When post-resume faults arrive at offsets `0 .. H-16`, `iommu_read_log()` (`311-336`) sees `tail != log->head`, reads zeroed `entry[1]` at `H`, spins for `IOMMU_LOG_ENTRY_TIMEOUT` (`1000 us`) under `log->lock`, and exits without advancing `log->head` or invoking `parse_event_log_entry()` / `pci_check_disable_device()`. Once `H / 16` faults occur (`tail == H`), `tail == log->head` holds and all `H / 16` post-resume faults are permanently dropped without logging or disabling the faulting device. (The identical omission in `set_iommu_ppr_log_control()` affects `ppr_log.head` if PPR is ever enabled.)

### Preconditions under Qubes defaults
- AMD host with AMD-Vi enabled undergoing ACPI S3 suspend/resume (dom0-triggered; note on x2APIC AMD hosts `X44-0154-02` hangs earlier in `enable_iommu()`, so `X44-0154-03` manifests on non-x2APIC AMD hosts or once `X44-0154-02` is fixed).
- For the Event Log desync: a driver domain (`sys-net`/`sys-usb`) triggered >= 1 DMA fault before suspend.
- For the Command Buffer hang: `iommu->cmd_buffer.tail == cmd_buffer.size - 16` at suspend time (1-in-`nr_ents`, e.g., 1-in-256 for a 4 KB ring on <=127 CPU systems); for stale command replay: any `cmd_buffer.tail != 0` (almost every real S3 resume).

### Decisive observation for a lab test
On an AMD host (with `x2apic=0` or `X44-0154-02` patched):
1. Trigger a small number `k` (e.g., `k = 5`) of DMA faults from a passthrough device before S3 suspend so `event_log.head == 80`.
2. Suspend to S3 and resume.
3. Observe whether `AMD IOMMU ...: no cmd slot available` hangs S3 resume when `cmd_buffer.tail` landed on `cmd_buffer.size - 16`, and whether the first `k` post-resume DMA faults trigger 1 ms `No entry written to Event Log` timeouts and fail to appear in `xl dmesg` or increment `pdev->fault.count`.

### Duplicate search
- Newest upstream `xen` (`/srv/qubes-lab/repos/xen`): `git log -n 5 -L :set_iommu_command_buffer_control:xen/drivers/passthrough/amd/iommu_init.c` (latest `08344ec71c`) and `:set_iommu_event_log_control:` (latest `991a06d71a`) show identical missing software pointer resets; not fixed upstream.
- `xsa-history.tsv`: `XSA-373` (`df242851ddc9`) resized `cmd_buffer` to prevent slot exhaustion at runtime, but did not fix S3 resume desynchronization of `cmd_buffer.tail`.
- Tracker grep (`/srv/qubes-lab/tracker`): zero hits for `set_iommu_command_buffer_control` or S3 ring pointer desynchronization.

### Comparison with `r43`
Identical code in `r43`: `set_iommu_command_buffer_control()` (`r43` lines 210-223), `set_iommu_event_log_control()` (`r43` lines 263-278), `set_iommu_ppr_log_control()` (`r43` lines 280-298), `enable_iommu()` (`r43` lines 914-934).

### Variants checked
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_init.c:set_iommu_command_buffer_control -k 10`:
  - `set_iommu_event_log_control` (`iommu_init.c:250-265`) and `set_iommu_ppr_log_control` (`iommu_init.c:267-285`): have the exact same defect (included in this lead).
  - `iommu_cmd.c:send_iommu_command` (`26-55`): confirms reliance on cached `iommu->cmd_buffer.tail` and infinite `while (tail == HEAD)` spin.
- `xenidx.py query --tree r44 "reset hardware ring buffer head tail pointer on resume without resetting software pointer" -k 10` plus manual check of Intel VT-d `vtd/qinval.c:51-67, 490-564`:
  - Intel VT-d `qinval_next_index()` (`vtd/qinval.c:53`) reads hardware `DMAR_IQT_REG` directly on every submission instead of caching a software tail, so VT-d is not affected on S3 resume.
  - `xhci-dbc.c:xhci_trb_ring_init` (`504-527`): explicitly resets `ring->enq = 0; ring->deq = 0;` — not affected.

### Optional features / modes / parameters
- `AMD-Vi IOMMU` (`iommu=1`): enabled by default on AMD Qubes OS hosts; guest cannot change it.
- ACPI S3 suspend/resume: dom0-initiated only; guest cannot trigger S3 suspend/resume directly (though driver domains can advance `event_log.head` and trigger IOMMU flushes ahead of dom0 S3).

### Ratings
- `defect: high` — Unconditional SW/HW ring pointer desynchronization on every S3 resume, with a deterministic infinite spin-loop host hang when `cmd_buffer.tail == cmd_buffer.size - 16`, stale command replay otherwise, and silent post-resume fault suppression/1 ms stalls when `event_log.head != 0`.
- `trigger under Qubes defaults: low` — Requires dom0 to suspend/resume via ACPI S3 (dom0 is trusted, and on x2APIC AMD systems `X44-0154-02` hangs first), though a driver domain can reliably set up the post-resume event-log suppression/stall prior to S3.
