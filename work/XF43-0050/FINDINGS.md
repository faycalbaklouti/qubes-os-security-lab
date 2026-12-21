# Findings — Chunk X43-0050 (`xen/drivers/passthrough/amd/iommu_init.c:1-1475`, tree `r43`)

## LEAD X43-0050-01 | xen/drivers/passthrough/amd/iommu_init.c:572 | Driver-domain DMA fault storm causes un-ratelimited XENLOG_ERR flooding, O(ivrs_bdf_entries) spinlocked scans, and softirq tasklet livelock

### Path from attacker to line
1. An attacker in a driver domain (`sys-net` or `sys-usb`) configures a passed-through PCI device to perform DMA accesses to unmapped guest physical addresses (generating `IOMMU_EVENT_IO_PAGE_FAULT`, code `2`), or a compromised PCIe endpoint emits unsupported requests such as translated or PRI requests when `DTE.I`/`DTE.PPR` is clear (generating `IOMMU_EVENT_INVALID_DEV_REQUEST`, code `8`).
2. AMD-Vi hardware writes 16-byte event entries into the Event Log ring buffer and asserts its MSI or x2APIC interrupt (`IOMMU_STATUS_EVENT_LOG_INT`).
3. `do_IRQ()` (`xen/arch/x86/irq.c:1961`) calls `iommu_interrupt_handler()` (`xen/drivers/passthrough/amd/iommu_init.c:727-746`), which clears `event_int_en`/`ppr_int_en` under `iommu->lock` (`732-742`) and invokes `tasklet_schedule(&amd_iommu_irq_tasklet)` (`745`).
4. `__do_softirq()` (`xen/common/softirq.c:28-55`) dispatches `tasklet_softirq_action()` (`xen/common/tasklet.c:138-151`) -> `do_tasklet_work()` (`xen/common/tasklet.c:78-104`) -> `do_amd_iommu_irq()` (`xen/drivers/passthrough/amd/iommu_init.c:702-723`).
5. `do_amd_iommu_irq()` calls `iommu_check_event_log()` (`718` -> `600-642`) -> `iommu_read_log()` (`609` -> `301-368`), which acquires `spin_lock(&log->lock)` (`311`) and calls `parse_event_log_entry()` (`351` -> `540-598`) for each entry in the ring.
6. When `pci_check_disable_device()` (`xen/drivers/passthrough/pci.c:1118-1144`, invoked at `iommu_init.c:592`) clears `PCI_COMMAND_MASTER` after `PT_FAULT_THRESHOLD` (`10`) faults within 10 ms, the driver domain writes `PCI_COMMAND` with `PCI_COMMAND_MASTER = 0` and then `1` via dom0 `xen-pciback` (`drivers/xen/xen-pciback/conf_space_header.c:62-90`), which calls `pci_clear_master()` and `pci_set_master()` even in non-permissive mode and resumes the fault stream.

### What the attacker controls and what goes wrong
The driver domain controls the DMA fault rate, faulting IOVA (`addr`), fault access flags, and `PCI_COMMAND_MASTER` re-enabling on its passed-through PCI device(s) (and a compromised PCIe endpoint can also trigger non-`IO_PAGE_FAULT` events).

Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:564-598, 615-641, 725`):
```c
    if ( code == IOMMU_EVENT_IO_PAGE_FAULT )
    {
        unsigned int bdf;
        unsigned int device_id = MASK_EXTR(entry[0], IOMMU_EVENT_DEVICE_ID_MASK);
        unsigned int domain_id = MASK_EXTR(entry[1], IOMMU_EVENT_DOMAIN_ID_MASK);
        unsigned int flags = MASK_EXTR(entry[1], IOMMU_EVENT_FLAGS_MASK);
        uint64_t addr = *(uint64_t *)(entry + 2);

        printk(XENLOG_ERR "AMD-Vi: %s: %pp d%u addr %016"PRIx64
               " flags %#x%s%s%s%s%s%s%s%s%s%s\n",
               code_str, &PCI_SBDF(iommu->seg, device_id),
               domain_id, addr, flags, ...);

        if ( iommu_verbose )
            amd_iommu_print_entries(iommu, device_id, daddr_to_dfn(addr));

        for ( bdf = 0; bdf < ivrs_bdf_entries; bdf++ )
            if ( get_dma_requestor_id(iommu->seg, bdf) == device_id )
                pci_check_disable_device(iommu->seg, PCI_BUS(bdf),
                                         PCI_DEVFN(bdf));
    }
    else
        printk(XENLOG_ERR "%s %08x %08x %08x %08x\n",
               code_str, entry[0], entry[1], entry[2], entry[3]);
