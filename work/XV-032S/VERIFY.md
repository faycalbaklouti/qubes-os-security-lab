VERDICT X43-0047-01: duplicate X43-0044-02 (XV-031: code-note; the grant-entry half is X43-0044-03, code-note there too)
VERDICT X43-0047-02: duplicate X44-0133-01 (XV-014: confirmed-source, low weight; r43 twin X43-0046-03 in XV-031)
VERDICT X43-0047-03: duplicate EXP-U4-04 (tracker proofs/xenproject__xen__pod-order-and-chunk, RFC on xen-devel 13 Dec 2026; also X43-0046-02 in XV-031 and X44-0122-06 in XV-013)
VERDICT X43-0048-01: duplicate X44-0146-01 (XV-016: needs-lab, no lab run recorded; same code in r43)
VERDICT X43-0050-01: duplicate X44-0154-01 (XV-016: needs-lab; same code in r43)
VERDICT X43-0050-02: duplicate X44-0154-02 (XV-016: code-note; same code in r43)
VERDICT X43-0050-03: duplicate X44-0154-03 (XV-016: code-note; same code in r43)
VERDICT X43-0051-01: duplicate X44-0155-01 (XV-016: needs-lab; same code in r43)
VERDICT X43-0051-02: duplicate X44-0154-02 (XV-016: code-note); the r43-only second MSI enable at iommu_init.c:911 is a separate code-note, removed upstream by 83187a21fd (first in 4.20.0, not in stable-4.19)
VERDICT X43-0051-03: duplicate X44-0154-03 (XV-016: code-note)
VERDICT X43-0052-01: refuted
VERDICT X43-0052-02: refuted
VERDICT X43-0052-03: refuted
VERDICT X43-0052-04: refuted
VERDICT X43-0055-01: duplicate X44-0180-01 (XV-019: needs-lab; same code in r43, r44 and dev-qubes)

# XV-032S: second review of the leads of XF43-0047 to XF43-0056

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from `PI_MODEL` and `PI_PROVIDER` of this session). That is not the family of the reviewer lanes, whose `lane.conf` on aws2 says `ai-gateway/gemini/gemini-4-neon xhigh`. No refusal happened in this session, and the refusal chain of this lane is Claude only (`family.note`). For each lead I read the `## LEAD` header line, then the code. I did not read the bodies of the reviewers' findings.

Code read:
- r43: `/srv/lanes/xenwave/trees/r43` (Xen `RELEASE-4.19.6` plus the 84 patches of qubes-vmm-xen `release4.3` `60777e871b5a`), release build (`CONFIG_DEBUG` is not set in `xen/.config`).
- r44: `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` plus the 64 patches of `main` `9b0525df4bcc`), for the twin comparisons.
- dev-qubes: `/srv/qubes-lab/repos/xen` `119f9b8f47` (22 Nov 2026), on the lab host.
- Upstream: `XEN-WAVE-SETUP-20261219/work/xen.git` on the lab host: `staging` (newest `iommu_init.c` commit `ab77da87e9`, 17 Nov 2026), `stable-4.19` `f671f965a5`, `stable-4.20` to `stable-4.22` (all 14 Dec 2026), tags `RELEASE-4.20.0` and `RELEASE-4.21.0`.
- Qubes facts: default Xen command line in `qubes-anaconda/qubesos.conf:56` (`console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`); memory setup in qubes-core-admin `fb2b66d8` `templates/libvirt/xen.xml:10-19` and `qubes/vm/qubesvm.py:2472-2500`; r43 patch 1015 (grant tables v1 by default); libxl gives a passed-through device and its IRQ to the stub domain too (`tools/libs/light/libxl_pci.c:1493-1501`, called for the stub domain at `:1747-1750`).

Line numbers are r43 unless a tree is named.

## X43-0047-01 | xen/common/memory.c:1641

