# XV-016B draft verdicts (scratch; VERIFY.md is built from this)

Tree: /srv/lanes/xenwave/trees/r44 (Xen 4.22.0 + qubes-vmm-xen main queue). Newer code: dev-qubes 119f9b8f47 in /srv/qubes-lab/repos/xen on aws (the saved copies in tmp/scr/devq match it by md5). Qubes defaults as in the xenwave README: AppVMs are PVH, HVM qubes (sys-net, sys-usb) run with a PV64 Linux stub domain, XSM is off (dummy policy).

### X44-0146-01 | xen/arch/x86/irq.c:3003 | pirq 0 reads as "no pirq", so one irq can get two pirqs
VERDICT X44-0146-01: needs-lab

- Code: `allocate_pirq()` (irq.c:2924) returns an explicit pirq unchanged when the irq has no pirq yet, and `map_domain_pirq()` (irq.c:2199) rejects only `pirq < 0` or `pirq >= d->nr_pirqs`, so pirq 0 is accepted. `domain_irq_to_pirq()` (asm/irq.h:211) returns 0 both when the irq has no radix slot and when its slot holds pirq 0.
- Defect: once irq N is mapped to pirq 0, a second GSI map of N with pirq P passes `allocate_pirq()` and the "already mapped" test in `map_domain_pirq()` (irq.c:2209-2216 sees old_pirq 0), and the GSI branch stores P in N's slot (irq.c:2382). N then has two pirqs. The first unmap clears and deletes N's slot (irq.c:2479, 2497). The second unmap, or `free_domain_pirqs()` at domain destruction (irq.c:2516, which walks every pirq from 0 up), calls `clear_domain_irq_pirq()` (irq.c:1343), where `radix_tree_lookup_slot()` returns NULL and `radix_tree_replace_slot()` writes through it. The order of the two unmaps doesn't matter.
- Reach: `physdev_map_pirq()` (physdev.c:113) requires `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, so the caller is dom0 or the stub domain whose target is d. `allocate_and_map_gsi_pirq()` (irq.c:2988) also needs the caller to hold its own mapping of the GSI, which the stub domain of an HVM qube with a passed-through device has (sys-net, sys-usb). The MSI path accepts pirq 0 as well (irq.c:3057), but a second MSI map of the same irq stops in `__pci_enable_msi()` (msi.c:1012, -EEXIST) or at the "in use" test (irq.c:2277-2286), so the two-pirq state needs the GSI path. An HVM guest that maps on itself goes to `physdev_hvm_map_pirq()`; a PVH guest gets -EPERM from the dummy policy.
- Effect: a NULL pointer write in Xen (Xen crash) at the second unmap, or when the guest is destroyed. A test should, from the stub domain of an HVM guest with a passed-through device, map its GSI to pirq 0 and then to a second pirq of the guest, destroy the guest, and look for a Xen page fault in `clear_domain_irq_pirq()`.
- Newer code: dev-qubes has the same `allocate_pirq()`, `map_domain_pirq()` and unmap code (its irq.c differs only by an ASSERT in `map_domain_emuirq_pirq()` and one `IRQ_REPLAY` line). The r43 tree has the same code; its lead X43-0048-01 got needs-lab from XV-032 (parallel lane, cross-reference only).

### X44-0146-02 | xen/arch/x86/irq.c:3070 | a new MSI irq is leaked when the requested pirq is already in use
VERDICT X44-0146-02: needs-lab

- Code: `allocate_and_map_msi_pirq()` (irq.c:3020) creates a new irq for MAP_PIRQ_TYPE_MSI with index -1 and for every MAP_PIRQ_TYPE_MULTI_MSI call. `create_irq()` (irq.c:265) reserves an irq_desc, assigns it a vector and grants the calling domain access. For an explicit pirq, `allocate_pirq()` only compares against the new irq's current pirq (0), so it doesn't notice that the pirq is already in use. `map_domain_pirq()` then returns 0, not an error, when that pirq is mapped to another irq (irq.c:2209-2216). The caller treats 0 as success, writes the pirq back (irq.c:3066) and skips `destroy_irq()` (irq.c:3069-3078).
- Defect: the new irq is left reserved, with its vector, but mapped to no pirq. Unmap and domain destruction work by pirq, and that pirq still points at the old irq, so nothing frees it later.
- Reach: dom0 or the target's stub domain (XSM_DM_PRIV). The early return comes before the device lookup, so the call itself needs no device, but the target must already have a pirq mapped to a real irq, as an HVM qube with a passed-through device has (sys-net, sys-usb).
- Effect: each call leaks one dynamic irq and one vector. Repeated calls use up the dynamic irq range (`nr_irqs_gsi` to `nr_irqs`) or the vectors. After that `create_irq()` returns -ENOSPC for every domain, so new MSI setup fails host-wide (dom0 and other driver domains included). A test should repeat the call with index -1 and an already mapped pirq, check that each call returns 0, and compare the irqs in use (debug key `i`) before the calls and after the guest and its stub domain are destroyed.
- Newer code: unchanged in dev-qubes. No earlier record found yet (tracker check pending).

### X44-0146-03 | xen/arch/x86/irq.c:3057 | MULTI_MSI with an explicit pirq skips the vector count check
VERDICT X44-0146-03: duplicate EXP-U39-03

- Code: `allocate_pirq()` checks the MULTI_MSI count (`*nr`, which is `msi->entry_nr`: 1 to MAX_MSI_IRQS, rounded up to a power of two, and != 1 only with interrupt remapping) only in its `pirq < 0` branch (irq.c:2941-2950). With an explicit pirq the count reaches `__pci_enable_msi()` and `msi_capability_init()` unchecked. `msi_capability_init()` (msi.c:593) only refuses `nvec > dev->msi_maxvec` (msi.c:608).
- Effect: with a count of 0, `alloc_msi_entry(0)` (msi.c:616) gets `ZERO_BLOCK_PTR` from `xmalloc_array()` (0xBAD0BAD0BAD0BAD0 on x86, asm/config.h:53, a non-canonical address), and `INIT_LIST_HEAD()` (msi.c:487) writes to it: a general protection fault in Xen. A count that isn't a power of two makes `multi_msi_enable()` program fewer vectors in the device than Xen sets up.
- Reach: dom0 or the target's stub domain (XSM_DM_PRIV), and `map_domain_pirq()` needs the device assigned to the target (`pci_get_pdev(d, ...)`, irq.c:2260), as for sys-net and sys-usb.
- Earlier report: EXP-U39-03 ("allocate_pirq() skips MAP_PIRQ_TYPE_MULTI_MSI validation when pirq >= 0 ... alloc_msi_entry(0)"), checked by EXP-U39-ver (DoS only, bug:low, tracker only). Same root cause as X44-0147-02. Unchanged in dev-qubes.

### X44-0146-04 | xen/arch/x86/irq.c:3036 | create_irq()/destroy_irq() outside d->event_lock race with an explicit-index map
VERDICT X44-0146-04: code-note

- Code: `allocate_and_map_msi_pirq()` calls `create_irq()` before it takes `d->event_lock` (irq.c:3056) and `destroy_irq()` after it drops it. `physdev_map_pirq()` holds `d->pci_lock` only as a reader (physdev.c:124), so two map calls for the same d can overlap.
- Defect: if a second call maps the new irq N by explicit index (MAP_PIRQ_TYPE_MSI, index N) inside that window, the first call then fails in `allocate_pirq()` (-EEXIST) or in `map_domain_pirq()` (-EEXIST from `__pci_enable_msi()`, or "in use" -EBUSY) and runs `destroy_irq(N)` while N is mapped to the second call's pirq. That pirq then refers to a shut-down irq whose `msi_desc` is NULL, and a later unmap trips `BUG_ON(desc->msi_desc != msi_desc + i)` (irq.c:2476).
- Reach: both calls need XSM_DM_PRIV over d and access to N. `create_irq()` grants N only to the calling domain, so both calls come from one domain at the same time. Under Qubes defaults that is the stub domain, which has one vCPU (libxl_dm.c:2085 sets `max_vcpus = 1` for stub domains) and can't run two hypercalls at once, or dom0, which is trusted.
- So it is a real ordering defect that only dom0 can trigger under Qubes defaults.
- Newer code: unchanged in dev-qubes.

### X44-0147-01 | xen/arch/x86/msi.c:425 | guest_mask_msi_irq() reads desc->msi_desc, which is NULL for a GSI pirq
VERDICT X44-0147-01: duplicate EXP-U39-04

- Code: `guest_mask_msi_irq()` (msi.c:423-426) reads `desc->msi_desc->msi_attrib.host_masked` without a NULL check. `pt_irq_destroy_bind()` calls it for PT_IRQ_TYPE_MSI on the irq behind `machine_irq` (hvm.c:599-611) without checking that the irq is an MSI, and `pt_irq_create_bind()` does the same when the guest flags carry XEN_DOMCTL_VMSI_X86_UNMASKED (hvm.c:395-406).
- Defect: a pirq that is mapped to a GSI irq (no `msi_desc`) and passed as PT_IRQ_TYPE_MSI reaches a NULL read.
- Reach: XEN_DOMCTL_unbind_pt_irq needs XSM_DM_PRIV (domctl.c:662) and the caller's access to the irq (domctl.c:668). The stub domain of an HVM qube with a passed-through device has both for that device's GSI.
- Effect: a NULL pointer read in Xen, so a Xen crash.
- Earlier report: EXP-U39-04 ("pt_irq_create_bind() and pt_irq_destroy_bind() (PT_IRQ_TYPE_MSI) dereference NULL desc->msi_desc on a mapped GSI pirq"), checked by EXP-U39-ver (DoS only, bug:low, tracker only). dev-qubes changes only the locking around these calls (hvm.c keeps `d->event_lock` across the create path and adds an `is_dying` check); the missing MSI check is still there.

### X44-0147-02 | xen/arch/x86/msi.c:608 | MULTI_MSI with an explicit pirq reaches msi_capability_init() with an unchecked count
VERDICT X44-0147-02: duplicate EXP-U39-03

- Same root cause as X44-0146-03: the count check in `allocate_pirq()` runs only for `pirq < 0` (irq.c:2941-2950), and `msi_capability_init()` refuses only `nvec > dev->msi_maxvec` (msi.c:608-609). A count of 0 ends in the write to `ZERO_BLOCK_PTR` in `alloc_msi_entry()` (msi.c:487); a count that isn't a power of two programs fewer vectors in the device (`multi_msi_enable()`, msi.c:611) than Xen sets up.
- Earlier report: EXP-U39-03. Unchanged in dev-qubes (only an ASSERT was removed from `msi_capability_init()`).

### X44-0147-03 | xen/arch/x86/msi.c:564 | msi_free_irq() frees descriptors that the HVM MSI-X handlers may still walk
VERDICT X44-0147-03: duplicate EXP-U55-01

- Code: `msixtbl_read()` and `msixtbl_write()` (vmsi.c:329, 400) hold only `rcu_read_lock(&msixtbl_rcu_lock)` and walk `entry->pdev->msi_list` in `msixtbl_addr_to_desc()` (vmsi.c:216). `msi_free_irq()` (msi.c:545) unlinks the descriptor with `list_del()` and frees it with `xfree()` at once (msi.c:564-565), with no grace period. Only the msixtbl entry itself is freed through `call_rcu()` (vmsi.c:613).
- Reach: a guest vCPU's access to the MSI-X table runs the reader; the unmap runs from the stub domain or dom0 while another vector of the same device keeps the msixtbl entry registered.
- Effect: Xen reads freed memory.
- Earlier report: EXP-U39-08, re-verified as EXP-U55-01 ("msi_free_irq() frees MSI-X descriptors while msixtbl_addr_to_desc() walks them without a lock"), which EXP-U55-ver confirmed live. Unchanged in dev-qubes.

### X44-0147-04 | xen/arch/x86/msi.c:332 | msi_set_mask_bit() updates the shared MSI mask register under one vector's lock
VERDICT X44-0147-04: code-note

- Code: for multi-vector MSI with per-vector masking, all vectors of a device share one 32-bit mask register at `entry->msi.mpos`. `msi_set_mask_bit()` reads it, changes this vector's bit and writes it back (msi.c:332-335), holding only `desc->lock` of this vector's irq (msi.c:322). Each vector has its own irq_desc, so two CPUs can update two vectors of one device at the same time, and one of the two updates is lost.
- Reach: only MULTI_MSI with more than one vector puts several vectors behind one register. The callers are the mask and unmask paths of that device's own interrupts; no guest-chosen value decides which register is touched.
- Effect: a vector of that device left masked (lost interrupts) or left unmasked. It stays with the device's owner.
- Newer code: unchanged in dev-qubes.

### X44-0147-05 | xen/arch/x86/msi.c:775 | msix_capability_init() leaves host_maskall set on its error returns
VERDICT X44-0147-05: duplicate EXP-U39-07

- Code: `msix_capability_init()` sets `msix->host_maskall = 1` and writes MASKALL (msi.c:775-778), then returns -ENXIO (784), -ENOMEM (794), -ENXIO (828), -ENODATA (858) or a negative index (883) without writing back the saved value; only the success path does (msi.c:985). `msi_set_mask_bit()` carries the stale value forward (msi.c:339, 373-375), so MASKALL stays set.
- Effect: the device's MSI-X vectors stay masked, and EXP-U39 saw later assignment fail with -EBUSY. It stays with the device and its owner.
- Earlier report: EXP-U39-07, confirmed as a bug by EXP-U39-ver. Unchanged in dev-qubes.

### X44-0147-06 | xen/arch/x86/msi.c:1313 | pci_msi_conf_write_intercept() sets guest_masked from any bit at or above the vector
VERDICT X44-0147-06: code-note

- Code: `guest_masked` is `bool guest_masked : 1` (asm/msi.h:104). `entry->msi_attrib.guest_masked = *data >> entry->msi_attrib.entry_nr;` (msi.c:1313-1314) converts the shifted value to bool, so the flag is set when any bit from `entry_nr` up is set, not only bit `entry_nr`. `(*data >> entry_nr) & 1` is what the loop means.
- Defect: on a multi-vector MSI device, masking vector k also marks every vector below k as guest-masked. `unmask_msi_irq()` passes `guest_masked` on (msi.c:416-420), so those vectors stay masked. On a single-vector device the flag follows any set bit of the register, including reserved ones.
- Reach: the intercept runs for PV config space writes (`pci_conf_write_intercept()`, pv/emul-priv-op.c:264 and pv/ro-page-fault.c:332), which under Qubes means dom0, including writes dom0 makes for a qube's device. The value only decides the mask state of that device's own vectors.
- Effect: lost interrupts on the device whose register was written; it stays with the device's owner.
- Newer code: unchanged in dev-qubes.

### X44-0147-07 | xen/arch/x86/msi.c:141 | memory_decoded() checks the PF's PCI_COMMAND memory bit for an SR-IOV VF
VERDICT X44-0147-07: code-note

- Code: for a VF, `memory_decoded()` (msi.c:131-142) reads PCI_COMMAND_MEMORY of the physical function. A VF's BARs are decoded when the PF's SR-IOV control register has PCI_SRIOV_CTRL_MSE set, and Xen itself checks that bit for VFs in `read_pci_mem_bar()` (msi.c:687) and in `pci_add_device()` (pci.c:743).
- Defect: when the two bits differ, `memory_decoded()` gives the wrong answer. With the PF's memory bit off and VF MSE on, `msix_capability_init()` refuses the VF (-ENXIO, msi.c:780-785) and `msi_set_mask_bit()` falls back to MASKALL (msi.c:363-367). With the PF's bit on and VF MSE off, Xen writes MSI-X table entries that the VF doesn't decode.
- Reach: VFs exist only when the PF's driver enables SR-IOV, which under Qubes is dom0. Qubes passes no VF to a qube by default, and the PF's command register is set by the PF's owner.
- Effect: wrong masking or a refused MSI-X setup on the VF. It stays with the VF's owner, and under Qubes defaults only dom0 sets the bits involved.
- Newer code: unchanged in dev-qubes.