```
```c
    /* iommu_check_event_log(), lines 615-640 */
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
- **Un-ratelimited `XENLOG_ERR` console flooding (`shown`)**: `parse_event_log_entry()` logs with `XENLOG_ERR` (`"<0>"`, `xen/include/xen/config.h:55`) rather than guest-rate-limited `XENLOG_G_ERR` / `XENLOG_G_WARNING` (compare Intel VT-d `vtd/iommu.c:979-1003`, which uses `XENLOG_G_WARNING`). Under release defaults (`XENLOG_LOWER_THRESHOLD = 3`, `xen/drivers/char/console.c:139, 819-820`), `XENLOG_ERR` is never rate-limited; every fault acquires `console_lock` with local IRQs disabled (`console.c:923-924`) and overwrites the hypervisor console ring (and stalls on serial/VGA if enabled).
- **Unpreempted `O(ivrs_bdf_entries)` per-fault scan under `log->lock` (`shown`)**: For every `IO_PAGE_FAULT` entry (up to `511` entries per `iommu_read_log()` pass), lines `590-593` loop `bdf = 0 .. ivrs_bdf_entries - 1` (up to `65536`), calling `get_dma_requestor_id(iommu->seg, bdf)` (`pci_amd_iommu.c:74-85`) -> `get_ivrs_mappings(seg)` (`iommu_init.c:1180-1183`) -> `radix_tree_lookup(&ivrs_maps, seg)` on every iteration while holding `spin_lock(&log->lock)` (`311`) with no preemption.
- **Incomplete fault throttling (`shown`)**: Non-`IO_PAGE_FAULT` events (`else` branch, `595-597`) never call `pci_check_disable_device()`. For `IO_PAGE_FAULT`, `pci_check_disable_device()` (`pci.c:1142-1143`) only clears `PCI_COMMAND_MASTER`, which a driver domain can immediately re-enable via dom0 `xen-pciback` (`conf_space_header.c:84-90`) even in non-permissive mode.
- **Softirq tasklet livelock / pCPU starvation (`shown` mechanism, `inferred` sustained lockup rate)**: Because `amd_iommu_irq_tasklet` is a `DECLARE_SOFTIRQ_TASKLET` (`725`), calling `tasklet_schedule(&amd_iommu_irq_tasklet)` while `t->is_running == 1` (`629, 639`) causes `do_tasklet_work()` (`xen/common/tasklet.c:99-103`) to re-enqueue it and re-raise `TASKLET_SOFTIRQ` immediately, keeping `__do_softirq()` (`xen/common/softirq.c:36-54`) spinning on the servicing pCPU as long as new faults keep asserting `EVENT_LOG_INT`.
- **Unlocked DTE/page-table walk under non-default `iommu=verbose` (`shown` unlocked walk, `inferred` teardown race)**: If `iommu_verbose` is enabled (`587-588`), `amd_iommu_print_entries()` (`iommu_map.c:566-608`) reads `dt[device_id]` and maps page-table pages while holding only `log->lock`, without `iommu->lock`, `pcidevs_lock`, or the domain paging lock.