Code. `XENMEM_remove_from_physmap` looks the page up with `get_page_from_gfn()` (memory.c:1641). The lookup holds the p2m read lock only while it runs (p2m.c:382-387). The case then calls `guest_physmap_remove_page()` with that page's MFN (memory.c:1644), which takes the gfn lock and re-reads the entry in `p2m_remove_entry()` (p2m.c:597, 534-547). The re-check refuses only when the current type is RAM or MMIO (`p2m_is_valid()`, p2m.h:171) and the MFN differs. A removed entry reads back as `p2m_mmio_dm`: EPT starts with that type (p2m-ept.c:1020) and `is_epte_valid()` rejects an all-zero or `p2m_invalid` entry (p2m-ept.c:34-38), and NPT returns the default for a non-present entry (p2m-pt.c:791, 914-928). `p2m_mmio_dm` is an MMIO type, so a page that another vCPU moved away in the window is refused with `-EILSEQ`. `p2m_ioreq_server` is a RAM type in r43 (p2m.h:81-88), so it is checked too. Three types pass without an MFN check: PoD, grant and foreign entries.
- PoD entry at the gfn: the M2P loop (p2m.c:549-557) writes `INVALID_M2P_ENTRY` for the looked-up MFN, which may by then be mapped at another gfn. The PoD entry becomes `p2m_invalid` without lowering `pod.entry_count`. That leaves the count too high, which is the safe direction for the `BUG_ON()`s in p2m-pod.c.
- Grant or foreign entry at the gfn: the M2P is left alone (special types, p2m.h:146-148), but the entry is removed while the grant code still holds its references. `replace_grant_p2m_mapping()` then refuses the unmap, and the grant stays pinned until the mapping domain dies.

Reach. Any HVM or PVH qube on itself, and a stub domain on its target (`XSM_TARGET`, memory.c:1632-1634). A second vCPU or domain must change the gfn in the short window between the read unlock and the gfn lock. A qube can put a grant entry there by itself (a self-grant). A PoD entry needs PoD: either the target's stub domain marks the gfn (`populate_physmap()` with `XENMEMF_populate_on_demand`, allowed for another domain at memory.c:209-219 and refused for targets with passthrough devices at p2m-pod.c:1406), or the qube runs with PoD. Qubes 4.3 starts a qube with PoD only when memory hotplug is off and the qube is not an HVM with PCI devices (xen.xml:10-19). PVH qubes on the dom0 kernel use hotplug (qubesvm.py:2472-2500).

Effect. It stays inside the calling domain under Qubes defaults. I looked for Xen code that relies on a translated guest's M2P for memory safety. These consumers only affect the guest's own pages: the alias removal in `p2m_add_page()` (p2m.c:702-737), the `-EXDEV` check of `XENMAPSPACE_gmfn` moves (p2m.c:2066-2073), log-dirty (paging.c:340-358), machine-check handling (mcaction.c:86), soft reset (domain.c:1011) and getdomaininfo (domctl.c:119). `memory_exchange()` is not usable by HVM or PVH, because `steal_page()` returns `-EOPNOTSUPP` for them (mm.c:4394). Shadow paging and mem_sharing are not built. One consumer frees memory on a wrong M2P entry: the grant v2 status frame. x86 finds its gfn through the M2P (asm/grant_table.h:41-46), and `gnttab_unpopulate_status_frames()` skips the P2M removal when the M2P says invalid, then frees the frame (grant_table.c:1854-1867, 1905-1909). That needs grant tables v2. Patch 1015 makes `GNTTAB_MAX_VERSION` 1 (grant_table.c:185-189), and only `gnttab=max-ver:2` on the Xen command line turns v2 back on (:207-216); the Qubes default line has no such option. Upstream XSA-540 also keeps status frames for the domain's lifetime. v1 shared frames and `shared_info` live until the domain is destroyed, so a second mapping of one of them does no harm.

Newer code. Upstream `b04114ae2d` ("x86/P2M: correct old entry checking in p2m_remove_entry()", 11 Mar 2025) requires a matching MFN for RAM, grant, foreign and broken entries and `INVALID_MFN` for holes, and refuses PoD and `mmio_direct`. It is in r44 and dev-qubes (p2m.c:555-558 in both) and first shipped in 4.21.0. It is missing from r43, `stable-4.19` and `stable-4.20`. The `XENMEM_remove_from_physmap` case itself is the same in r43, r44 and dev-qubes (dev-qubes memory.c:1751-1787).