### Preconditions under Qubes defaults
- Host with AMD-Vi IOMMU enabled (standard on AMD Qubes OS 4.3 systems).
- Attacker controls a driver domain (`sys-net` or `sys-usb`, HVM with PV64 stubdom) with a passed-through PCI device; `CONFIG_XSM` is unset.
- Qubes default Xen command line sets `console=none` (`qubes-anaconda/qubesos.conf:56`), avoiding serial-port blocking, though `console_lock` contention, ring-buffer flooding, `O(ivrs_bdf_entries)` scans, and softirq starvation still apply.
- Could not establish without a live AMD host test: the exact fault rate achievable across `xen-pciback` Bus Master re-enabling versus `ivrs_bdf_entries` scan time needed to sustain 100% softirq saturation on a pCPU under `console=none`.

### Decisive observation for a lab test
On an AMD Qubes OS 4.3 host with a PCI device passed through to a test driver domain:
1. Issue continuous DMA requests to unmapped GPAs from the driver domain, toggling `PCI_COMMAND_MASTER` off and back on via `xen-pciback` whenever bus mastering is cleared.
2. Observe in `xl dmesg` whether `AMD-Vi: IO_PAGE_FAULT:` messages flood the Xen console ring without rate-limiting suppression, and monitor pCPU softirq saturation and dom0 responsiveness when `ivrs_bdf_entries` is large.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 5 -L :parse_event_log_entry:xen/drivers/passthrough/amd/iommu_init.c` (latest `a6b1b892e4`) and `:iommu_check_event_log:` (latest `127b5050e5`) show identical logic; not fixed upstream.
- `xsa-history.tsv`: lists `XSA-36`, `XSA-373`, `XSA-378`, `XSA-442`, `XSA-524` for `iommu_init.c`; none address Event Log printk rate-limiting, the per-fault `O(ivrs_bdf_entries)` loop, or softirq tasklet livelock.
- Tracker grep (`/srv/qubes-lab/tracker`): already found in parallel `r44` chunk lane **`XF44-0154`** as **`LEAD X44-0154-01`** (`/srv/qubes-lab/tracker/work/XF44-0154/FINDINGS.md`); no upstream issue or PR submitted yet.

### Comparison with `r44`
Identical defect in `r44` (`xen/drivers/passthrough/amd/iommu_init.c:526-628, 688-711`, differing only in `iommu->seg` -> `iommu->sbdf.seg`).

### Variants checked
- `xenidx.py similar r43:xen/drivers/passthrough/amd/iommu_init.c:parse_event_log_entry -k 10`:
  - `parse_ppr_log_entry` (`644-656`): no `printk` and no BDF loop; `DTE.PPR` is not enabled by Xen.
  - `iommu_check_event_log` (`600-642`) and `do_amd_iommu_irq` (`702-723`): part of this lead.
  - `iommu_check_ppr_log` (`658-700`): same softirq self-rescheduling pattern (`687, 697`), dormant while `DTE.PPR` is unused.
- `xenidx.py query --tree r43 "IOMMU fault handler tasklet unratelimited printk interrupt storm" -k 10`:
  - `vtd/iommu.c:iommu_page_fault_do_one` (`968-1010`): uses guest-rate-limited `XENLOG_G_WARNING` and O(1) `pci_check_disable_device` (`1083-1084`) for all fault types — not affected by un-ratelimited `XENLOG_ERR` or `O(ivrs_bdf_entries)` scans.
  - `vtd/iommu.c:__do_iommu_page_fault` (`1031-1098`): drains fault records in a `while (1)` loop inside `do_iommu_page_fault` softirq tasklet without self-rescheduling, though still subject to `xen-pciback` re-enabling `PCI_COMMAND_MASTER`.

### Optional features / modes / parameters
- `iommu=1` (AMD-Vi): enabled by default on AMD Qubes OS hosts (`xen/drivers/passthrough/iommu.c`); guest cannot change it.
- PCI passthrough to `sys-net` / `sys-usb` (HVM + PV64 stubdom + dom0 `xen-pciback`): Qubes OS default (`qubes-core-admin`); guest cannot attach arbitrary devices.
- `xen-pciback` `permissive`: default `false` in Qubes OS, but `command_write()` allows `PCI_COMMAND_MASTER` writes regardless; guest cannot change `permissive`.
- `console=none`: Qubes OS default in `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`); guest cannot change it.
- `loglvl` / `guest_loglvl`: Xen defaults (`xenlog_lower_thresh = 3`, `xenlog_guest_lower_thresh = 0`, `console.c:139-141`); guest cannot change it.
- `iommu_verbose` (`iommu=verbose`): default `false` (`xen/drivers/passthrough/iommu.c:35`); guest cannot change it.

### Ratings
- `defect: high` — Un-ratelimited `XENLOG_ERR`, unpreempted `O(ivrs_bdf_entries)` radix-tree scans under `log->lock`, missing throttling on non-page-fault events, and unbounded softirq tasklet self-rescheduling are directly proven in code.
- `trigger under Qubes defaults: medium` — Directly reachable from `sys-net`/`sys-usb` on AMD Qubes hosts via passthrough DMA faults and `xen-pciback` Bus Master re-enabling, tempered by Qubes' default `console=none` and hardware/pciback timing dependency for full pCPU lockup.

---

## LEAD X43-0050-02 | xen/drivers/passthrough/amd/iommu_init.c:899 | Deterministic self-deadlock on ACPI S3 resume in enable_iommu() -> set_x2apic_affinity() on AMD x2APIC systems (dom0-only clear bug)

### Path from attacker to line
**Dom0-only clear bug (not attacker-triggerable; documented per review rules).**
1. During boot on an AMD system with x2APIC and AMD-Vi XT support (`ga_sup && xt_sup`), `amd_iommu_init(true)` (`iommu_init.c:1477-1522`) sets `iommu->ctrl.int_cap_xt_en = true` (`1459`) and calls `amd_iommu_init_one(iommu, false)` (`1508`). Because `iommu->msi.irq == 0` at that point, `enable_iommu()` (`869-935`) skips lines `891-909`.
2. Later at boot, `amd_iommu_init_late()` (`1524-1561`) calls `set_iommu_interrupt_handler(iommu)` (`1538`), setting `iommu->msi.irq = irq > 0` (`813`).
3. When dom0 performs ACPI S3 suspend/resume (`XENPF_enter_acpi_sleep` -> `acpi_enter_sleep()` -> `enter_state()` -> `device_power_up()` `xen/arch/x86/acpi/power.c:116` -> `iommu_resume()` -> `amd_iommu_resume()` `iommu_init.c:1617-1640`), `amd_iommu_resume()` calls `disable_iommu(iommu)` (`1628`) and `enable_iommu(iommu)` (`1629`).
4. `enable_iommu()` acquires non-recursive `iommu->lock` (`873`), enters `if ( iommu->msi.irq > 0 )` (`891`), acquires `desc->lock` (`895`), sees `iommu->ctrl.int_cap_xt_en == true` (`897`), and calls `set_x2apic_affinity(desc, NULL)` (`899`), which re-acquires `iommu->lock` (`523`).

### What the attacker controls and what goes wrong
No untrusted domain triggers this path; trusted dom0 triggers it unconditionally on any AMD x2APIC ACPI S3 resume.

Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:869-912` and `501-527`):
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
        ...
    }

    amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED);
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
- **Deterministic host hang on S3 resume (`shown`)**: `iommu->lock` is a plain non-recursive `spinlock_t` (`iommu.h:77`). During S3 resume, BSP (CPU 0) is online so `set_desc_affinity(desc, NULL)` (`505`) returns CPU 0's APIC ID (`!= BAD_APICID`), and `spin_lock_irqsave(&iommu->lock, flags)` at `523` deadlocks CPU 0 forever with local IRQs disabled.
- **Lock-order inversion (`shown`)**: Line `895` acquires `desc->lock` inside `iommu->lock`, inverting the `desc->lock -> iommu->lock` order enforced in `iommu_msi_unmask()` (`422`), `iommu_msi_mask()` (`433`), `set_x2apic_affinity()` (`523`), and `iov_adjust_irq_affinities()` (`827-829`).
- **Additional `r43`-specific bug in `enable_iommu()` (`shown`, fixed upstream in `83187a21fd`)**: Line `911` unconditionally calls `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` even during x2APIC boot (before an IRQ is set up) and on x2APIC S3 resume (where `set_iommu_interrupt_handler()` at `773` set `iommu->msi.msi_attrib.pos = MSI_TYPE_IOMMU = 2`, causing `__msi_set_enable()` to read/modify/write PCI config offset `2 + PCI_MSI_FLAGS (2) = 4` = `PCI_COMMAND`, setting `PCI_COMMAND_IO`).