Earlier reports. X43-0044-02 and X43-0044-03 (lane XF43-0044, the `p2m_remove_entry()` side of the same gap) are both code-note in XV-031, and I agree. One correction to XV-031's reasoning for X43-0044-02: a hole does not pass the r43 check, because it reads as `p2m_mmio_dm` (the `b04114ae2d` commit message says the same of MMIO_DM entries). So the M2P case needs a PoD entry at the gfn, not only a page that moved away. Any HVM or PVH qube with two vCPUs can reach the grant case. This lead composes with X43-0047-03: a stub domain's PoD marking is the way to get a PoD entry into the gfn under default settings.

## X43-0047-02 | xen/common/memory.c:1838

Code. `XENMEM_reserved_device_memory_map` (memory.c:1838-1863) has no XSM or domain check before `iommu_get_reserved_device_memory()` (iommu.c:677-689). `public/memory.h:571-576` describes it as a call for the toolstack, and its only caller in the tree is libxc (`tools/libs/ctrl/xc_domain.c:797`). hvmloader does not use it. The callback (memory.c:1079-1106) returns the start and size of each range, either all of them or the ranges of one chosen `seg:bus:devfn`. On AMD, `amd_iommu_get_reserved_device_memory()` walks all `ivrs_bdf_entries` BDFs on every call and takes `pcidevs_lock` once for each BDF without an IOMMU entry (iommu_map.c:716-737). On VT-d the walk covers only the RMRR device scopes (dmar.c:1155-1181).

Reach. Any domain.

Effect. The caller learns static firmware ranges (RMRR, IVMD, the exclusion range) as host frame numbers, and which host devices have them. On AMD each call costs a loop of at most 65,536 iterations whose count the caller can't choose.

Newer code. Unchanged in dev-qubes (memory.c:1975-1997, iommu_map.c:694-723).

Earlier reports. X44-0133-01 (XV-014: confirmed-source, low weight) and its r43 twin X43-0046-03 (XV-031). I agree with both: the missing gate is plain in the source, and the data is not another qube's secret.

## X43-0047-03 | xen/common/memory.c:1434

Code. `do_memory_op()` adds `MEMF_populate_on_demand` for `XENMEM_populate_physmap` when the caller asks for it (memory.c:1434-1436). The XSM check is `XSM_TARGET` (:1438), which a stub domain passes for its target. `populate_physmap()` then allows `MAX_ORDER` (18 on x86, asm/config.h:25) instead of `max_order()` of the caller (memory.c:171-173), and it refuses PoD only on the caller itself (:211-213). `guest_physmap_mark_populate_on_demand()` computes `chunk_order` once from the start gfn (p2m-pod.c:1400). `mark_populate_on_demand()` then walks up to 2^order entries under the gfn lock without a preemption check (p2m-pod.c:1329-1353). PoD is refused for targets with passthrough devices (p2m-pod.c:1406). The PoD target operation that needs `XSM_PRIV` (`XENMEM_set_pod_target`) is not bypassed, because marking entries gives the target no memory.

Reach. A stub domain for an HVM target without PCI devices.

Effect. One extent can run for tens of milliseconds (EXP-U4 measured about 51 ms for one order-18 extent on a release build in a nested VM). It also changes the target's own PoD state. Host memory use is bounded by the target's p2m pool.

Newer code. Unchanged in dev-qubes (memory.c:241-242).

Earlier reports. EXP-U4-04 (downgraded to `[bug:low]` in EXP-U4-ver, with a proof and an RFC on xen-devel), X43-0046-02 (XV-031) and X44-0122-06 (XV-013). I agree.

## X43-0048-01 | xen/arch/x86/include/asm/irq.h:211

Code. `domain_irq_to_pirq()` (irq.h:211-214) returns 0 both when `d->arch.irq_pirq` has no slot for the IRQ and when the slot stores pirq 0. `map_domain_pirq()` accepts pirq 0, because its range check is `pirq < 0` (irq.c:2179). `allocate_pirq()` accepts an explicit pirq 0 too (irq.c:2945-2950), and the forced-unbind path stores `-pirq`, which is 0 for pirq 0 (irq.c:2462-2465). When IRQ X is mapped to pirq 0, the "already mapped" checks (irq.c:2186-2196 and 2908) read 0 and let a second pirq P map the same IRQ. The GSI branch then overwrites the reverse slot (irq.c:2359-2365), and two `struct pirq` hold `arch.irq == X`.

Two orders end in a hypervisor fault on a release build:
1. Map GSI X to pirq 0, map it to pirq P, then unmap pirq 0. pirq 0 is not bound, so `clear_domain_irq_pirq()` runs, and `cleanup_domain_irq_pirq()` deletes the `irq_pirq` slot of X (irq.c:2458-2477). Unmapping pirq P then passes the NULL from `radix_tree_lookup_slot()` to `radix_tree_replace_slot()` (irq.c:1326-1332), which writes through it.
2. Bind pirq P first (`XEN_DOMCTL_bind_pt_irq`), then unmap pirq 0. `pirq_guest_force_unbind()` finds the domain in the IRQ's guest list through pirq 0's IRQ and removes the binding that belongs to pirq P (irq.c:1885-1891). With an interrupt in flight, `__pirq_guest_unbind()` hits `BUG_ON(action->in_flight != 0)` (irq.c:1795). Without one, the action is freed, and a later unbind through pirq P hits `BUG_ON(!(desc->status & IRQ_GUEST))` (irq.c:1749-1754).

Reach. The caller chooses the pirq number. That is dom0, or a device-model stub domain acting on its target: `physdev_map_pirq()` and `physdev_unmap_pirq()` check `XSM_DM_PRIV` (physdev.c:108, 141), and the bind and unbind domctls check `XSM_DM_PRIV` plus `irq_access_permitted()` of the caller (domctl.c:542-553, 580-586). The GSI path takes the IRQ from the caller's own pirq of that GSI (irq.c:2966), and libxl maps the device's IRQ into the stub domain (libxl_pci.c:1493-1501, through `do_pci_add()` for the stub domain at :1747-1750). So a compromised `sys-net-dm` or `sys-usb-dm` can do this. An HVM qube on itself only reaches `physdev_hvm_map_pirq()` (physdev.c:96-106).

Effect. A Xen page fault or `BUG_ON()` crashes the host. The attacker needs to have taken over a stub domain first.

Newer code. Unchanged in dev-qubes (the `pirq < 0` check in `map_domain_pirq()`, `allocate_pirq()`, irq.h:211-214).

Earlier reports. X44-0146-01 (XF44-0146) is needs-lab in XV-016, and no lab run is recorded. r43 has the same code, and I agree with needs-lab. A lab run on a Qubes 4.3 host (Xen 4.19.6) also covers this lead. It should look for: `PHYSDEVOP_map_pirq` from the stub domain with `pirq = 0` returning 0; a second map of the same GSI to another pirq returning 0 instead of logging "already mapped"; then a fatal hypervisor page fault in `clear_domain_irq_pirq()` on the second unmap (order 1), or the `BUG_ON()` at irq.c:1795 or :1753 (order 2).

## X43-0050-01 | xen/drivers/passthrough/amd/iommu_init.c:572

Code. For every `IO_PAGE_FAULT` event, `parse_event_log_entry()` prints a line at `XENLOG_ERR` (iommu_init.c:572-585). A release build always prints `XENLOG_ERR`, `WARNING` and `INFO` messages of the hypervisor without rate limiting (console.c:138-139, 819-821). It then walks every BDF below `ivrs_bdf_entries` to find the requestor and call `pci_check_disable_device()` (iommu_init.c:590-593). All of this runs in the softirq tasklet under the event-log lock (`iommu_read_log()`, :311-365). `pci_check_disable_device()` clears bus mastering after `PT_FAULT_THRESHOLD` (10) faults in quick succession (pci.c:1118-1144, pci.h:151). The tasklet schedules itself again while the event interrupt status bit stays set (iommu_init.c:629, 637-639).

Reach. A driver domain with a passed-through device (`sys-net`, `sys-usb`) can make the device DMA to unmapped addresses. The qube can turn bus mastering back on through its emulated config space.

Effect. CPU time in softirq on one pCPU, and a flooded console ring. I found no memory safety issue. VT-d handles the same event more cheaply: it prints at `XENLOG_G_WARNING`, which is rate-limited, and does no BDF walk (vtd/iommu.c, `iommu_page_fault_do_one()`).

Newer code. The same in r44 (the only change is `iommu->sbdf.seg`) and in dev-qubes.

Earlier reports. X44-0154-01, needs-lab in XV-016. I agree. A test on an AMD host (amd1bm) should measure softirq time, and the scheduling delay of another qube's vCPU on that pCPU, while the driver domain keeps turning the fault storm back on.