### Preconditions under Qubes defaults
- Modern AMD host with x2APIC (`opt_x2apic = true` by default) and AMD-Vi XT (`ga_sup && xt_sup`).
- Trusted dom0 initiates ACPI S3 suspend/resume (not reachable by any untrusted domain).

### Decisive observation for a lab test
On an AMD x2APIC Qubes OS 4.3 host (`IOMMU-x2APIC` active in `xl dmesg`), trigger ACPI S3 suspend and wake the host; observe CPU 0 hanging unconditionally inside `amd_iommu_resume()` -> `enable_iommu()` -> `set_x2apic_affinity()` before S3 wakeup finishes.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -n 5 -L :enable_iommu:xen/drivers/passthrough/amd/iommu_init.c` shows the deadlock was introduced in `d9e49d1afe` and remains unfixed upstream (while the stray line `911` `amd_iommu_msi_enable()` was fixed in `83187a21fd`, present in `r44` but missing in `r43`).
- `xsa-history.tsv`: no XSA covers this bug.
- Tracker grep (`/srv/qubes-lab/tracker`): already recorded in `r44` lanes **`XF44-0154`** (`LEAD X44-0154-02`) and **`XF44-0155`** (`LEAD X44-0155-02`).

### Comparison with `r44`
The self-deadlock (`enable_iommu` -> `set_x2apic_affinity`) is identical in `r44` (`854-918`, `487-513`). The stray `amd_iommu_msi_enable()` call at `r43:911` was removed in `r44` (commit `83187a21fd`).

### Variants checked
- `xenidx.py similar r43:xen/drivers/passthrough/amd/iommu_init.c:enable_iommu -k 10`: checked `disable_iommu` (`937-964`), `amd_iommu_init_late` (`1524-1561`, holds only `desc->lock` when calling `set_x2apic_affinity` at `1548`), `amd_iommu_init_one` (`1101-1134`). None deadlock.
- `xenidx.py query --tree r43 "IOMMU resume re-enable spinlock deadlock set affinity" -k 10`: checked `iov_adjust_irq_affinities` (`818-834`, holds `desc->lock` only) and `vtd_resume` (`vtd/iommu.c:3044-3081`, writes cached MSI message directly under `register_lock`). None affected.

### Optional features / modes / parameters
- `x2apic` (`opt_x2apic`): default `true` in Xen (`xen/arch/x86/apic.c`); auto-enabled when AMD-Vi supports `ga_sup && xt_sup`; guest cannot change it.
- ACPI S3 suspend (`XENPF_enter_acpi_sleep`): dom0-only (`xsm_platform_op`); guest cannot invoke it.

### Ratings
- `defect: high` — 100% deterministic self-deadlock in code on AMD x2APIC S3 resume plus lock-order inversion (and stray PCI config write at `r43:911`).
- `trigger under Qubes defaults: low` — Not triggerable by an attacker in the threat model (dom0-only ACPI S3 resume).

---

## LEAD X43-0050-03 | xen/drivers/passthrough/amd/iommu_init.c:216 | S3 resume zeroes hardware command/event/PPR ring pointers without resetting software pointers, causing command-ring hang/replay and post-resume event-log loss

### Path from attacker to line
1. **Command buffer path**: Normal or guest-driven IOMMU invalidations (grant/map/unmap or passthrough activity) advance `iommu->cmd_buffer.tail` (`iommu_cmd.c:50`) to a non-zero offset `T` in `[16, cmd_buffer.size - 16]`. On dom0 ACPI S3 resume (`power.c:116` -> `amd_iommu_resume()` `iommu_init.c:1629` -> `enable_iommu()` `914`), `set_iommu_command_buffer_control(iommu, IOMMU_CONTROL_ENABLED)` (`210-223`) writes `0` to hardware MMIO `CMD_BUFFER_HEAD` and `CMD_BUFFER_TAIL` (`216-217`) without resetting `iommu->cmd_buffer.tail = 0`. Immediately afterward, `enable_iommu()` line `934` calls `amd_iommu_flush_all_caches(iommu)` -> `send_iommu_command()` (`iommu_cmd.c:26-55`).
2. **Event/PPR log path (driver-domain assisted)**: Before dom0 S3 suspend, a driver domain (`sys-net`/`sys-usb`) causes `k >= 1` DMA faults, advancing software `iommu->event_log.head` (`iommu_init.c:356-358`) to `H = 16 * k` while zeroing consumed `entry[1]` words (`354`). On S3 resume, `enable_iommu()` (`918, 921`) invokes `set_iommu_event_log_control()` (`263-278`) and `set_iommu_ppr_log_control()` (`280-298`), which write `0` to hardware `HEAD`/`TAIL` (`269-270, 286-287`) without resetting `iommu->event_log.head` or `iommu->ppr_log.head`. Post-resume faults from the driver domain then enter `iommu_read_log()` (`301-368`) with desynchronized `log->head = H`.

### What the attacker controls and what goes wrong
Dom0 controls ACPI S3 suspend/resume; prior to S3, a driver domain can deterministically set `iommu->event_log.head` to any multiple of 16 in `[16, 8176]` by generating `k` DMA faults, and guest memory/passthrough operations advance `iommu->cmd_buffer.tail`.

Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:210-223, 263-298` and `iommu_cmd.c:34-52`):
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
                    &PCI_SBDF(iommu->seg, iommu->bdf));
        cpu_relax();
    }

    memcpy(iommu->cmd_buffer.buffer + iommu->cmd_buffer.tail,
           cmd, sizeof(cmd_entry_t));

    iommu->cmd_buffer.tail = tail;

    writel(tail, iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET);
```

Consequences:
- **Infinite spin-loop host hang on S3 resume when `cmd_buffer.tail == cmd_buffer.size - 16` (`shown`)**: Because MMIO `CMD_BUFFER_HEAD` and `CMD_BUFFER_TAIL` were zeroed at `216-217`, the first post-resume `send_iommu_command()` computes `tail = (size - 16) + 16 -> 0 == readl(HEAD)`. With hardware `TAIL == 0`, hardware never advances `HEAD`, so CPU 0 hangs forever inside `send_iommu_command()` holding `iommu->lock` with IRQs off (re-introducing the XSA-373 hang mode on S3 resume even when `x2apic=0`).
- **Stale command replay on S3 resume for any other non-zero `cmd_buffer.tail = T` (`shown`)**: `send_iommu_command()` writes the new command at offset `T` and sets MMIO `TAIL = T + 16` while hardware `HEAD == 0`, causing the IOMMU to re-execute `T / 16` stale commands in `cmd_buffer[0 .. T - 16]` (including prior `COMPLETION_WAIT` DMA writes to `per_cpu(poll_slot)`).
- **Post-resume Event Log 1 ms stalls and silent fault suppression (`shown`)**: Unlike `iommu_reset_log()` (`406`, which sets `log->head = 0` before re-enabling), `enable_iommu()` leaves `iommu->event_log.head = H > 0` while hardware `HEAD`/`TAIL` are `0`. Post-resume faults written at offsets `0 .. H - 16` make `iommu_read_log()` (`324-349`) observe `tail != log->head`, inspect cleared `entry[1] == 0` at offset `H`, spin for `IOMMU_LOG_ENTRY_TIMEOUT` (`1000` x `udelay(1)` = 1 ms) under `log->lock`, and bail out without invoking `parse_event_log_entry()` or `pci_check_disable_device()`. When `H / 16` faults accumulate (`tail == H`), `tail == log->head` holds and all `H / 16` faults are permanently skipped.

### Preconditions under Qubes defaults
- AMD host undergoing dom0-initiated ACPI S3 suspend/resume (on x2APIC systems, `X43-0050-02` hangs earlier in `enable_iommu()`, so `X43-0050-03` triggers on non-x2APIC AMD hosts or once `X43-0050-02` is fixed).
- For command-ring hang: pre-suspend `cmd_buffer.tail == cmd_buffer.size - 16` (1-in-`nr_ents`, e.g., 1-in-256 on <=127 CPU systems); for stale command replay: any `cmd_buffer.tail != 0`.
- For post-resume event-log suppression/stalls: a driver domain triggered >= 1 DMA fault prior to S3 suspend.

### Decisive observation for a lab test
On an AMD host with `x2apic=0` (or `X43-0050-02` patched):
1. Trigger `k` (e.g., `5`) DMA faults from a passthrough device in a test driver domain before S3 suspend so `event_log.head == 80`.
2. Perform ACPI S3 suspend and resume.
3. Observe whether `AMD IOMMU ...: no cmd slot available` hangs S3 resume when `cmd_buffer.tail == cmd_buffer.size - 16`, and whether the first `k` post-resume DMA faults trigger 1 ms `No entry written to Event Log` timeouts without logging or incrementing `pdev->fault.count`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -n 5 -L :set_iommu_command_buffer_control:xen/drivers/passthrough/amd/iommu_init.c` (`08344ec71c`) and `:set_iommu_event_log_control:` (`991a06d71a`) confirm software pointers are still not reset on resume.
- `xsa-history.tsv`: `XSA-373` (`df242851ddc9`) resized `cmd_buffer` for runtime exhaustion, not S3 resume pointer desynchronization.
- Tracker grep (`/srv/qubes-lab/tracker`): already recorded in `r44` lanes **`XF44-0154`** (`LEAD X44-0154-03`) and **`XF44-0155`** (`LEAD X44-0155-03`).