## X43-0050-02 | xen/drivers/passthrough/amd/iommu_init.c:899

Code. `enable_iommu()` takes `iommu->lock` (iommu_init.c:873). When the IOMMU interrupt runs in XT (x2APIC) mode, it calls `set_x2apic_affinity()` under that lock (:897-901), and `set_x2apic_affinity()` takes `iommu->lock` again (:523). At boot the XT interrupt is set up later, in `amd_iommu_init_late()`, outside `iommu->lock` (:1534-1555). So `enable_iommu()` first reaches this branch on S3 resume, through `amd_iommu_resume()` (:1617-1640). The lock is a plain spinlock, so the CPU spins forever with interrupts off.

Reach. S3 resume, which only dom0 starts (`XENPF_enter_acpi_sleep`).

Effect. The host hangs on resume on AMD hosts with XT-mode IOMMU interrupts.

Newer code. `set_x2apic_affinity()` has taken the lock since `d9e49d1afe` (2019). No staging commit changes this through `ab77da87e9`, and dev-qubes `enable_iommu()` has the same nesting. r43 and r44 have the identical function.

Earlier reports. X44-0154-02 (code-note) and X44-0155-02 (a duplicate of it), both in XV-016. I agree: a code-note, and worth a tracker note as a functional bug of suspend on AMD hosts.

## X43-0050-03 | xen/drivers/passthrough/amd/iommu_init.c:216

Code. On resume, `enable_iommu()` registers the rings again, and the enable helpers write 0 to the hardware head and tail registers (iommu_init.c:216-217, 269-270, 286-287). Nothing resets the software `cmd_buffer.tail`, `event_log.head` or `ppr_log.head`; only the allocators set them to 0 at boot (:996, :1025). `send_iommu_command()` writes the next command at the old software tail and moves the hardware tail behind it (iommu_cmd.c:34-50). The IOMMU then executes everything from slot 0 again, including stale `COMPLETION_WAIT` commands that store to per-CPU poll slots. `iommu_read_log()` reads from the old software head, finds cleared entries and waits out `IOMMU_LOG_ENTRY_TIMEOUT` (:339-349), until the hardware catches up or the log overflows.

Reach. S3 resume (dom0).

Effect. A one-time replay of old commands after resume: a stale `COMPLETION_WAIT` on the same CPU's poll slot can end a later wait early. Fault events after resume are lost, and each tasklet run busy-waits. VT-d has no such issue: queued invalidation takes its tail from the hardware IQT register (qinval.c:51-66) and zeroes IQT on enable (:454).

Newer code. The same in r44 and dev-qubes.

Earlier reports. X44-0154-03 (code-note) and X44-0155-03 (a duplicate of it), both in XV-016. I agree.

## X43-0051-01 | xen/drivers/passthrough/amd/iommu_init.c:1604

Code. `amd_iommu_suspend()` calls `amd_iommu_crash_shutdown()`, which disables every IOMMU (iommu_init.c:1602-1615). Translation stays off from there until the platform sleeps. VT-d keeps translation on when `force_iommu` is set (vtd/iommu.c:3006-3007). The Qubes default command line doesn't set `iommu=force` (qubesos.conf:56), but Xen sets `force_iommu` itself whenever it switches to x2APIC through IOMMU interrupt remapping (apic.c:885). That is the XT case of X43-0050-02.

Reach. S3 entry, which dom0 starts. The risk comes from a passed-through device that keeps its DMA running in that window.

Effect. Device DMA without translation until the system sleeps.

Newer code. The same in r44 and dev-qubes.

Earlier reports. X44-0155-01, needs-lab in XV-016. I agree. A test on an AMD host should check whether a driver domain's device completes a DMA write to a host address outside its IOMMU mappings between `amd_iommu_suspend()` and the ACPI sleep.

## X43-0051-02 | xen/drivers/passthrough/amd/iommu_init.c:1629