### Comparison with `r44`
Identical code in `r44` (`set_iommu_command_buffer_control` `197-210`, `set_iommu_event_log_control` `250-265`, `set_iommu_ppr_log_control` `267-285`, `enable_iommu` `897-917`).

### Variants checked
- `xenidx.py similar r43:xen/drivers/passthrough/amd/iommu_init.c:set_iommu_command_buffer_control -k 10`:
  - `set_iommu_event_log_control` (`263-278`) and `set_iommu_ppr_log_control` (`280-298`): share the same missing software pointer reset (covered in this lead).
  - `iommu_cmd.c:send_iommu_command` (`26-55`): confirms dependence on software `cmd_buffer.tail` and unbounded `while (tail == HEAD)` spin.
- `xenidx.py query --tree r43 "reset hardware ring buffer head tail pointer on resume without resetting software pointer" -k 10`:
  - `xhci-dbc.c:xhci_trb_ring_init` (`504-527`): resets `ring->enq = 0; ring->deq = 0;`.
  - Intel VT-d `vtd/qinval.c:qinval_next_index()`: reads hardware `DMAR_IQT_REG` directly rather than caching a software tail.

### Optional features / modes / parameters
- `iommu=1` (AMD-Vi): enabled by default on AMD Qubes OS hosts; guest cannot change it.
- ACPI S3 suspend/resume: dom0-only (`XENPF_enter_acpi_sleep`); guest cannot trigger S3 directly (though driver domains can advance `event_log.head` and trigger IOMMU invalidations beforehand).

### Ratings
- `defect: high` — Unconditional SW/HW ring pointer desynchronization on every S3 resume causing deterministic infinite spin-loop hang when `cmd_buffer.tail == cmd_buffer.size - 16`, stale command replay otherwise, and post-resume event-log suppression/1 ms stalls when `event_log.head != 0`.
- `trigger under Qubes defaults: low` — Requires trusted dom0 to perform ACPI S3 suspend/resume (and on x2APIC hosts `X43-0050-02` hangs first), though a driver domain can reliably set up post-resume event-log suppression prior to S3.