The deadlock is the one of X43-0050-02, reached from `amd_iommu_resume()`. r43 also has an extra call that r44 doesn't: `enable_iommu()` calls `amd_iommu_msi_enable()` once more after the interrupt block (iommu_init.c:911). In XT mode `msi_attrib.pos` is `MSI_TYPE_IOMMU`, which is 2 (:773, msi.h:136). `__msi_set_enable()` (msi.c:267-277) therefore reads and writes config offset 4, which is the IOMMU function's PCI `COMMAND` register, and sets bit 0 (I/O space enable). In MSI mode the call enables MSI a second time. Both are harmless. Upstream `83187a21fd` ("AMD/IOMMU: drop stray MSI enabling", first in 4.20.0, not in `stable-4.19`) removed the line, so r44 doesn't have it. Verdict: a duplicate for the deadlock, and a code-note for the stray write.

## X43-0051-03 | xen/drivers/passthrough/amd/iommu_init.c:1629

The same ring pointer defect as X43-0050-03, seen from `amd_iommu_resume()`. A duplicate of X44-0154-03.

## X43-0052-01 to X43-0052-04 | xen/drivers/passthrough/vtd/x86/ats.c

Common reach. ATS is off unless `ats` is on the Xen command line (`bool __read_mostly ats_enabled;`, drivers/passthrough/ats.c:21-22). The Qubes default line has no such option, and no r43 patch touches ATS. `ats_device()` returns 0 at its first check (vtd/x86/ats.c:49-50). So `ats_dev_drhd_units` and every `iommu->ats_devices` list stay empty, and `dev_invalidate_iotlb()` loops over nothing (:124). VT-d sets up device-TLB context entries only when ATS is on (vtd/iommu.c:1550). dev-qubes has the same default (ats.c:21-22). r44 has no `vtd/x86/ats.c`, so there is no twin record.

- X43-0052-01 (the list walk without `pcidevs_lock`): the list is empty under defaults. With `ats=1`, only device assignment by dom0 changes it.
- X43-0052-02 (`device_in_domain()` reads the current context entry): a domain-selective flush issued after the entry is rewritten would skip the device's ATC, but with ATS off no device has a device-TLB context entry.
- X43-0052-03 (the unlocked insert and the ignored `-ENOMEM`): not reached, because the function returns at :49-50.
- X43-0052-04 (capability present versus enabled): not reached.

All four are refuted for Qubes defaults, because no value reaches the code. I did not judge the claims further for the non-default `ats=1`.

## X43-0055-01 | xen/arch/x86/include/asm/processor.h:289

Code. `write_cr4()` (processor.h:265-296) first stores a value with FSGSBASE kept at its old state (:289), then writes `%cr4` (:291-293), then stores the full value (:295). `read_cr4()` returns this cached copy (:260-263). Suppose FSGSBASE is being set and an interrupt arrives after the `%cr4` write but before the last store. If the handler rewrites CR4 from the cached copy, it clears FSGSBASE in hardware, and the interrupted code then stores FSGSBASE=1 in the cache. `do_tlb_flush()` does that rewrite when INVPCID isn't used and PGE is set (flushtlb.c:98-104), and `flush_area_local()` calls it for every flush larger than one page, including flush IPIs (:231-232). The `msr.h` helpers pick RD/WR{FS,GS}BASE from the cached bit (msr.h:194-240). Their next use, for example on a context switch, executes an instruction that CR4 has disabled: a `#UD` in Xen, and a panic.

Reach. The one writer that changes FSGSBASE with interrupts enabled is the PV CR4 write emulation (emul-priv-op.c:838-842 with `pv_make_cr4()`, pv/domain.c:182-228). It honours the guest's choice when the guest's policy has `fsgsbase` (pv/domain.c:154). Under Qubes the PV domains are dom0 and the device-model stub domains. PGE is set for non-XPTI PV contexts with global pages (pv/domain.c:206-209), and `do_tlb_flush()` leaves CR4 alone when INVPCID is used (flushtlb.c:98). So the affected hosts are those without INVPCID, for example AMD CPUs before Zen 3.

Effect. A compromised stub domain can crash the host, depending on timing.

Newer code. `write_cr4()` and `do_tlb_flush()` are byte-identical in r43, r44 and dev-qubes.

Earlier reports. X44-0180-01 (XF44-0180), needs-lab in XV-019. I agree. A test on a host without INVPCID (not amd1bm, whose Zen 5 has INVPCID) should run a PV64 test domain that toggles CR4.FSGSBASE in a loop while another CPU sends full TLB flush IPIs. It should watch for a hypervisor `#UD` in an FSGSBASE helper.
